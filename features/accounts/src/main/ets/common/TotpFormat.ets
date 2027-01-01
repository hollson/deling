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

/** 展示分段：6 位 3+3，8 位 4+4；复制仍使用原始纯数字 */
export function formatCode(code: string): string {
  if (code.length === 6) {
    return `${code.slice(0, 3)} ${code.slice(3)}`;
  }
  if (code.length === 8) {
    return `${code.slice(0, 4)} ${code.slice(4)}`;
  }
  return code;
}

/** 时间戳转 yyyy-MM-dd HH:mm；无值时回落到调用方传入的空值文案 */
export function formatTime(ts: number | undefined, empty: string): string {
  if (!ts || ts <= 0) {
    return empty;
  }
  const d: Date = new Date(ts);
  const pad = (n: number): string => n < 10 ? `0${n}` : `${n}`;
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

const SLOT_HEIGHT_6: number = 50;
const SLOT_HEIGHT_8: number = 46;

/** 槽高随位数变化：8 位码更密，槽身略矮 */
export function slotHeight(digit: number): number {
  return digit === 8 ? SLOT_HEIGHT_8 : SLOT_HEIGHT_6;
}

export function codeFontSize(digit: number): number {
  return digit === 8 ? 36 : 42;
}

export function slotWidth(digit: number): number {
  return digit === 8 ? 24 : 27;
}
