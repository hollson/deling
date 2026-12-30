#!/usr/bin/env python3
# 采集品牌 Logo 素材并统一合成 192×192 透明底 PNG 到 accounts media。
#   color 组：thesvg 多色官方图标，保留品牌原色，不注入单色；
#   mono  组：Simple Icons / Font Awesome 单色图标，注入品牌色。
# 用法：
#   python3 fetch_brands.py          # 生成全部
#   python3 fetch_brands.py --color  # 仅生成多色组
#   python3 fetch_brands.py --mono   # 仅生成单色组
import os
import re
import sys
import subprocess
import urllib.request
from PIL import Image

# resource: (thesvg slug, 变体)
# 变体：color / default；多色版本优先 color，无 color 时用 default。
COLOR_BRANDS = {
    "brand_google": ("google", "color"),
    "brand_microsoft": ("microsoft", "color"),
    "brand_instagram": ("instagram", "default"),
    "brand_slack": ("slack", "default"),
    "brand_gcp": ("google-cloud", "default"),
    "brand_gitlab": ("gitlab", "default"),
    "brand_paypal": ("paypal", "default"),
    "brand_shopify": ("shopify", "default"),
    "brand_reddit": ("reddit", "default"),
    "brand_dropbox": ("dropbox", "default"),
    "brand_coinbase": ("coinbase", "default"),
    "brand_zoom": ("zoom", "default"),
    "brand_docker": ("docker", "default"),
    "brand_claude": ("claude", "color"),
    "brand_aws": ("aws", "color"),
    "brand_azure": ("microsoft-azure", "default"),
    "brand_tencentcloud": ("tencentcloud", "color"),
    "brand_kraken": ("krakenjs", "default"),
    # 第二批
    "brand_kimi": ("kimi", "default"),
    "brand_gitee": ("gitee", "default"),
    "brand_doubao": ("doubao", "default"),
    "brand_xiaomi": ("xiaomi", "default"),
    "brand_baidu": ("baidu", "default"),
    "brand_zhipu": ("zhipu", "default"),
    "brand_wechat": ("wechat", "default"),
    "brand_nordpass": ("nordpass", "default"),
    "brand_heroku": ("heroku", "default"),
    "brand_supabase": ("supabase", "default"),
    "brand_mongodb": ("mongodb", "default"),
    "brand_firefox": ("firefox", "default"),
    "brand_mailru": ("maildotru", "default"),
}

# resource: (来源, 源 slug, 品牌色)
# 来源: si = simple-icons, fa = Font Awesome Free brands
MONO_BRANDS = {
    "brand_apple": ("si", "apple", "#000000"),
    "brand_facebook": ("si", "facebook", "#1877F2"),
    "brand_x": ("si", "x", "#000000"),
    "brand_telegram": ("si", "telegram", "#26A5E4"),
    "brand_discord": ("si", "discord", "#5865F2"),
    "brand_spotify": ("si", "spotify", "#1DB954"),
    "brand_notion": ("si", "notion", "#000000"),
    "brand_github": ("si", "github", "#181717"),
    "brand_bitbucket": ("si", "bitbucket", "#0052CC"),
    "brand_cloudflare": ("si", "cloudflare", "#F48120"),
    "brand_aliyun": ("si", "alibabacloud", "#FF6A00"),
    "brand_huaweicloud": ("si", "huawei", "#E60012"),
    "brand_okta": ("si", "okta", "#007DC1"),
    "brand_deepseek": ("si", "deepseek", "#4D6BFE"),
    "brand_binance": ("si", "binance", "#F0B90B"),
    "brand_kucoin": ("si", "kucoin", "#0093DD"),
    "brand_stripe": ("si", "stripe", "#635BFF"),
    "brand_bitwarden": ("si", "bitwarden", "#175DDC"),
    "brand_1password": ("si", "1password", "#0094F5"),
    "brand_lastpass": ("si", "lastpass", "#0D51A5"),
    "brand_proton": ("si", "protonmail", "#6D4AFF"),
    "brand_twitch": ("si", "twitch", "#9146FF"),
    "brand_epic": ("si", "epicgames", "#2E2E2E"),
    "brand_playstation": ("si", "playstation", "#0070D1"),
    "brand_tutanota": ("si", "tuta", "#46A0EA"),
    "brand_digitalocean": ("si", "digitalocean", "#0080FF"),
    "brand_vercel": ("si", "vercel", "#000000"),
    "brand_netlify": ("si", "netlify", "#00C7B7"),
    "brand_jira": ("si", "jira", "#0052CC"),
    "brand_asana": ("si", "asana", "#F06A6A"),
    "brand_pinterest": ("si", "pinterest", "#E60023"),
    "brand_tiktok": ("si", "tiktok", "#000000"),
    "brand_amazon": ("fa", "amazon", "#FF9900"),
    "brand_salesforce": ("fa", "salesforce", "#00A1E0"),
    "brand_xbox": ("fa", "xbox", "#107C10"),
    "brand_line": ("fa", "line", "#00B900"),
    "brand_linkedin": ("fa", "linkedin", "#0A66C2"),
    "brand_yahoo": ("fa", "yahoo", "#6001D2"),
    # thesvg 单色标：源 ts，注入黑色（OpenAI 官方黑标）
    "brand_openai": ("ts", "openai", "#000000"),
    # 第二批单色标
    "brand_alipay": ("si", "alipay", "#1677FF"),
    "brand_qwen": ("si", "qwen", "#615CED"),
    "brand_bilibili": ("si", "bilibili", "#FB7299"),
    "brand_zhihu": ("si", "zhihu", "#0084FF"),
    "brand_weibo": ("fa", "weibo", "#E6162D"),
    "brand_dashlane": ("si", "dashlane", "#0C4B82"),
    # 第三批 IT 平台（均已核实支持 TOTP 2FA）
    "brand_redis": ("si", "redis", "#DC382D"),
    "brand_npm": ("si", "npm", "#CB3837"),
    "brand_jetbrains": ("si", "jetbrains", "#000000"),
    "brand_datadog": ("si", "datadog", "#632CA6"),
    "brand_pypi": ("si", "pypi", "#3775A9"),
    "brand_hetzner": ("si", "hetzner", "#D80621"),
    "brand_render": ("si", "render", "#4635E1"),
    "brand_backblaze": ("si", "backblaze", "#F52B26"),
    "brand_vultr": ("si", "vultr", "#007BFC"),
    "brand_neon": ("si", "neon", "#00D084"),
    "brand_sentry": ("si", "sentry", "#362D59"),
    "brand_planetscale": ("si", "planetscale", "#000000"),
    "brand_railway": ("si", "railway", "#0B0D0E"),
    "brand_elastic": ("si", "elastic", "#00BFB3"),
    "brand_snowflake": ("si", "snowflake", "#29B5E8"),
    "brand_databricks": ("si", "databricks", "#FF3621"),
    "brand_yandex": ("ts", "yandex", "#FC0000"),
}

TS_URL = "https://cdn.jsdelivr.net/gh/glincker/thesvg@3.1.0/public/icons/{slug}/{variant}.svg"
SI_URL = "https://cdn.jsdelivr.net/gh/simple-icons/simple-icons@16.41.0/icons/{slug}.svg"
FA_URL = "https://unpkg.com/@fortawesome/fontawesome-free@6.5.2/svgs/brands/{slug}.svg"

HERE = os.path.dirname(os.path.abspath(__file__))
SVG_DIR = os.path.join(HERE, "svg")
MEDIA = os.path.abspath(os.path.join(HERE, "..", "..", "features", "accounts",
                                       "src", "main", "resources", "base", "media"))
SIZE = 192         # 画布边长（2× 于列表 44vp，适配高分屏与更大头像）
PADDING = 10      # 四周安全边距，图标最大边长 = SIZE - 2*PADDING
INNER = SIZE - 2 * PADDING
RENDER = 512      # 先按高分辨率转位图，裁剪透明边距后再缩放，边缘更平滑

os.makedirs(SVG_DIR, exist_ok=True)
os.makedirs(MEDIA, exist_ok=True)


def fetch(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "open-authenticator/1.0"})
    with urllib.request.urlopen(req, timeout=15) as resp:
        return resp.read().decode("utf-8", "ignore")


def compose(svg_path: str, png_path: str) -> None:
    # 高分辨率转位图 → 裁掉源图标自带的透明边距 → 等比缩放到 INNER → 居中贴回透明画布
    tmp_png = png_path + ".tmp.png"
    subprocess.run(
        ["rsvg-convert", "-w", str(RENDER), svg_path, "-o", tmp_png],
        check=True, capture_output=True,
    )
    icon = Image.open(tmp_png).convert("RGBA")
    bbox = icon.getbbox()
    if bbox:
        icon = icon.crop(bbox)
    scale = min(INNER / icon.width, INNER / icon.height)
    icon = icon.resize((max(1, round(icon.width * scale)),
                        max(1, round(icon.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.paste(icon, ((SIZE - icon.width) // 2, (SIZE - icon.height) // 2), icon)
    canvas.save(png_path)
    os.remove(tmp_png)


def build_color(resource: str, slug: str, variant: str) -> None:
    svg = fetch(TS_URL.format(slug=slug, variant=variant))
    svg_path = os.path.join(SVG_DIR, f"{resource}.svg")
    with open(svg_path, "w", encoding="utf-8") as f:
        f.write(svg)
    compose(svg_path, os.path.join(MEDIA, f"{resource}.png"))


def build_mono(resource: str, source: str, slug: str, color: str) -> None:
    if source == "ts":
        url = TS_URL.format(slug=slug, variant="default")
    else:
        url = (SI_URL if source == "si" else FA_URL).format(slug=slug)
    svg = fetch(url)
    # 单色标：把现有 fill 统一替换为品牌色；根节点无 fill 时补注入
    svg = re.sub(r'fill="[^"]*"', f'fill="{color}"', svg)
    if "fill=" not in svg.split(">", 1)[0]:
        svg = svg.replace("<svg ", f'<svg fill="{color}" ', 1)
    svg_path = os.path.join(SVG_DIR, f"{resource}.svg")
    with open(svg_path, "w", encoding="utf-8") as f:
        f.write(svg)
    compose(svg_path, os.path.join(MEDIA, f"{resource}.png"))


def run(brands: dict, mode: str) -> None:
    ok, miss = [], []
    for resource, spec in brands.items():
        try:
            if mode == "color":
                build_color(resource, spec[0], spec[1])
            else:
                build_mono(resource, spec[0], spec[1], spec[2])
            ok.append(resource)
            print(f"OK  {resource} ({mode}:{spec})")
        except Exception as e:  # noqa: BLE001
            miss.append(resource)
            print(f"MISS {resource} ({spec}): {e}")
    print(f"\n[{mode}] 成功 {len(ok)}，缺失 {len(miss)}")
    if miss:
        print("缺失:", ", ".join(miss))


def main() -> None:
    want = set(sys.argv[1:])
    if "--mono" in want:
        run(MONO_BRANDS, "mono")
    elif "--color" in want:
        run(COLOR_BRANDS, "color")
    else:
        run(COLOR_BRANDS, "color")
        run(MONO_BRANDS, "mono")


if __name__ == "__main__":
    main()
