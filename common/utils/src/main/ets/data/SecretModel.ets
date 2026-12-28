/*
 * Copyright (c) 2024 Hollson
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/** 账号条目的权威结构定义，界面与仓库共用 */
export interface ISecretItem {
  type: string;
  /** 服务方：扫码来源固定只读，手动来源可编辑 */
  issuer: string;
  /** 账号标识：扫码来源固定只读，手动来源可编辑 */
  account: string;
  /** 标题：列表展示名，可空、可编辑；为空时主行回退 issuer，再回退 account */
  note: string;
  secret: string;
  digit: number;
  timeStep: number;
  algorithm: string;
  raw: string;
  /** 添加时间戳（毫秒）；旧数据可能缺省，展示时兜底 */
  createdAt?: number;
  /** 备注：多行记事，可存密码提示等，可空、可编辑 */
  remark?: string;
  /** 来源：scan 扫码添加 / manual 手动添加；旧数据缺省按 raw 是否 otpauth 串兜底 */
  source?: string;
}

/** 从 otpauth 串解析出的身份标识 */
interface ParsedIdentity {
  issuer: string;
  account: string;
}

/** 规范化密钥：去空格、去掉 base32 填充 "="、转大写，用于判重比对 */
export function normalizeSecret(secret: string): string {
  return secret.replace(/\s+/g, "").replace(/=+$/, "").toUpperCase();
}

// 从 otpauth 串解析 issuer / account（label 段与 query issuer）
function parseFromRaw(raw: string): ParsedIdentity {
  let issuer = "";
  let account = "";
  if (!raw) {
    return { issuer, account };
  }
  const labelMatch = raw.match(/^otpauth:\/\/[^/]+\/([^?]*)/);
  if (labelMatch && labelMatch[1]) {
    let label = "";
    try {
      label = decodeURIComponent(labelMatch[1]);
    } catch (error) {
      label = labelMatch[1];
    }
    const colon = label.search(/[:\s]/);
    if (colon > 0) {
      issuer = label.slice(0, colon).trim();
      account = label.slice(colon + 1).trim();
    } else {
      account = label.trim();
    }
  }
  const issuerQuery = raw.match(/[?&]issuer=([^&]*)/);
  if (issuerQuery && issuerQuery[1]) {
    try {
      issuer = decodeURIComponent(issuerQuery[1]);
    } catch (error) {
      issuer = issuerQuery[1];
    }
  }
  return { issuer, account };
}

/** otpauth 链接的完整参数；缺失字段回落 RFC 默认值 */
export interface ParsedOtpAuth {
  issuer: string;
  account: string;
  secret: string;
  digit: number;
  timeStep: number;
  algorithm: string;
}

/** 解析 otpauth:// 链接，供手动粘贴与导入补全参数；非法/缺省回落默认 */
export function parseOtpAuth(raw: string): ParsedOtpAuth {
  const identity: ParsedIdentity = parseFromRaw(raw);
  const pick = (pattern: RegExp): string => {
    const matched: RegExpMatchArray | null = raw.match(pattern);
    return matched && matched[1] ? matched[1] : "";
  };
  const secret: string = pick(/[?&]secret=([^&]*)/);
  const digitText: string = pick(/[?&]digits=(\d+)/);
  const periodText: string = pick(/[?&]period=(\d+)/);
  const algorithmText: string = pick(/[?&]algorithm=([^&]*)/).toUpperCase();
  return {
    issuer: identity.issuer,
    account: identity.account,
    secret: secret,
    digit: digitText === "8" ? 8 : 6,
    timeStep: periodText === "60" ? 60 : 30,
    algorithm: algorithmText === "SHA256" || algorithmText === "SHA512" ? algorithmText : "SHA1"
  };
}

// 规范化记录：补全默认值，issuer/account 缺失时从 raw 兜底解析
export function normalizeItem(input: Record<string, Object>): ISecretItem {
  const raw = typeof input.raw === "string" ? input.raw : "";
  const parsed: ParsedOtpAuth = parseOtpAuth(raw);
  const issuer = typeof input.issuer === "string" && input.issuer ? input.issuer : parsed.issuer;
  const account = typeof input.account === "string" && input.account ? input.account : parsed.account;
  const note = typeof input.note === "string" ? input.note : "";

  return {
    type: typeof input.type === "string" ? input.type : "normal",
    issuer,
    account,
    note,
    secret: typeof input.secret === "string" ? input.secret : "",
    digit: typeof input.digit === "number" ? input.digit : parsed.digit,
    timeStep: typeof input.timeStep === "number" ? input.timeStep : parsed.timeStep,
    algorithm: typeof input.algorithm === "string" ? input.algorithm : parsed.algorithm,
    raw,
    createdAt: typeof input.createdAt === "number" ? input.createdAt : Date.now(),
    remark: typeof input.remark === "string" ? input.remark : "",
    source: typeof input.source === "string" ? input.source : ""
  };
}

/**
 * 是否为手动添加的账号（issuer / account 可二次编辑）。
 * 显式 source 优先；旧数据缺省时按 raw 是否为 otpauth 串兜底。
 */
export function isManualItem(item: ISecretItem): boolean {
  if (item.source) {
    return item.source === "manual";
  }
  return !(item.raw ?? "").startsWith("otpauth://");
}

/** 展示名：备注优先，其次服务方 issuer，最后账号 account */
export function buildDisplayName(item: ISecretItem): string {
  return item.note || item.issuer || item.account || "—";
}

/** 条目副本：仓库对外只给副本，界面改动不会影响仓库内存数据 */
export function cloneItem(item: ISecretItem): ISecretItem {
  return {
    type: item.type,
    issuer: item.issuer,
    account: item.account,
    note: item.note,
    secret: item.secret,
    digit: item.digit,
    timeStep: item.timeStep,
    algorithm: item.algorithm,
    raw: item.raw,
    createdAt: item.createdAt,
    remark: item.remark,
    source: item.source
  };
}
