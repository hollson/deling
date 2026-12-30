# 账号头像与品牌 Logo 方案

> 目标：列表项左侧增加账号标识——热门品牌显示对应 Logo，未命中的用「色块 + 首二字母」头像兜底。与 Google / Microsoft Authenticator 通行做法一致。本文为方案与清单，不含实现代码。

## 一、结论

方案合理，值得做。标识位放在 `TOTPItem` 行首，与右侧倒计时环、中间标题/验证码并列；品牌图与兜底头像尺寸、圆角保持一致。

## 二、识别数据来源

匹配按以下优先级取标识串：

1. `raw`（原始 otpauth 串）中的 `issuer=` 参数；
2. `alias` 前缀（`Issuer:account`、`Issuer account` 形式）；
3. `alias` 整体。

现状：`ProcessSecret` 已解析出 `issuer`，但 `ISecretItem` / `SecretClass` 未落库该字段。实现时二选一：
- **不改存储**：在组件层从 `raw` 提取 `issuer=`；
- **改存储**：数据结构增加 `issuer` 字段，扫码/录入时一并保存。

## 三、匹配链路

1. 取标识串（issuer 优先，其次 alias）；
2. 归一化：去空格、去标点、转小写；
3. 查品牌映射表（每项含若干别名关键词）；
4. 命中 → 渲染品牌 Logo；未命中 → 兜底头像。

## 四、品牌清单

> 品牌色为兜底备用值，实际以素材配色为准；标「深色底反白」的品牌需另出反白版本。下表按类别分组，可分批收集素材。

### 4.1 互联网与社交

| 品牌 | 匹配关键词（归一化后） | 素材文件名 | 备用品牌色 | 备注 |
|---|---|---|---|---|
| Google | google, gmail, gmail.com | `brand_google.png` | #4285F4 | |
| Microsoft | microsoft, outlook, hotmail, office, 365 | `brand_microsoft.png` | #00A4EF | |
| Apple | apple, icloud | `brand_apple.png` | #000000 | 深色底反白 |
| Facebook | facebook, meta | `brand_facebook.png` | #1877F2 | |
| Instagram | instagram, ins | `brand_instagram.png` | #E1306C | |
| X / Twitter | twitter, x | `brand_x.png` | #000000 | 深色底反白 |
| LinkedIn | linkedin | `brand_linkedin.png` | #0A66C2 | |
| Reddit | reddit | `brand_reddit.png` | #FF4500 | |
| Telegram | telegram, tg | `brand_telegram.png` | #26A5E4 | |
| Discord | discord | `brand_discord.png` | #5865F2 | |
| Slack | slack | `brand_slack.png` | #4A154B | |
| Spotify | spotify | `brand_spotify.png` | #1DB954 | |
| Yahoo | yahoo, yahoo mail | `brand_yahoo.png` | #6001D2 | |
| Notion | notion | `brand_notion.png` | #000000 | 深色底反白 |
| Zoom | zoom | `brand_zoom.png` | #2D8CFF | |
| Dropbox | dropbox | `brand_dropbox.png` | #0061FF | |

### 4.2 开发与云

| 品牌 | 匹配关键词 | 素材文件名 | 备用品牌色 | 备注 |
|---|---|---|---|---|
| GitHub | github | `brand_github.png` | #181717 | 深色底反白 |
| GitLab | gitlab | `brand_gitlab.png` | #FC6D26 | |
| Bitbucket | bitbucket | `brand_bitbucket.png` | #0052CC | |
| Docker | docker | `brand_docker.png` | #2496ED | |
| Amazon AWS | amazon, aws, aws.amazon | `brand_amazon.png` | #FF9900 | |
| Microsoft Azure | azure, microsoft azure | `brand_azure.png` | #0078D4 | |
| Google Cloud | gcp, google cloud, googlecloud | `brand_gcp.png` | #4285F4 | |
| Cloudflare | cloudflare, cf | `brand_cloudflare.png` | #F48120 | |
| 阿里云 | aliyun, alibaba cloud, 阿里云 | `brand_aliyun.png` | #FF6A00 | 控制台虚拟 MFA（TOTP） |
| 腾讯云 | tencent cloud, qcloud, 腾讯云 | `brand_tencentcloud.png` | #0052CC | 控制台虚拟 MFA（TOTP） |
| 华为云 | huawei cloud, hwc, 华为云 | `brand_huaweicloud.png` | #E60012 | 控制台虚拟 MFA（TOTP） |
| Okta | okta | `brand_okta.png` | #007DC1 | |
| Salesforce | salesforce, sfdc | `brand_salesforce.png` | #00A1E0 | |

### 4.3 AI 服务

| 品牌 | 匹配关键词 | 素材文件名 | 备用品牌色 | 备注 |
|---|---|---|---|---|
| OpenAI / ChatGPT | openai, chatgpt, gpt | `brand_openai.png` | #10A37F | 支持验证器应用（TOTP） |
| DeepSeek | deepseek, deep seek | `brand_deepseek.png` | #4D6BFE | 2FA 选项以账号内实际页面为准 |
| Anthropic / Claude | anthropic, claude | `brand_claude.png` | #D97757 | 2FA 选项以账号内实际页面为准 |

### 4.4 加密、金融与密码管理

| 品牌 | 匹配关键词 | 素材文件名 | 备用品牌色 | 备注 |
|---|---|---|---|---|
| Coinbase | coinbase | `brand_coinbase.png` | #0052FF | |
| Binance | binance, bnb | `brand_binance.png` | #F0B90B | |
| Kraken | kraken | `brand_kraken.png` | #50829A | |
| KuCoin | kucoin, kcs | `brand_kucoin.png` | #0093DD | |
| Crypto.com | crypto.com, cro | `brand_cryptocom.png` | #0052FF | |
| PayPal | paypal | `brand_paypal.png` | #003087 | |
| Stripe | stripe | `brand_stripe.png` | #635BFF | |
| Shopify | shopify | `brand_shopify.png` | #95BF47 | |
| Bitwarden | bitwarden, bw | `brand_bitwarden.png` | #175DDC | |
| 1Password | 1password, 1pw | `brand_1password.png` | #0094F5 | |
| LastPass | lastpass | `brand_lastpass.png` | #0D51A5 | |
| Proton | proton, protonmail, proton pass | `brand_proton.png` | #6D4AFF | |
| Tutanota | tutanota, tuta | `brand_tutanota.png` | #46A0EA | |
| Fastmail | fastmail | `brand_fastmail.png` | #1D8FF1 | |

### 4.5 游戏与娱乐

| 品牌 | 匹配关键词 | 素材文件名 | 备用品牌色 | 备注 |
|---|---|---|---|---|
| Twitch | twitch | `brand_twitch.png` | #9146FF | |
| Epic Games | epic games, epic | `brand_epic.png` | #2E2E2E | 深色底反白 |
| Xbox | xbox | `brand_xbox.png` | #107C10 | |
| PlayStation | playstation, psn, ps | `brand_playstation.png` | #0070D1 | |
| Nintendo | nintendo | `brand_nintendo.png` | #E60012 | |

> 说明：
> - 清单可后续增补；不在表内的服务一律走兜底头像，不临时塞图。
> - 国内 C 端账户（微信、支付宝、淘宝、京东、抖音、B 站、网易、百度等）多为短信 / 扫码验证，普遍不提供 TOTP，未列入。
> - 是否支持 TOTP 以各服务账号安全设置页为准；个别服务可能仅付费版支持验证器应用。

## 四之二、详情页官网入口

详情页「网址」行复用同一张品牌表：`BRAND_SITES`（`BrandLogo.ets`）按 `resource` 给出官方域名，`matchSite(label)` 命中才返回。

- 信息行顺序：标题、网址、账号、参数、添加时间（网址紧跟标题，先认出是哪家站再看账号）。
- 只收录可确认的官方站点，未收录或未命中一律不显示，不猜、不拼域名。
- 展示为纯域名（`github.com`），不展示 `https://`；点击用 `JumpToApp.browser` 打开系统浏览器。
- 与品牌 Logo 共用一次匹配结果，不新增字段、不改备份格式。

## 五、兜底头像规则

- 形状：与品牌图同尺寸圆形（52vp），`clip(true)` 裁掉溢出背景。
- 文字：标识前两个字母，大写，22vp SemiBold，白色；标识为空显示 `#`。
- 配色：兜底头像（未命中品牌或图标缺失）统一对标识串做哈希，从预设色板取一色作背景，不使用品牌色。
- 品牌图加载失败时，也回退到兜底头像，不出现空白位。

## 六、素材规范

- 目录：`features/accounts/src/main/resources/base/media/`（品牌图可放其子目录 `brand/`）。
- 命名：全小写、下划线分隔，前缀 `brand_`。
- 格式：PNG，透明底，正方形；列表显示 44vp，素材按 192×192 出图，适配高分屏及详情页同尺寸头像。
- 裁切：圆角/圆形由组件 `borderRadius` 处理，素材不预裁圆。
- 商标：图标归各品牌方所有，仅作标识性使用；保留原始配色与造型，不改色、不重绘变形。

## 七、落地改动点（后续实现）

1. **数据**：确认是否为 `ISecretItem` / `SecretClass` 增加 `issuer`，或统一从 `raw` 解析。
2. **映射表**：在 accounts 模块 `common/` 内建静态表（关键词 → 资源名 / 备用色）。
3. **组件**：`TOTPItem` 行首插入头像位，`Image` 渲染品牌图，`Text` 色块渲染兜底。
4. **资源**：品牌图入 `media/`；`float.json` 补头像尺寸，`color.json` 补兜底色板。
5. **工具**：品牌归一化与哈希取色可下沉到 `utils`，便于复用。

## 八、边界

- 不内置冷门或私有服务图标；
- 不内置同类验证器自身图标；
- 兜底头像仅作区分，不代表品牌归属。

## 九、素材采集与复现

- 采集脚本：`scripts/brand_assets/fetch_brands.py`，分两组：
  - **color 组（多色）**：thesvg（MIT，jsDelivr `gh/glincker/thesvg@3.1.0`）拉取官方多色 SVG，**保留品牌原色、不注入单色**；
  - **mono 组（单色）**：simple-icons（CC0，jsDelivr @16.41.0）与 Font Awesome Free（CC BY 4.0，unpkg @6.5.2），单色图形注入品牌色。
  - 两组统一由 Pillow 合成 192×192 透明底 PNG：先按 512px 渲染并裁掉源图标自带的透明边距（trim），再按 10px 安全边距等比缩放、居中贴回；`scripts/pad_brand_icons.py` 进一步规整到 22px 边距，输出到 `features/accounts/src/main/resources/base/media/`。
  - 用法：`python3 fetch_brands.py`（全量）、`--color`（仅多色组）、`--mono`（仅单色组）。
- SVG 源图入库至 `scripts/brand_assets/svg/`，与脚本、成品 PNG 一并版本管理：可离线按任意分辨率重出 PNG，品牌标识变更也能以矢量 diff 审查。
- 静态映射表 `BRAND_ICONS` 只收录 media 中已存在的 PNG；未收录品牌走兜底头像。

### 9.1 thesvg 图形图标（保留原色，不注入单色）

| 品牌 | 素材 | 说明 |
|---|---|---|
| Google | `brand_google.png` | 四色 G |
| Microsoft | `brand_microsoft.png` | 红/绿/蓝/黄四格 |
| Instagram | `brand_instagram.png` | 紫粉橙渐变相机 |
| Slack | `brand_slack.png` | 青/绿/品红/黄四色井号 |
| Google Cloud | `brand_gcp.png` | 四色云 |
| GitLab | `brand_gitlab.png` | 红橙狐狸头 |
| PayPal | `brand_paypal.png` | 深蓝 + 浅蓝叠层 |
| Shopify | `brand_shopify.png` | 绿色购物袋 |
| Reddit | `brand_reddit.png` | 橙色圆底机器人 |
| Dropbox | `brand_dropbox.png` | 蓝底白块 |
| Coinbase | `brand_coinbase.png` | 蓝环 + 中心圆点（SI 原为字标，已换图形图标） |
| Zoom | `brand_zoom.png` | 蓝底白 Z（SI 原为字标，已换图形图标） |
| Docker | `brand_docker.png` | 蓝鲸 + 背上集装箱（SI 版缺集装箱，已换图形图标） |
| Claude | `brand_claude.png` | 橙色星花（SI 原为 Anthropic 字标 A，已换产品图标） |

### 9.2 暂未还原多色（免费源仅有单色，保留现状）

- **Asana**：官方四色心形，免费源仅单色红；**Amazon**：橙黑笑嘴，免费源单色；**Binance**：黄黑，免费源单色黄。三者维持现有单色 PNG。
- 源库未提供、暂用兜底的品牌：AWS、Azure、Crypto.com、Fastmail、Kraken、Nintendo、OpenAI、腾讯云。
- 后续拿到官方/合规多色素材后，按 `brand_<resource>.png` 命名放入 media，在脚本 `COLOR_BRANDS` 登记，并在 `BRAND_ICONS` 补一条 `$r` 映射即可。
