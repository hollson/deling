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

/** TOTP 参数摘要：详情页与表单页共用同一格式（TOTP · 6 位 · 30 秒 · SHA1），改措辞两页自动同步 */
export function totpSummary(digit: number, timeStep: number, algorithm: string, digitUnit: string, secondUnit: string): string {
  return `TOTP · ${digit} ${digitUnit} · ${timeStep} ${secondUnit} · ${algorithm}`;
}
