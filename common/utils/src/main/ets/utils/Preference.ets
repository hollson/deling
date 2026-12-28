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

import { preferences } from "@kit.ArkData"

export class Preference {
  context: Context;
  fileName: string;
  preferences: Promise<preferences.Preferences>;

  constructor(context: Context, fileName: string) {
    this.context = context;
    this.fileName = fileName;
    this.preferences = preferences.getPreferences(this.context, this.fileName);
  }

  public async has(name: string) {
    try {
      return (await this.preferences).hasSync(name);
    } catch (e) {
      throw new Error(`Preference.has failed: ${e}`);
    }
  }

  public async get(name: string, defValue: preferences.ValueType): Promise<string | number | bigint | boolean | Object> {
    try {
      return (await this.preferences).getSync(name, defValue)
    } catch (e) {
      throw new Error(`Preference.get failed: ${e}`);
    }
  }

  public async put(name: string, value: preferences.ValueType) {
    const preferences = await this.preferences;

    try {
      preferences.putSync(name, value);
      // 等待落盘完成，失败向上抛：配置不允许静默丢失
      await preferences.flush();
    } catch (e) {
      throw new Error(`Preference.put failed: ${e}`);
    }
  }

  // 清空该偏好文件内的全部键值（开发者重置用）
  public async clear(): Promise<void> {
    const preferences = await this.preferences;

    try {
      preferences.clearSync();
      await preferences.flush();
    } catch (e) {
      throw new Error(`Preference.clear failed: ${e}`);
    }
  }
}
