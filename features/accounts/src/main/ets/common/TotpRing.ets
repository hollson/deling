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

/** 最后 5 秒：列表与详情页的环、秒数同时切警示色 */
const TAIL_SECONDS: number = 5;

export function isTailSeconds(remain: number): boolean {
  return remain <= TAIL_SECONDS;
}

/** 环渐变：常态蓝，尾段警示色；两态都返回渐变，避免 color 混用字符串与渐变 */
export function ringGradient(remain: number): LinearGradient {
  return isTailSeconds(remain)
    ? new LinearGradient([{ color: '#F0A094', offset: 0.2 }, { color: $r('app.color.warning'), offset: 1.0 }])
    : new LinearGradient([{ color: $r('app.color.TOTPView_ListItem_Progress_end'), offset: 0.2 },
      { color: $r('app.color.brandPrimary'), offset: 1.0 }]);
}

export function ringTextColor(remain: number): ResourceColor {
  return isTailSeconds(remain) ? $r('app.color.warning') : $r('app.color.brandPrimary');
}
