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

export interface BrandEntry {
  /** 归一化后参与匹配的关键词 */
  keywords: string[];
  /** media 目录下的素材文件名（不含扩展名） */
  resource: string;
  /** 备用品牌色，素材缺失时兜底头像使用 */
  color: string;
}

/** 品牌清单：关键词归一化后包含匹配；不在表内的服务一律走兜底头像 */
export const BRAND_LIST: BrandEntry[] = [
  // 互联网与社交
  { keywords: ["google", "gmail", "gmailcom", "谷歌"], resource: "brand_google", color: "#4285F4" },
  { keywords: ["microsoft", "outlook", "hotmail", "office", "微软"], resource: "brand_microsoft", color: "#00A4EF" },
  { keywords: ["apple", "icloud", "苹果"], resource: "brand_apple", color: "#000000" },
  { keywords: ["facebook", "meta", "脸书"], resource: "brand_facebook", color: "#1877F2" },
  { keywords: ["instagram", "ins"], resource: "brand_instagram", color: "#E1306C" },
  { keywords: ["twitter", "x", "推特"], resource: "brand_x", color: "#000000" },
  { keywords: ["linkedin", "领英"], resource: "brand_linkedin", color: "#0A66C2" },
  { keywords: ["reddit"], resource: "brand_reddit", color: "#FF4500" },
  { keywords: ["telegram", "tg", "电报"], resource: "brand_telegram", color: "#26A5E4" },
  { keywords: ["discord"], resource: "brand_discord", color: "#5865F2" },
  { keywords: ["slack"], resource: "brand_slack", color: "#4A154B" },
  { keywords: ["spotify"], resource: "brand_spotify", color: "#1DB954" },
  { keywords: ["yahoo", "雅虎"], resource: "brand_yahoo", color: "#6001D2" },
  { keywords: ["firefox", "mozilla", "火狐"], resource: "brand_firefox", color: "#FF7139" },
  { keywords: ["mail.ru", "mailru"], resource: "brand_mailru", color: "#005FF9" },
  { keywords: ["yandex"], resource: "brand_yandex", color: "#FC0000" },
  { keywords: ["notion"], resource: "brand_notion", color: "#000000" },
  { keywords: ["zoom"], resource: "brand_zoom", color: "#2D8CFF" },
  { keywords: ["dropbox"], resource: "brand_dropbox", color: "#0061FF" },
  { keywords: ["pinterest"], resource: "brand_pinterest", color: "#E60023" },
  { keywords: ["tiktok", "douyin", "抖音"], resource: "brand_tiktok", color: "#000000" },
  { keywords: ["line", "linechat"], resource: "brand_line", color: "#00B900" },
  { keywords: ["wechat", "weixin", "微信"], resource: "brand_wechat", color: "#07C160" },
  { keywords: ["weibo", "微博"], resource: "brand_weibo", color: "#E6162D" },
  { keywords: ["bilibili", "哔哩哔哩"], resource: "brand_bilibili", color: "#FB7299" },
  { keywords: ["zhihu", "知乎"], resource: "brand_zhihu", color: "#0084FF" },
  { keywords: ["baidu", "百度"], resource: "brand_baidu", color: "#2932E1" },
  { keywords: ["xiaomi", "mi", "小米"], resource: "brand_xiaomi", color: "#FF6900" },
  { keywords: ["alipay", "支付宝"], resource: "brand_alipay", color: "#1677FF" },

  // 开发与云
  { keywords: ["github"], resource: "brand_github", color: "#181717" },
  { keywords: ["gitlab"], resource: "brand_gitlab", color: "#FC6D26" },
  { keywords: ["bitbucket"], resource: "brand_bitbucket", color: "#0052CC" },
  { keywords: ["docker"], resource: "brand_docker", color: "#2496ED" },
  { keywords: ["aws", "amazon web services", "amazonwebservices"], resource: "brand_aws", color: "#FF9900" },
  { keywords: ["amazon", "亚马逊"], resource: "brand_amazon", color: "#FF9900" },
  { keywords: ["azure", "microsoftazure"], resource: "brand_azure", color: "#0078D4" },
  { keywords: ["gcp", "googlecloud"], resource: "brand_gcp", color: "#4285F4" },
  { keywords: ["cloudflare", "cf"], resource: "brand_cloudflare", color: "#F48120" },
  { keywords: ["aliyun", "alibaba", "alibabacloud", "阿里云"], resource: "brand_aliyun", color: "#FF6A00" },
  { keywords: ["tencentcloud", "qcloud", "tencent", "腾讯云"], resource: "brand_tencentcloud", color: "#0052CC" },
  { keywords: ["huaweicloud", "hwc", "huawei", "华为云"], resource: "brand_huaweicloud", color: "#E60012" },
  { keywords: ["okta"], resource: "brand_okta", color: "#007DC1" },
  { keywords: ["salesforce", "sfdc"], resource: "brand_salesforce", color: "#00A1E0" },
  { keywords: ["digitalocean", "do"], resource: "brand_digitalocean", color: "#0080FF" },
  { keywords: ["vercel"], resource: "brand_vercel", color: "#000000" },
  { keywords: ["netlify"], resource: "brand_netlify", color: "#00C7B7" },
  { keywords: ["jira", "jirasoftware", "atlassian"], resource: "brand_jira", color: "#0052CC" },
  { keywords: ["asana"], resource: "brand_asana", color: "#F06A6A" },
  { keywords: ["gitee", "码云"], resource: "brand_gitee", color: "#C71D23" },
  { keywords: ["heroku"], resource: "brand_heroku", color: "#6567A5" },
  { keywords: ["supabase"], resource: "brand_supabase", color: "#3ECF8E" },
  { keywords: ["mongodb"], resource: "brand_mongodb", color: "#47A248" },
  { keywords: ["redis", "rediscloud"], resource: "brand_redis", color: "#DC382D" },
  { keywords: ["npm"], resource: "brand_npm", color: "#CB3837" },
  { keywords: ["jetbrains"], resource: "brand_jetbrains", color: "#000000" },
  { keywords: ["pypi"], resource: "brand_pypi", color: "#3775A9" },
  { keywords: ["hetzner"], resource: "brand_hetzner", color: "#D80621" },
  { keywords: ["render"], resource: "brand_render", color: "#4635E1" },
  { keywords: ["backblaze"], resource: "brand_backblaze", color: "#F52B26" },
  { keywords: ["vultr"], resource: "brand_vultr", color: "#007BFC" },
  { keywords: ["neon", "neontech"], resource: "brand_neon", color: "#00D084" },
  { keywords: ["planetscale"], resource: "brand_planetscale", color: "#000000" },
  { keywords: ["railway"], resource: "brand_railway", color: "#0B0D0E" },
  { keywords: ["elastic", "elasticsearch"], resource: "brand_elastic", color: "#00BFB3" },
  { keywords: ["snowflake"], resource: "brand_snowflake", color: "#29B5E8" },
  { keywords: ["databricks"], resource: "brand_databricks", color: "#FF3621" },
  { keywords: ["datadog"], resource: "brand_datadog", color: "#632CA6" },
  { keywords: ["sentry"], resource: "brand_sentry", color: "#362D59" },

  // AI 服务
  { keywords: ["openai", "chatgpt", "gpt"], resource: "brand_openai", color: "#10A37F" },
  { keywords: ["deepseek"], resource: "brand_deepseek", color: "#4D6BFE" },
  { keywords: ["anthropic", "claude"], resource: "brand_claude", color: "#D97757" },
  { keywords: ["kimi", "moonshot"], resource: "brand_kimi", color: "#000000" },
  { keywords: ["glm", "zhipu", "chatglm"], resource: "brand_zhipu", color: "#165DFF" },
  { keywords: ["qwen", "tongyi", "通义千问"], resource: "brand_qwen", color: "#615CED" },
  { keywords: ["doubao", "豆包"], resource: "brand_doubao", color: "#7C3AED" },

  // 加密、金融与密码管理
  { keywords: ["coinbase"], resource: "brand_coinbase", color: "#0052FF" },
  { keywords: ["binance", "bnb", "币安"], resource: "brand_binance", color: "#F0B90B" },
  { keywords: ["kraken"], resource: "brand_kraken", color: "#0081C2" },
  { keywords: ["kucoin", "kcs"], resource: "brand_kucoin", color: "#0093DD" },
  { keywords: ["cryptocom", "cro"], resource: "brand_cryptocom", color: "#0052FF" },
  { keywords: ["paypal", "贝宝"], resource: "brand_paypal", color: "#003087" },
  { keywords: ["stripe"], resource: "brand_stripe", color: "#635BFF" },
  { keywords: ["shopify"], resource: "brand_shopify", color: "#95BF47" },
  { keywords: ["bitwarden", "bw"], resource: "brand_bitwarden", color: "#175DDC" },
  { keywords: ["1password", "1pw"], resource: "brand_1password", color: "#0094F5" },
  { keywords: ["lastpass"], resource: "brand_lastpass", color: "#0D51A5" },
  { keywords: ["proton", "protonmail", "protonpass"], resource: "brand_proton", color: "#6D4AFF" },
  { keywords: ["tutanota", "tuta"], resource: "brand_tutanota", color: "#46A0EA" },
  { keywords: ["fastmail"], resource: "brand_fastmail", color: "#1D8FF1" },
  { keywords: ["nordpass"], resource: "brand_nordpass", color: "#46C168" },
  { keywords: ["dashlane"], resource: "brand_dashlane", color: "#0C4B82" },

  // 游戏与娱乐
  { keywords: ["twitch"], resource: "brand_twitch", color: "#9146FF" },
  { keywords: ["epic", "epicgames"], resource: "brand_epic", color: "#2E2E2E" },
  { keywords: ["xbox"], resource: "brand_xbox", color: "#107C10" },
  { keywords: ["playstation", "psn", "ps", "索尼"], resource: "brand_playstation", color: "#0070D1" },
  { keywords: ["nintendo", "任天堂"], resource: "brand_nintendo", color: "#E60012" }
];

/**
 * 品牌官网：resource → 域名，仅收录可确认的官方站点；未收录不展示，避免指错。
 */
export const BRAND_SITES: Record<string, string> = {
  'brand_google': 'google.com', 'brand_microsoft': 'microsoft.com', 'brand_apple': 'apple.com',
  'brand_facebook': 'facebook.com', 'brand_instagram': 'instagram.com', 'brand_x': 'x.com',
  'brand_linkedin': 'linkedin.com', 'brand_reddit': 'reddit.com', 'brand_telegram': 'telegram.org',
  'brand_discord': 'discord.com', 'brand_slack': 'slack.com', 'brand_spotify': 'spotify.com',
  'brand_yahoo': 'yahoo.com', 'brand_firefox': 'mozilla.org', 'brand_mailru': 'mail.ru',
  'brand_yandex': 'yandex.com', 'brand_notion': 'notion.so', 'brand_zoom': 'zoom.us',
  'brand_dropbox': 'dropbox.com', 'brand_pinterest': 'pinterest.com', 'brand_tiktok': 'tiktok.com',
  'brand_line': 'line.me', 'brand_wechat': 'weixin.qq.com', 'brand_weibo': 'weibo.com',
  'brand_bilibili': 'bilibili.com', 'brand_zhihu': 'zhihu.com', 'brand_baidu': 'baidu.com',
  'brand_xiaomi': 'mi.com', 'brand_alipay': 'alipay.com',
  'brand_github': 'github.com', 'brand_gitlab': 'gitlab.com', 'brand_bitbucket': 'bitbucket.org',
  'brand_docker': 'docker.com', 'brand_aws': 'aws.amazon.com', 'brand_amazon': 'amazon.com',
  'brand_azure': 'azure.microsoft.com', 'brand_gcp': 'cloud.google.com', 'brand_cloudflare': 'cloudflare.com',
  'brand_aliyun': 'aliyun.com', 'brand_tencentcloud': 'cloud.tencent.com', 'brand_huaweicloud': 'huaweicloud.com',
  'brand_okta': 'okta.com', 'brand_salesforce': 'salesforce.com', 'brand_digitalocean': 'digitalocean.com',
  'brand_vercel': 'vercel.com', 'brand_netlify': 'netlify.com', 'brand_jira': 'atlassian.com',
  'brand_asana': 'asana.com', 'brand_gitee': 'gitee.com', 'brand_heroku': 'heroku.com',
  'brand_supabase': 'supabase.com', 'brand_mongodb': 'mongodb.com', 'brand_redis': 'redis.io',
  'brand_npm': 'npmjs.com', 'brand_jetbrains': 'jetbrains.com', 'brand_pypi': 'pypi.org',
  'brand_hetzner': 'hetzner.com', 'brand_render': 'render.com', 'brand_backblaze': 'backblaze.com',
  'brand_vultr': 'vultr.com', 'brand_neon': 'neon.tech', 'brand_planetscale': 'planetscale.com',
  'brand_railway': 'railway.app', 'brand_elastic': 'elastic.co', 'brand_snowflake': 'snowflake.com',
  'brand_databricks': 'databricks.com', 'brand_datadog': 'datadoghq.com', 'brand_sentry': 'sentry.io',
  'brand_openai': 'openai.com', 'brand_deepseek': 'deepseek.com', 'brand_claude': 'claude.ai',
  'brand_kimi': 'kimi.com', 'brand_zhipu': 'zhipuai.cn', 'brand_qwen': 'tongyi.aliyun.com',
  'brand_doubao': 'doubao.com',
  'brand_coinbase': 'coinbase.com', 'brand_binance': 'binance.com', 'brand_kraken': 'kraken.com',
  'brand_kucoin': 'kucoin.com', 'brand_cryptocom': 'crypto.com', 'brand_paypal': 'paypal.com',
  'brand_stripe': 'stripe.com', 'brand_shopify': 'shopify.com', 'brand_bitwarden': 'bitwarden.com',
  'brand_1password': '1password.com', 'brand_lastpass': 'lastpass.com', 'brand_proton': 'proton.me',
  'brand_tutanota': 'tutanota.com', 'brand_fastmail': 'fastmail.com', 'brand_nordpass': 'nordpass.com',
  'brand_dashlane': 'dashlane.com', 'brand_twitch': 'twitch.tv', 'brand_epic': 'epicgames.com',
  'brand_xbox': 'xbox.com', 'brand_playstation': 'playstation.com', 'brand_nintendo': 'nintendo.com',
};

/**
 * 品牌素材静态映射：resource → 图片资源。
 * 仅收录 media 目录已存在的 brand_xxx.png；未命中映射时回退兜底头像（色块 + 首字母）。
 */
export const BRAND_ICONS: Record<string, Resource> = {
  'brand_google': $r('app.media.brand_google'),
  'brand_apple': $r('app.media.brand_apple'),
  'brand_facebook': $r('app.media.brand_facebook'),
  'brand_instagram': $r('app.media.brand_instagram'),
  'brand_x': $r('app.media.brand_x'),
  'brand_reddit': $r('app.media.brand_reddit'),
  'brand_telegram': $r('app.media.brand_telegram'),
  'brand_discord': $r('app.media.brand_discord'),
  'brand_spotify': $r('app.media.brand_spotify'),
  'brand_notion': $r('app.media.brand_notion'),
  'brand_zoom': $r('app.media.brand_zoom'),
  'brand_dropbox': $r('app.media.brand_dropbox'),
  'brand_github': $r('app.media.brand_github'),
  'brand_gitlab': $r('app.media.brand_gitlab'),
  'brand_bitbucket': $r('app.media.brand_bitbucket'),
  'brand_docker': $r('app.media.brand_docker'),
  'brand_gcp': $r('app.media.brand_gcp'),
  'brand_cloudflare': $r('app.media.brand_cloudflare'),
  'brand_aliyun': $r('app.media.brand_aliyun'),
  'brand_aws': $r('app.media.brand_aws'),
  'brand_azure': $r('app.media.brand_azure'),
  'brand_tencentcloud': $r('app.media.brand_tencentcloud'),
  'brand_huaweicloud': $r('app.media.brand_huaweicloud'),
  'brand_okta': $r('app.media.brand_okta'),
  'brand_deepseek': $r('app.media.brand_deepseek'),
  'brand_claude': $r('app.media.brand_claude'),
  'brand_openai': $r('app.media.brand_openai'),
  'brand_kraken': $r('app.media.brand_kraken'),
  'brand_coinbase': $r('app.media.brand_coinbase'),
  'brand_binance': $r('app.media.brand_binance'),
  'brand_kucoin': $r('app.media.brand_kucoin'),
  'brand_paypal': $r('app.media.brand_paypal'),
  'brand_stripe': $r('app.media.brand_stripe'),
  'brand_shopify': $r('app.media.brand_shopify'),
  'brand_bitwarden': $r('app.media.brand_bitwarden'),
  'brand_1password': $r('app.media.brand_1password'),
  'brand_lastpass': $r('app.media.brand_lastpass'),
  'brand_proton': $r('app.media.brand_proton'),
  'brand_twitch': $r('app.media.brand_twitch'),
  'brand_epic': $r('app.media.brand_epic'),
  'brand_playstation': $r('app.media.brand_playstation'),
  'brand_microsoft': $r('app.media.brand_microsoft'),
  'brand_linkedin': $r('app.media.brand_linkedin'),
  'brand_slack': $r('app.media.brand_slack'),
  'brand_yahoo': $r('app.media.brand_yahoo'),
  'brand_firefox': $r('app.media.brand_firefox'),
  'brand_mailru': $r('app.media.brand_mailru'),
  'brand_yandex': $r('app.media.brand_yandex'),
  'brand_amazon': $r('app.media.brand_amazon'),
  'brand_salesforce': $r('app.media.brand_salesforce'),
  'brand_xbox': $r('app.media.brand_xbox'),
  'brand_tutanota': $r('app.media.brand_tutanota'),
  'brand_digitalocean': $r('app.media.brand_digitalocean'),
  'brand_vercel': $r('app.media.brand_vercel'),
  'brand_netlify': $r('app.media.brand_netlify'),
  'brand_jira': $r('app.media.brand_jira'),
  'brand_asana': $r('app.media.brand_asana'),
  'brand_pinterest': $r('app.media.brand_pinterest'),
  'brand_tiktok': $r('app.media.brand_tiktok'),
  'brand_line': $r('app.media.brand_line'),
  'brand_wechat': $r('app.media.brand_wechat'),
  'brand_weibo': $r('app.media.brand_weibo'),
  'brand_bilibili': $r('app.media.brand_bilibili'),
  'brand_zhihu': $r('app.media.brand_zhihu'),
  'brand_baidu': $r('app.media.brand_baidu'),
  'brand_xiaomi': $r('app.media.brand_xiaomi'),
  'brand_alipay': $r('app.media.brand_alipay'),
  'brand_gitee': $r('app.media.brand_gitee'),
  'brand_heroku': $r('app.media.brand_heroku'),
  'brand_supabase': $r('app.media.brand_supabase'),
  'brand_mongodb': $r('app.media.brand_mongodb'),
  'brand_kimi': $r('app.media.brand_kimi'),
  'brand_zhipu': $r('app.media.brand_zhipu'),
  'brand_qwen': $r('app.media.brand_qwen'),
  'brand_doubao': $r('app.media.brand_doubao'),
  'brand_nordpass': $r('app.media.brand_nordpass'),
  'brand_dashlane': $r('app.media.brand_dashlane'),
  'brand_redis': $r('app.media.brand_redis'),
  'brand_npm': $r('app.media.brand_npm'),
  'brand_jetbrains': $r('app.media.brand_jetbrains'),
  'brand_datadog': $r('app.media.brand_datadog'),
  'brand_pypi': $r('app.media.brand_pypi'),
  'brand_hetzner': $r('app.media.brand_hetzner'),
  'brand_render': $r('app.media.brand_render'),
  'brand_backblaze': $r('app.media.brand_backblaze'),
  'brand_vultr': $r('app.media.brand_vultr'),
  'brand_neon': $r('app.media.brand_neon'),
  'brand_sentry': $r('app.media.brand_sentry'),
  'brand_planetscale': $r('app.media.brand_planetscale'),
  'brand_railway': $r('app.media.brand_railway'),
  'brand_elastic': $r('app.media.brand_elastic'),
  'brand_snowflake': $r('app.media.brand_snowflake'),
  'brand_databricks': $r('app.media.brand_databricks'),
};

/** 兜底头像预设色板，按标识串哈希取色 */
const FALLBACK_PALETTE: string[] = [
  "#4285F4", "#00A4EF", "#E1306C", "#0A66C2",
  "#26A5E4", "#5865F2", "#1DB954", "#6001D2",
  "#FC6D26", "#2496ED", "#FF6A00", "#10A37F",
  "#4D6BFE", "#D97757", "#635BFF", "#95BF47"
];

/** 归一化：小写、去除空格与标点，保留字母、数字与中文 */
export function normalizeLabel(input: string): string {
  return input.toLowerCase().replace(/[^a-z0-9\u4e00-\u9fa5]/g, "");
}

/** 从 otpauth 串解析 issuer，缺失时退回 fallback 前缀，再退回 fallback 整体 */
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
    const idx = fallback.search(/[:\s]/);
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

/** 兜底头像文字：标识前两个字符，大写；为空返回 # */
export function fallbackInitials(label: string): string {
  const cleaned = label.replace(/[^a-zA-Z0-9\u4e00-\u9fa5]/g, "");
  if (!cleaned) {
    return "#";
  }
  return cleaned.slice(0, 2).toUpperCase();
}
