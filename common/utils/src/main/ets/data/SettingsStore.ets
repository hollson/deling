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

import { Preference } from '../utils/Preference';
import { ISecretItem } from './SecretModel';

/** 配置键：全应用唯一来源，界面不再手写字符串 */
export class SettingsKeys {
  /** 进入应用需身份认证 */
  static readonly AUTH: string = "auth";
  /** 仅密码解锁：进入应用只允许锁屏密码，关闭则面容/指纹也可；不影响删除等破坏性操作 */
  static readonly PIN_UNLOCK: string = "pinUnlock";
  /** 列表隐藏验证码，开启时列表不显示数字 */
  static readonly HIDE_CODE: string = "hideCode";
  /** 详情页同时显示下一组验证码，默认开启 */
  static readonly SHOW_NEXT_CODE: string = "showNextCode";
  /** 禁止截屏 */
  static readonly BLOCK_SCREENSHOT: string = "blockScreenshot";
  /** 界面语言偏好："default" 跟随系统 / "zh-Hans" / "en-US"；缺省视为跟随系统 */
  static readonly LANGUAGE: string = "language";
  /** 开发者入口与语言切换 */
  static readonly DEVELOPER_MODE: string = "developerMode";
  /** 首启合规确认 */
  static readonly DISCLAIMER_CONFIRMED: string = "disclaimerIsConfirm";
  /** 列表手动排列顺序（密钥序列） */
  static readonly CUSTOM_ORDER: string = "CustomOrder";
  /** 上次导出备份的时间戳（毫秒），0 或缺失表示从未导出 */
  static readonly LAST_EXPORT_AT: string = "lastExportAt";
  /** 上次导出的文件名，仅用于页面提示 */
}

/**
 * 配置仓库：类型化读写系统键值存储。
 * 写入会等待落盘完成，失败向上抛出由调用方提示错误编号；读取失败回落默认值，不阻塞启动。
 */
export class SettingsStore {
  private static shared: SettingsStore | null = null;
  private readonly pref: Preference;

  private constructor(context: Context) {
    this.pref = new Preference(context, "Preferences");
  }

  static get(context: Context): SettingsStore {
    if (!SettingsStore.shared) {
      SettingsStore.shared = new SettingsStore(context);
    }
    return SettingsStore.shared;
  }

  async getBool(key: string, defaultValue: boolean): Promise<boolean> {
    try {
      return Boolean(await this.pref.get(key, defaultValue));
    } catch (e) {
      return defaultValue;
    }
  }

  async putBool(key: string, value: boolean): Promise<void> {
    await this.pref.put(key, value);
  }

  async getNumber(key: string, defaultValue: number): Promise<number> {
    try {
      const value = await this.pref.get(key, defaultValue);
      return typeof value === "number" ? value : defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  async putNumber(key: string, value: number): Promise<void> {
    await this.pref.put(key, value);
  }

  async getString(key: string, defaultValue: string): Promise<string> {
    try {
      const value = await this.pref.get(key, defaultValue);
      return typeof value === "string" ? value : defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  async putString(key: string, value: string): Promise<void> {
    await this.pref.put(key, value);
  }

  async getStringArray(key: string): Promise<string[]> {
    try {
      const value = await this.pref.get(key, []);
      return Array.isArray(value) ? value as string[] : [];
    } catch (e) {
      return [];
    }
  }

  async putStringArray(key: string, value: string[]): Promise<void> {
    await this.pref.put(key, value);
  }

  /** 清空全部配置（开发者重置用） */
  async clear(): Promise<void> {
    await this.pref.clear();
  }
}

/**
 * 按用户拖拽顺序（CUSTOM_ORDER，密钥序列）排列条目；
 * 顺序表中缺失的条目保持原相对顺序追加末尾。
 * 列表展示与备份导出共用，保证备份文件顺序与界面显示顺序一致。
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
