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

import { fileIo as fs } from '@kit.CoreFileKit';
import { JSON } from "@kit.ArkTS"
import { Logger } from './Logger';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Constants';

const TAG: string = "WriteToJson";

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

// 规范化密钥：去空格、去掉 base32 填充 "="、转大写，用于判重比对
function normalizeSecret(secret: string): string {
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

/** 服务方标识，可能为空 */
export function buildIssuerLabel(item: ISecretItem): string {
  return item.issuer || "";
}

/** 账号名，可能为空 */
export function buildAccountName(item: ISecretItem): string {
  return item.account || "";
}

export class WriteToJson {
  private filePath: string;
  private logger: Logger;

  constructor(filePath: string) {
    this.filePath = filePath;
    this.logger = new Logger();
  }

  private async readJsonFile(): Promise<ISecretItem[]> {
    let dataArray: ISecretItem[] = [];

    try {
      const res: boolean = await fs.access(this.filePath);
      if (res) {
        const fileContent = await fs.readText(this.filePath);
        if (fileContent.trim().length !== 0) {
          const data = JSON.parse(fileContent);
          dataArray = Array.isArray(data) ? data : [data];
        }
      }
    } catch (e) {
      this.logger.warn(Constants.DOMAIN, TAG, "File not found or empty, creating a new one.");
    }

    return dataArray;
  }

  private async writeJsonFile(dataArray: ISecretItem[]): Promise<void> {
    let fd: number = -1;
    try {
      fd = (await fs.open(this.filePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)).fd;
      await fs.write(fd, JSON.stringify(dataArray, null, 2));
      fs.close(fd);
      fd = -1;
    } catch (e) {
      throw new Error(`writeJsonFile failed: ${e}`);
    } finally {
      if (fd !== -1) {
        try {
          fs.close(fd);
        } catch (e) {
          hilog.error(Constants.DOMAIN, TAG, "close fd failed: %{public}s", String(e));
        }
      }
    }
  }

  async write(newItem: ISecretItem): Promise<void> {
    hilog.info(Constants.DOMAIN, TAG, "Write mode start");

    try {
      const dataArray = await this.readJsonFile();
      const normalized: ISecretItem = newItem;
      if (!normalized.createdAt) {
        normalized.createdAt = Date.now();
      }
      const index = dataArray.findIndex((item) => normalizeSecret(item.secret) === normalizeSecret(normalized.secret));

      if (index !== -1) {
        dataArray[index] = normalized;
        hilog.warn(
          Constants.DOMAIN,
          TAG,
          "secret already exists and has overwritten the original data",
        );
      } else {
        dataArray.push(normalized);
        hilog.info(Constants.DOMAIN, TAG, "secret added successfully");
      }

      await this.writeJsonFile(dataArray);
      hilog.info(Constants.DOMAIN, TAG, "Write mode succeed");
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "Write mode fatal: %{public}s", String(e));
      throw new Error(`Write mode fatal: ${e}`);
    }
  }

  async append(jsonString: string): Promise<void> {
    hilog.info(Constants.DOMAIN, TAG, "Append mode start");

    try {
      const dataArray = await this.readJsonFile();
      const newContent = JSON.parse(jsonString);

      if (!Array.isArray(newContent)) {
        throw new Error("Provided string content must be a JSON array.");
      }

      // 整份校验：任一条目缺字段或类型不符即判定格式错误，拒绝整份导入
      const isValidItem = (item: Record<string, Object>): boolean => {
        return typeof item.secret === "string" &&
          typeof item.digit === "number" &&
          typeof item.timeStep === "number" &&
          typeof item.algorithm === "string" &&
          (item.raw === undefined || typeof item.raw === "string") &&
          (item.note === undefined || typeof item.note === "string") &&
          (item.issuer === undefined || typeof item.issuer === "string") &&
          (item.account === undefined || typeof item.account === "string");
      };

      if (newContent.length === 0 || !newContent.every(isValidItem)) {
        throw new Error("Invalid import format: missing or invalid fields.");
      }

      newContent.forEach((rawItem: Record<string, Object>) => {
        const newItem = normalizeItem(rawItem);
        const existingIndex = dataArray.findIndex((item) =>
          normalizeSecret(item.secret) === normalizeSecret(newItem.secret));
        const duplicateSecret = dataArray.some((item) =>
          item.type === newItem.type && normalizeSecret(item.secret) === normalizeSecret(newItem.secret));

        if (duplicateSecret) {
          hilog.warn(Constants.DOMAIN, TAG, "Duplicate secret skipped on import");
        } else if (existingIndex !== -1) {
          dataArray[existingIndex] = newItem;
          hilog.warn(Constants.DOMAIN, TAG, "secret already exists and has overwritten");
        } else {
          dataArray.push(newItem);
          hilog.info(Constants.DOMAIN, TAG, "secret added successfully on import");
        }
      });

      await this.writeJsonFile(dataArray);
      hilog.info(Constants.DOMAIN, TAG, "Append mode succeed");
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "Append mode fatal: %{public}s", String(e));
      throw new Error(`Append mode fatal: ${e}`);
    }
  }

  async edit(oldItem: ISecretItem, newItem: ISecretItem): Promise<void> {
    hilog.info(Constants.DOMAIN, TAG, "Edit mode start");

    try {
      const dataArray = await this.readJsonFile();
      const index = dataArray.findIndex((item) =>
        normalizeSecret(item.secret) === normalizeSecret(oldItem.secret));

      if (index !== -1) {
        const normalized: ISecretItem = newItem;
        if (!normalized.createdAt) {
          normalized.createdAt = oldItem.createdAt ?? Date.now();
        }
        dataArray[index] = normalized;
        hilog.info(Constants.DOMAIN, TAG, "item successfully updated");
      } else {
        throw new Error("Item with the secret not found.");
      }

      await this.writeJsonFile(dataArray);
      hilog.info(Constants.DOMAIN, TAG, "Edit mode succeed");
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "Edit mode fatal: %{public}s", String(e));
      throw new Error(`Edit mode fatal: ${e}`);
    }
  }

  async remove(secret: string): Promise<boolean> {
    hilog.info(Constants.DOMAIN, TAG, "Remove mode start");

    try {
      const fileExists = await fs.access(this.filePath);

      if (fileExists) {
        const dataArray = await this.readJsonFile();
        const filteredArray = dataArray.filter((item) =>
          normalizeSecret(item.secret) !== normalizeSecret(secret));

        await this.writeJsonFile(filteredArray);
        hilog.info(
          Constants.DOMAIN,
          TAG,
          "secret removed successfully, remaining items: %{public}d",
          filteredArray.length
        );

        return filteredArray.length > 0;
      } else {
        hilog.info(Constants.DOMAIN, TAG, "Remove: File does not exist.");
        return false;
      }
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "Remove mode fatal: %{public}s", String(e));
      return false;
    }
  }

  // 清空全部账号记录（开发者重置用）：写回空数组，与初始状态一致
  async clear(): Promise<void> {
    try {
      await this.writeJsonFile([]);
      hilog.info(Constants.DOMAIN, TAG, "clear: all secret items removed");
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "clear fatal: %{public}s", String(e));
      throw new Error(`WriteToJson.clear failed: ${e}`);
    }
  }

  // 按规范化后的密钥判断是否已存在（同一密钥视为同一账号，避免重复添加）
  /** 读取全部条目：供页面在编辑后回读最新数据 */
  async readAll(): Promise<ISecretItem[]> {
    return this.readJsonFile();
  }

  async isSecretExist(secret: string, type?: string): Promise<boolean> {
    if (!secret) {
      return false;
    }

    try {
      const fileExists = await fs.access(this.filePath);
      if (!fileExists) {
        return false;
      }

      const dataArray = await this.readJsonFile();
      const target = normalizeSecret(secret);
      return dataArray.some((item) => {
        const typeMatch = type ? item.type === type : true;
        return typeMatch && normalizeSecret(item.secret) === target;
      });
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "isSecretExist fatal: %{public}s", String(e));
      throw new Error(`isSecretExist fatal: ${e}`);
    }
  }

  async hasSecret(): Promise<boolean> {
    hilog.info(Constants.DOMAIN, TAG, "HasSecret mode start");

    try {
      const fileExists = await fs.access(this.filePath);

      if (fileExists) {
        const dataArray = await this.readJsonFile();
        const hasData = dataArray.length > 0;
        hilog.info(
          Constants.DOMAIN,
          TAG,
          "HasSecret: File exists and contains %{public}d item(s).",
          dataArray.length
        );
        return hasData;
      } else {
        hilog.info(Constants.DOMAIN, TAG, "HasSecret: File does not exist.");
        return false;
      }
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "HasSecret mode fatal: %{public}s", String(e));
      return false;
    }
  }

  async isExist(secret?: string, type?: string): Promise<boolean> {
    if (!secret && !type) {
      throw new Error("At least one of 'secret' or 'type' must be provided.");
    }

    hilog.info(Constants.DOMAIN, TAG, "isExist mode start");

    try {
      const fileExists = await fs.access(this.filePath);

      if (fileExists) {
        const dataArray = await this.readJsonFile();

        const exists = dataArray.some((item) => {
          const secretMatch = secret ? normalizeSecret(item.secret) === normalizeSecret(secret) : true;
          const typeMatch = type ? item.type === type : true;
          return secretMatch && typeMatch;
        });

        hilog.info(
          Constants.DOMAIN,
          TAG,
          "isExist: matching item with type '%{public}s' is %{public}s",
          type || "(any)",
          exists ? "found" : "not found"
        );

        return exists;
      } else {
        hilog.info(Constants.DOMAIN, TAG, "isExist: File does not exist.");
        return false;
      }
    } catch (e) {
      this.logger.fatal(Constants.DOMAIN, TAG, "isExist mode fatal: %{public}s", String(e));
      throw new Error(`isExist mode fatal: ${e}`);
    }
  }

}

