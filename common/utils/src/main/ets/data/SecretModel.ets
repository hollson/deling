/*
 * Copyright (c) 2026 Hollson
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

import { JSON } from "@kit.ArkTS";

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
  /** 来源：scan 扫码或粘贴 otpauth 链接添加 / manual 手动添加；旧数据缺省按 raw 是否 otpauth 串兜底 */
  source?: string;
  /** 列表排序值：仅由仓库层分配与改写（新增追加、拖拽整表重编 1..N），编辑与导入不得改动；0 表示未编序，显示时按添加序兜底 */
  sort: number;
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
    source: typeof input.source === "string" ? input.source : "",
    sort: typeof input.sort === "number" ? input.sort : 0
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

/** 查重结果：item 命中同一账号（可整条覆盖）；ambiguous 表示证据不足无法判断唯一性 */
export interface DuplicateMatch {
  item?: ISecretItem;
  ambiguous: boolean;
}

/**
 * 账号唯一性判定：issuer（忽略大小写）+ account 定位，issuer 缺失时以 title（note）兜底区分。
 * - 双方 issuer 一致且 account 相同 → 同一账号；
 * - candidate issuer 缺失时只与 issuer 缺失的条目比：title 相同且非空 → 同一账号；title 为空 → 证据不足（ambiguous）；
 * - 其余视为不同账号。
 */
export function findSameAccount(items: ISecretItem[], candidate: ISecretItem): DuplicateMatch {
  const issuer: string = (candidate.issuer ?? "").trim().toLowerCase();
  const account: string = (candidate.account ?? "").trim();
  const note: string = (candidate.note ?? "").trim();
  let ambiguous: boolean = false;
  for (const item of items) {
    const itemIssuer: string = (item.issuer ?? "").trim().toLowerCase();
    if ((item.account ?? "").trim() !== account) {
      continue;
    }
    if (issuer.length > 0) {
      if (itemIssuer === issuer) {
        return { item: item, ambiguous: false };
      }
      continue;
    }
    if (itemIssuer.length > 0) {
      continue;
    }
    const itemNote: string = (item.note ?? "").trim();
    if (itemNote.length > 0 && itemNote === note) {
      return { item: item, ambiguous: false };
    }
    if (itemNote.length === 0) {
      ambiguous = true;
    }
  }
  return { ambiguous: ambiguous };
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
    source: item.source,
    sort: item.sort
  };
}

/** 显示顺序：按排序值升序的稳定排序，同值（未编序的旧数据）保持数组原序即添加顺序 */
export function sortItems(items: ISecretItem[]): ISecretItem[] {
  return items.slice().sort((a: ISecretItem, b: ISecretItem) => a.sort - b.sort);
}

/**
 * 按旧版偏好里存的密钥顺序排列条目，未列入的保持原相对顺序追加末尾。
 * 旧版拖拽顺序存在偏好设置（CUSTOM_ORDER），现已迁入条目 sort 字段，本函数仅供一次性迁移使用。
 */
export function applyCustomOrder(items: ISecretItem[], customOrder: string[]): ISecretItem[] {
  if (customOrder.length === 0) {
    return items;
  }
  const remaining: ISecretItem[] = items.slice();
  const ordered: ISecretItem[] = [];
  customOrder.forEach((secret: string) => {
    const index: number = remaining.findIndex((it: ISecretItem) => it.secret === secret);
    if (index !== -1) {
      ordered.push(remaining.splice(index, 1)[0]);
    }
  });
  return ordered.concat(remaining);
}

// 导入文件只接受应用能生成的参数取值，越界即整份拒绝
const IMPORT_DIGITS: number[] = [6, 8];
const IMPORT_PERIODS: number[] = [30, 60];
const IMPORT_ALGORITHMS: string[] = ["SHA1", "SHA256", "SHA512"];

/** 导入条目校验：缺字段、类型不符、参数越界即整份拒绝，避免半导入脏数据 */
export function isValidImportItem(item: Record<string, Object>): boolean {
  return typeof item.secret === "string" && item.secret.length > 0 &&
    typeof item.digit === "number" && IMPORT_DIGITS.indexOf(item.digit) !== -1 &&
    typeof item.timeStep === "number" && IMPORT_PERIODS.indexOf(item.timeStep) !== -1 &&
    typeof item.algorithm === "string" && IMPORT_ALGORITHMS.indexOf(item.algorithm) !== -1 &&
    (item.raw === undefined || typeof item.raw === "string") &&
    (item.note === undefined || typeof item.note === "string") &&
    (item.issuer === undefined || typeof item.issuer === "string") &&
    (item.account === undefined || typeof item.account === "string") &&
    (item.remark === undefined || typeof item.remark === "string");
}

/** 解析导入文件：非数组或存在非法条目即整份拒绝；返回待落库编排的原始行 */
export function parseImportRows(rawJson: string): Record<string, Object>[] {
  const parsed = JSON.parse(rawJson);
  if (!Array.isArray(parsed)) {
    throw new Error("invalid import: not an array");
  }
  const rows: Record<string, Object>[] = parsed;
  if (rows.length === 0 || !rows.every(isValidImportItem)) {
    throw new Error("invalid import: missing or invalid fields");
  }
  return rows;
}
