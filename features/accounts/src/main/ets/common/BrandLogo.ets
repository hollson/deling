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

import { BRAND_LIST, BrandEntry, BRAND_SITES, FALLBACK_PALETTE } from "./BrandData";

export { BRAND_ICONS, BRAND_LIST, BRAND_SITES, BrandEntry } from "./BrandData";


/** 归一化：小写、去除空格与标点，保留字母、数字与中文 */
export function normalizeLabel(input: string): string {
  return input.toLowerCase().replace(/[^a-z0-9\u4e00-\u9fa5]/g, "");
}

/** 从 otpauth 串解析 issuer，缺失时退回 fallback（只按冒号截断旧式 Issuer:account，保留名称里的空格） */
export function extractIssuer(raw: string, fallback: string): string {
  if (raw) {
    const match = raw.match(/[?&]issuer=([^&]*)/);
    if (match && match[1]) {
      try {
        return decodeURIComponent(match[1]);
      } catch (error) {
        return match[1];
      }
    }
  }
  if (fallback) {
    const idx = fallback.indexOf(":");
    if (idx > 0) {
      return fallback.slice(0, idx);
    }
  }
  return fallback;
}

/** 匹配品牌，未命中返回 null；长度 ≤2 的短词按精确匹配，避免包含匹配误伤 */
export function matchBrand(label: string): BrandEntry | null {
  const normalized = normalizeLabel(label);
  if (!normalized) {
    return null;
  }
  for (const entry of BRAND_LIST) {
    for (const rawKeyword of entry.keywords) {
      const keyword = normalizeLabel(rawKeyword);
      if (!keyword) {
        continue;
      }
      const matched = keyword.length <= 2 ? normalized === keyword : normalized.includes(keyword);
      if (matched) {
        return entry;
      }
    }
  }
  return null;
}

/** 品牌官网域名，未命中或未收录返回空串；调用方据此决定是否展示 */
export function matchSite(label: string): string {
  const brand: BrandEntry | null = matchBrand(label);
  return brand ? (BRAND_SITES[brand.resource] ?? '') : '';
}

/** 候选展示名：取首个关键词并首字母大写，与 matchBrand 用的是同一份关键词表 */
export function brandDisplayName(entry: BrandEntry): string {
  const first: string = entry.keywords.length > 0 ? entry.keywords[0] : entry.resource;
  return first.length > 0 ? `${first.charAt(0).toUpperCase()}${first.slice(1)}` : first;
}

/** 按输入过滤品牌候选：空输入不返回，避免一进表单就铺一屏建议 */
export function filterBrands(input: string, limit: number = 5): BrandEntry[] {
  const key: string = normalizeLabel(input);
  if (!key) {
    return [];
  }
  const hits: BrandEntry[] = [];
  for (const entry of BRAND_LIST) {
    if (hits.length >= limit) {
      break;
    }
    for (const rawKeyword of entry.keywords) {
      if (normalizeLabel(rawKeyword).includes(key)) {
        hits.push(entry);
        break;
      }
    }
  }
  return hits;
}

/** 兜底头像背景色：按标识串哈希取色 */
export function fallbackColor(label: string): string {
  const normalized = normalizeLabel(label);
  if (!normalized) {
    return FALLBACK_PALETTE[0];
  }
  let hash = 0;
  for (let i = 0; i < normalized.length; i++) {
    hash = (hash + normalized.charCodeAt(i)) % FALLBACK_PALETTE.length;
  }
  return FALLBACK_PALETTE[hash];
}

/** 兜底头像文字：多词取前两个单词的首字符，单词取前两个字符，统一大写；为空返回 # */
export function fallbackInitials(label: string): string {
  const words: string[] = label
    .split(/\s+/)
    .map((word: string) => word.replace(/[^a-zA-Z0-9\u4e00-\u9fa5]/g, ""))
    .filter((word: string) => word.length > 0);
  if (words.length === 0) {
    return "#";
  }
  if (words.length >= 2) {
    return `${words[0].charAt(0)}${words[1].charAt(0)}`.toUpperCase();
  }
  return words[0].slice(0, 2).toUpperCase();
}
