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

import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { JSON } from "@kit.ArkTS";
import { Constants } from '../common/Constants';
import { Logger } from '../utils/Logger';
import { isEncryptedVault, vaultDecrypt, vaultEncrypt } from './LocalVault';
import { cloneItem, ISecretItem, normalizeItem, normalizeSecret } from './SecretModel';

const TAG: string = "SecretStore";

/** 导入结果：同密钥视为同一账号，用导入版本更新参数 */
export interface ImportResult {
  added: number;
  updated: number;
}

// 导入文件只接受应用能生成的参数取值，越界即整份拒绝
const IMPORT_DIGITS: number[] = [6, 8];
const IMPORT_PERIODS: number[] = [30, 60];
const IMPORT_ALGORITHMS: string[] = ["SHA1", "SHA256", "SHA512"];

// 导入条目校验：缺字段、类型不符、参数越界即整份拒绝，避免半导入脏数据
function isValidImportItem(item: Record<string, Object>): boolean {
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

// 新条目的排序值排在现有全部条目之后；排序值仅由仓库层分配，界面传入值一律忽略
function nextSort(items: ISecretItem[]): number {
  return items.reduce((max: number, it: ISecretItem) => Math.max(max, it.sort), 0) + 1;
}

/**
 * 账号数据仓库：全应用唯一的 secret.json 读写入口。
 * 启动后数据常驻内存，界面只读内存；写入走「临时文件 + 整体替换 + 上一版备份」，
 * 任一步失败即抛错且磁盘原文件保持可用；写成功后通知订阅者刷新。
 * 落盘内容是设备密钥加密后的密文，读取时先解密。
 */
export class SecretStore {
  private static shared: SecretStore | null = null;

  private readonly filePath: string;
  private readonly bakPath: string;
  private readonly tmpPath: string;
  private readonly logger: Logger = new Logger();

  private items: ISecretItem[] = [];
  /** 首次读盘只做一次：多个页面同时启动时共用同一个加载过程 */
  private loading: Promise<void> | null = null;
  /** 整份文件解析或解密失败：为免用空数据覆盖原文件，此后拒绝一切写入 */
  private loadOk: boolean = true;
  private listeners: Array<() => void> = [];
  private queue: Promise<void> = Promise.resolve();

  /** 直接传入沙箱目录；应用内经 get() 复用单例，测试用独立目录隔离数据 */
  constructor(filesDir: string) {
    this.filePath = filesDir + Constants.SECRET_FILE_DIR;
    this.bakPath = this.filePath + ".bak";
    this.tmpPath = this.filePath + ".tmp";
  }

  /** 单例：路径固定为沙箱 files 目录下的账号数据文件 */
  static get(context: Context): SecretStore {
    if (!SecretStore.shared) {
      SecretStore.shared = new SecretStore(context.filesDir);
    }
    return SecretStore.shared;
  }

  /** 界面据此判断是否该显示"数据无法读取"的三个出口 */
  isUnreadable(): boolean {
    return !this.loadOk;
  }

  // 一次性读入内存；坏条目丢弃，整份不可解析则记错误并停写
  private ensureLoaded(): Promise<void> {
    if (this.loading === null) {
      this.loading = this.doLoad();
    }
    return this.loading;
  }

  private async doLoad(): Promise<void> {
    try {
      const plain: string = await this.readPlain();
      if (plain.length === 0) {
        return;
      }
      const parsed = JSON.parse(plain);
      const rows: Record<string, Object>[] = Array.isArray(parsed) ? parsed : [parsed];
      const list: ISecretItem[] = [];
      rows.forEach((row: Record<string, Object>) => {
        if (typeof row.secret === "string" && row.secret.length > 0) {
          list.push(normalizeItem(row));
        }
      });
      this.items = list;
    } catch (e) {
      this.loadOk = false;
      this.items = [];
      this.logger.error(Constants.DOMAIN, TAG, "load failed: %{public}s", String(e));
    }
  }

  // 读盘并解密；不是密文就按损坏处理，不猜测也不降级
  private async readPlain(): Promise<string> {
    const exists: boolean = await fs.access(this.filePath);
    if (!exists) {
      return "";
    }
    const text: string = await fs.readText(this.filePath);
    const content: string = text.replace(/[\u0000-\u001F\u007F-\u009F]/g, "").trim();
    if (content.length === 0) {
      return "";
    }
    if (!isEncryptedVault(content)) {
      throw new Error("vault file is not encrypted");
    }
    return await vaultDecrypt(content);
  }

  /**
   * 不可读后重建空库：坏文件一律改名 .broken 留证，`.bak` 一并清掉避免回滚复原。
   * 重建失败必须抛错并保持不可读——放行写入会让空数组覆盖掉那个解不开的文件。
   */
  async rebuildAfterFailure(): Promise<void> {
    try {
      if (await fs.access(this.filePath)) {
        const broken: string = this.filePath + ".broken";
        if (await fs.access(broken)) {
          await fs.unlink(broken);
        }
        // 不论解不开的原因，原文件都改名留证，绝不直接删掉用户数据
        await fs.moveFile(this.filePath, broken, 0);
      }
      if (await fs.access(this.bakPath)) {
        await fs.unlink(this.bakPath);
      }
      await this.removeTemp();
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "rebuild failed: %{public}s", String(e));
      throw new Error(`rebuild failed: ${e}`);
    }
    this.items = [];
    this.loadOk = true;
    this.loading = Promise.resolve();
    this.notify();
  }

  // 原子落盘：先加密，再写 tmp，再备份主文件，最后整体替换；失败用备份回滚
  private async persist(draft: ISecretItem[]): Promise<void> {
    let fd: number = -1;
    // 失败时把出错环节带进日志，笼统的 persist failed 无法定位是加密还是写盘
    let step: string = "encrypt";
    try {
      const plain: string = JSON.stringify(draft, null, 2);
      const cipher: string = await vaultEncrypt(plain);
      // 写前自检：解不回来就不落盘，宁可这次写入失败，也不让唯一的数据文件变成解不开的密文
      if (await vaultDecrypt(cipher) !== plain) {
        throw new Error("vault roundtrip mismatch");
      }
      step = "write";
      fd = (await fs.open(this.tmpPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)).fd;
      await fs.write(fd, cipher);
      fs.closeSync(fd);
      fd = -1;

      step = "replace";
      const mainExists: boolean = await fs.access(this.filePath);
      if (mainExists) {
        await fs.copyFile(this.filePath, this.bakPath);
      }
      // mode=0：目标存在时覆盖，替换动作由系统原子完成
      await fs.moveFile(this.tmpPath, this.filePath, 0);
    } catch (e) {
      if (fd !== -1) {
        try {
          fs.closeSync(fd);
        } catch (closeErr) {
          this.logger.error(Constants.DOMAIN, TAG, "close fd failed: %{public}s", String(closeErr));
        }
      }
      await this.rollback();
      const err: BusinessError = e as BusinessError;
      throw new Error(`persist failed at ${step}: ${err.code} ${err.message}`);
    }
  }

  // 用上一版备份还原主文件；无备份（首次写入）时保持原状
  private async rollback(): Promise<void> {
    try {
      if (await fs.access(this.bakPath)) {
        await fs.copyFile(this.bakPath, this.filePath);
        this.logger.error(Constants.DOMAIN, TAG, "persist failed, restored from .bak");
      }
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "rollback failed: %{public}s", String(e));
    }
    await this.removeTemp();
  }

  private async removeTemp(): Promise<void> {
    try {
      if (await fs.access(this.tmpPath)) {
        await fs.unlink(this.tmpPath);
      }
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "removeTemp failed: %{public}s", String(e));
    }
  }

  // 写操作排队：上一次未完成时后一次等待，避免并发覆盖
  private enqueue(task: () => Promise<void>): Promise<void> {
    const run: Promise<void> = this.queue.then(task, task);
    this.queue = run.then(() => {}, () => {});
    return run;
  }

  // 整份文件不可解析时内存为空、磁盘仍有数据：读写一律拒绝，避免空数据覆盖或误导用户
  private rejectIfUnreadable(): void {
    if (!this.loadOk) {
      throw new Error("secret file unreadable");
    }
  }

  // 统一写路径：在副本上改，落盘成功才替换内存并通知；失败内存与磁盘都不变
  private async mutate(change: (draft: ISecretItem[]) => void): Promise<void> {
    await this.ensureLoaded();
    this.rejectIfUnreadable();
    return this.enqueue(async () => {
      const draft: ISecretItem[] = this.items.slice();
      change(draft);
      await this.persist(draft);
      this.items = draft;
      this.notify();
    });
  }

  private notify(): void {
    this.listeners.forEach((listener: () => void) => {
      try {
        listener();
      } catch (e) {
        this.logger.error(Constants.DOMAIN, TAG, "listener failed: %{public}s", String(e));
      }
    });
  }

  /** 页面可见时登记，销毁时注销 */
  subscribe(listener: () => void): void {
    if (this.listeners.indexOf(listener) === -1) {
      this.listeners.push(listener);
    }
  }

  unsubscribe(listener: () => void): void {
    const index: number = this.listeners.indexOf(listener);
    if (index !== -1) {
      this.listeners.splice(index, 1);
    }
  }

  /** 全部条目副本 */
  async list(): Promise<ISecretItem[]> {
    await this.ensureLoaded();
    this.rejectIfUnreadable();
    return this.items.map((item: ISecretItem) => cloneItem(item));
  }

  async get(secret: string): Promise<ISecretItem | undefined> {
    await this.ensureLoaded();
    this.rejectIfUnreadable();
    const target: string = normalizeSecret(secret);
    const found: ISecretItem | undefined = this.items.find((item: ISecretItem) =>
      normalizeSecret(item.secret) === target);
    return found ? cloneItem(found) : undefined;
  }

  /** 同一密钥视为同一账号，已存在则拒绝 */
  async add(item: ISecretItem): Promise<void> {
    const target: string = normalizeSecret(item.secret);
    await this.mutate((draft: ISecretItem[]) => {
      if (draft.some((it: ISecretItem) => normalizeSecret(it.secret) === target)) {
        throw new Error("duplicate secret");
      }
      const added: ISecretItem = cloneItem(item);
      // 内存与磁盘必须一致：缺省时补齐，否则重启后详情页才有添加时间
      if (!added.createdAt) {
        added.createdAt = Date.now();
      }
      // 新账号排在列表末尾
      added.sort = nextSort(draft);
      draft.push(added);
    });
  }

  /**
   * 按密钥定位替换；传入 oldSecret 时按旧密钥定位（覆盖保存：新密钥替换旧密钥），
   * createdAt 沿用原条目，缺失才补当前时间。
   */
  async update(next: ISecretItem, oldSecret?: string): Promise<void> {
    const target: string = normalizeSecret(oldSecret ?? next.secret);
    await this.mutate((draft: ISecretItem[]) => {
      const index: number = draft.findIndex((it: ISecretItem) => normalizeSecret(it.secret) === target);
      if (index === -1) {
        throw new Error("item not found");
      }
      const merged: ISecretItem = cloneItem(next);
      merged.createdAt = next.createdAt ?? draft[index].createdAt ?? Date.now();
      // 排序值是列表位置，不随编辑改动：一律沿用原条目，避免编辑保存弄丢拖拽顺序
      merged.sort = draft[index].sort;
      draft[index] = merged;
    });
  }

  /**
   * 整表重编排序值：按给定密钥顺序赋 1..N，未列出的条目排序值不动。
   * 拖拽排序与旧版偏好顺序迁移共用的唯一写序入口；整数键无浮点精度问题，每次拖动落盘成本与整文件写入相同。
   */
  async resort(orderedSecrets: string[]): Promise<void> {
    if (orderedSecrets.length === 0) {
      return;
    }
    const rank: Map<string, number> = new Map();
    orderedSecrets.forEach((secret: string, index: number) => {
      rank.set(normalizeSecret(secret), index + 1);
    });
    await this.mutate((draft: ISecretItem[]) => {
      draft.forEach((it: ISecretItem, i: number) => {
        const order: number | undefined = rank.get(normalizeSecret(it.secret));
        if (order !== undefined && order !== it.sort) {
          const copy: ISecretItem = cloneItem(it);
          copy.sort = order;
          draft[i] = copy;
        }
      });
    });
  }

  /** 删除幂等：密钥不存在时直接返回，不重复写盘；同密钥的残留条目一并删净 */
  async remove(secret: string): Promise<void> {
    const target: string = normalizeSecret(secret);
    await this.ensureLoaded();
    this.rejectIfUnreadable();
    if (!this.items.some((it: ISecretItem) => normalizeSecret(it.secret) === target)) {
      return;
    }
    await this.mutate((draft: ISecretItem[]) => {
      const kept: ISecretItem[] = draft.filter((it: ISecretItem) => normalizeSecret(it.secret) !== target);
      draft.length = 0;
      kept.forEach((it: ISecretItem) => draft.push(it));
    });
  }

  /** 清空全部账号；连上一版备份一起删掉，避免回滚把已删账号复原 */
  async clear(): Promise<void> {
    // 库已解不开时清空语义就是删干净：走重建，否则拒写会把用户卡死在设置页
    if (this.isUnreadable()) {
      await this.rebuildAfterFailure();
      return;
    }
    await this.mutate((draft: ISecretItem[]) => {
      draft.length = 0;
    });
    try {
      if (await fs.access(this.bakPath)) {
        await fs.unlink(this.bakPath);
      }
    } catch (e) {
      this.logger.error(Constants.DOMAIN, TAG, "remove backup failed: %{public}s", String(e));
    }
  }

  /** 判重查询：界面在提交前调用，用于就地提示而非抛错 */
  async exists(secret: string): Promise<boolean> {
    await this.ensureLoaded();
    this.rejectIfUnreadable();
    const target: string = normalizeSecret(secret);
    return this.items.some((it: ISecretItem) => normalizeSecret(it.secret) === target);
  }

  /** 合并导入：格式非法整份拒绝；同密钥用导入参数更新原位条目，保留本地创建时间与列表位置 */
  async importItems(rawJson: string): Promise<ImportResult> {
    const parsed = JSON.parse(rawJson);
    if (!Array.isArray(parsed)) {
      throw new Error("invalid import: not an array");
    }
    const rows: Record<string, Object>[] = parsed;
    if (rows.length === 0 || !rows.every(isValidImportItem)) {
      throw new Error("invalid import: missing or invalid fields");
    }
    const result: ImportResult = { added: 0, updated: 0 };
    await this.mutate((draft: ISecretItem[]) => {
      rows.forEach((row: Record<string, Object>) => {
        const item: ISecretItem = normalizeItem(row);
        const target: string = normalizeSecret(item.secret);
        const index: number = draft.findIndex((it: ISecretItem) => normalizeSecret(it.secret) === target);
        if (index >= 0) {
          // 本地时间、来源与列表位置是设备侧事实，备份未携带或不可信时沿用本地值
          item.createdAt = draft[index].createdAt;
          item.sort = draft[index].sort;
          if (!item.source) {
            item.source = draft[index].source ?? "";
          }
          draft[index] = item;
          result.updated++;
          return;
        }
        // 新增条目按文件顺序追加到列表末尾：备份文件按显示顺序序列化，重置后导入即可还原排序
        item.sort = nextSort(draft);
        draft.push(item);
        result.added++;
      });
    });
    return result;
  }
}
