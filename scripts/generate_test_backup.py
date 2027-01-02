#!/usr/bin/env python3
"""生成 N 个账号的加密备份 JSON 测试文件，格式与 BackupCipher.ets 完全一致。

用法：python3 scripts/generate_test_backup.py [数量] [输出路径]
默认 1000 个，输出 scripts/test_backup_1000.json，口令写死 88888888。
"""
import base64
import json
import random
import secrets as pysecrets
import sys
from pathlib import Path

from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.primitives import hashes

PASSPHRASE = "88888888"
VERSION = 1
ITER = 600000
APP_NAME = "Deling Authenticator"
APP_VERSION = "1.0.0"

BASE32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"

# 有 logo 的发行方（对应 features/accounts 的 brand_*.png）
LOGO_ISSUERS = [
    "1Password", "Alipay", "Aliyun", "Amazon", "Apple", "Asana", "AWS", "Azure",
    "Backblaze", "Baidu", "Bilibili", "Binance", "Bitbucket", "Bitwarden",
    "Claude", "Cloudflare", "Coinbase", "Dashlane", "Databricks", "Datadog",
    "DeepSeek", "DigitalOcean", "Discord", "Docker", "Dropbox", "Elastic",
    "Epic Games", "Facebook", "Firefox", "Google Cloud", "Gitee", "GitHub",
    "GitLab", "Google", "Heroku", "Hetzner", "Huawei Cloud", "Instagram",
    "JetBrains", "Jira", "Kimi", "Kraken", "KuCoin", "LastPass", "LINE",
    "LinkedIn", "Mail.ru", "Microsoft", "MongoDB", "Neon", "Netlify",
    "NordPass", "Notion", "npm", "Okta", "OpenAI", "PayPal", "Pinterest",
    "PlanetScale", "PlayStation", "Proton", "PyPI", "Qwen", "Railway",
    "Reddit", "Redis", "Render", "Salesforce", "Sentry", "Shopify", "Slack",
    "Snowflake", "Spotify", "Stripe", "Supabase", "Telegram", "Tencent Cloud",
    "TikTok", "Tutanota", "Twitch", "Vercel", "Vultr", "WeChat", "Weibo",
    "X", "Xiaomi", "Yahoo", "Yandex", "Zhihu", "Zhipu", "Zoom",
]

# 无 logo 的发行方（少量，走首字母头像）
NO_LOGO_ISSUERS = [
    "公司内网VPN", "青竹云盘", "星辰邮件", "时光记账",
]

ACCOUNT_DOMAINS = [
    "gmail.com", "outlook.com", "qq.com", "163.com", "icloud.com",
    "proton.me", "hotmail.com", "foxmail.com",
]


def b32_secret(nbytes: int = 20) -> str:
    raw = pysecrets.token_bytes(nbytes)
    return base64.b32encode(raw).decode().rstrip("=")


def make_items(count: int) -> list:
    """按发行方分组生成条目：同发行方账号相邻，账号名唯一可区分。"""
    issuers = []
    # 每个发行方分配账号数，凑满 count；有 logo 的为主，无 logo 的少量穿插
    per = [3, 5, 8, 12, 20]
    total = 0
    idx = 0
    while total < count:
        pool = LOGO_ISSUERS if idx % 6 != 5 else NO_LOGO_ISSUERS
        # 无 logo 品牌只给小份额，保持“少部分”占比
        quota = per[idx % len(per)] if pool is LOGO_ISSUERS else 4
        num = min(quota, count - total)
        total += num
        # 池会循环复用，同一发行方可能再次出现：合并计数，保证打乱后仍各成一段
        merged = dict(issuers)
        merged[pool[idx % len(pool)]] = merged.get(pool[idx % len(pool)], 0) + num
        issuers = list(merged.items())
        idx += 1
    rng = random.Random(20261230)
    rng.shuffle(issuers)

    items = []
    used_accounts = set()
    n = 0
    for issuer, num in issuers:
        for i in range(1, num + 1):
            n += 1
            domain = pysecrets.choice(ACCOUNT_DOMAINS)
            account = f"user{n:04d}@{domain}" if i == 1 else f"user{n:04d}-{i}@{domain}"
            while account in used_accounts:
                account = f"user{n:04d}-{pysecrets.token_hex(2)}@{domain}"
            used_accounts.add(account)
            secret = b32_secret()
            digit, period, algo = 6, 30, "SHA1"
            r = rng.random()
            if r < 0.02:
                digit, period, algo = 8, 30, "SHA256"
            elif r < 0.04:
                digit, period, algo = 6, 60, "SHA512"
            raw = (
                f"otpauth://totp/{issuer}:{account}?secret={secret}"
                f"&issuer={issuer}&algorithm={algo}&digits={digit}&period={period}"
            )
            items.append({
                # 应用约定 TOTP 条目 type 固定为 "normal"（列表按此过滤），不是 "totp"
                "type": "normal",
                "issuer": issuer,
                "account": account,
                "note": "",
                "secret": secret,
                "digit": digit,
                "timeStep": period,
                "algorithm": algo,
                "raw": raw,
                "createdAt": 1767139200000 + n * 60000,
                "remark": "",
                "source": "scan",
                "sort": n,
            })
    return items


def encrypt_backup(plaintext: bytes) -> str:
    salt = pysecrets.token_bytes(16)
    iv = pysecrets.token_bytes(12)
    kdf = PBKDF2HMAC(algorithm=hashes.SHA256(), length=32, salt=salt, iterations=ITER)
    key = kdf.derive(PASSPHRASE.encode())
    salt_b64 = base64.b64encode(salt).decode()
    iv_b64 = base64.b64encode(iv).decode()
    aad = f"{VERSION}|{ITER}|{salt_b64}|{iv_b64}".encode()
    body = AESGCM(key).encrypt(iv, plaintext, aad)
    # 与 ArkTS doFinal 输出一致：密文在前，16 字节 Tag 拼在尾部
    cipher_b64 = base64.b64encode(body[:-16]).decode()
    tag_b64 = base64.b64encode(body[-16:]).decode()
    file_obj = {
        "appName": APP_NAME,
        "appVersion": APP_VERSION,
        "version": VERSION,
        "iter": ITER,
        "salt": salt_b64,
        "iv": iv_b64,
        "cipher": cipher_b64,
        "tag": tag_b64,
    }
    return json.dumps(file_obj, indent=2)


def main() -> None:
    count = int(sys.argv[1]) if len(sys.argv) > 1 else 1000
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).parent / "test_backup_1000.json"
    items = make_items(count)
    out.write_text(encrypt_backup(json.dumps(items, indent=2).encode()), encoding="utf-8")
    print(f"OK: {out} ({out.stat().st_size} bytes, {len(items)} items)")


if __name__ == "__main__":
    main()
