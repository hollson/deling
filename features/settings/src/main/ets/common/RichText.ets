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

/** 单行正文里的可点区间：start/end 指向展示文本中的位置，target 为实际跳转地址 */
export interface RichLink {
  start: number;
  end: number;
  target: string;
}

/** 单行正文的展示文本与其中的可点区间 */
export interface RichLine {
  text: string;
  link: RichLink | null;
}

// [标签](地址)：界面只显示标签，地址藏在跳转里，避免把长网址摊在正文里
// shortcut: 每行只解析第一个链接，同一行出现第二个会原样露出 [b](u2)，目前文案不这样写
const MD_LINK_RE: RegExp = /\[([^\]\n]+)\]\((https?:\/\/[^)\s]+)\)/;
const EMAIL_RE: RegExp = /[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/;
const URL_RE: RegExp = /https?:\/\/[^\s，。；]+/;

/**
 * 解析一行正文：优先取 [标签](地址)，其次裸邮箱与裸网址，
 * 命中后把展示文本换成标签，可点区间随之落在标签上。
 */
export function parseRichLine(line: string): RichLine {
  const md: RegExpExecArray | null = MD_LINK_RE.exec(line);
  if (md !== null) {
    const label: string = md[1];
    return {
      text: line.slice(0, md.index) + label + line.slice(md.index + md[0].length),
      link: { start: md.index, end: md.index + label.length, target: md[2] }
    };
  }

  const email: RegExpExecArray | null = EMAIL_RE.exec(line);
  if (email !== null) {
    return {
      text: line,
      link: { start: email.index, end: email.index + email[0].length, target: email[0] }
    };
  }

  const url: RegExpExecArray | null = URL_RE.exec(line);
  if (url !== null) {
    return {
      text: line,
      link: { start: url.index, end: url.index + url[0].length, target: url[0] }
    };
  }

  return { text: line, link: null };
}
