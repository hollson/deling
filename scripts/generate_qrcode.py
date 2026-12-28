#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
生成用于真机扫码测试的 otpauth:// 二维码。

用途：
    把这里配置好的账号参数批量生成二维码 PNG，同时保存一份 accounts.csv 清单；
    用 Open Authenticator 真机走到「扫描添加」扫这张码即可。

用法（在项目根目录执行）：
    # 默认：批量生成全部测试账号的 PNG + accounts.csv，不在终端打印二维码
    python3 scripts/generate_qrcode.py

    # 只生成品牌头像测试账号
    python3 scripts/generate_qrcode.py --brand

    # 只生成指定序号的单条账号（1 起）
    python3 scripts/generate_qrcode.py --index 3

    # 命令行覆盖参数
    python3 scripts/generate_qrcode.py --secret JBSWY3DPEHPK3PXP --issuer Test --digits 8 --period 60

    # 同时在终端打印字符二维码（默认只保存 PNG）
    python3 scripts/generate_qrcode.py --terminal

依赖：
    qrcode（生成二维码）、Pillow（保存图片，qrcode 会一并装）
    安装：pip3 install qrcode[pil]

输出：
    scripts/qrcodes/ 目录下的 PNG 二维码 + accounts.csv 清单（label/issuer/account/参数/密钥/URL）。
"""

import argparse
import base64
import hashlib
import hmac
import os
import struct
import time
import urllib.parse

import qrcode

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "qrcodes")

# ---------------------------------------------------------------------------
# 测试账号配置：批量模式下读取这里；单条模式取第一条并被命令行参数覆盖。
# 想加测试账号，直接往 ACCOUNTS 里加 dict 即可。
# ---------------------------------------------------------------------------
ACCOUNTS = [
    # ---- 参数对照测试（issuer 差异化，覆盖不同兜底首字母/配色；含位数、算法、周期对照） ----
    {
        "label": "test-01",
        "group": "test",
        "issuer": "Acme",
        "account": "test-01@example.com",
        "secret": "I5RWMGGOWVXQAQVH",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-02",
        "group": "test",
        "issuer": "Northwind",
        "account": "test-02@example.com",
        "secret": "OHAQUO2227OLZEKW",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-03",
        "group": "test",
        "issuer": "Contoso",
        "account": "test-03@example.com",
        "secret": "OSREIVW2IUT67MAJ",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-04",
        "group": "test",
        "issuer": "Globex",
        "account": "test-04@example.com",
        "secret": "ZAS27ZEYCKLAC7S6",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-05",
        "group": "test",
        "issuer": "Initech",
        "account": "test-05@example.com",
        "secret": "CHNTLJOOQX3RIBKA",
        "algorithm": "SHA1",
        "digits": 8,
        "period": 30,
    },
    {
        "label": "test-06",
        "group": "test",
        "issuer": "Tyrell",
        "account": "test-06@example.com",
        "secret": "2N3PFJLCE46ZYHQ5",
        "algorithm": "SHA256",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-07",
        "group": "test",
        "issuer": "Veridian",
        "account": "test-07@example.com",
        "secret": "SISSD5UJSAWDGLBP",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 60,
    },
    {
        "label": "test-08",
        "group": "test",
        "issuer": "Hooli",
        "account": "test-08@example.com",
        "secret": "TH7T65JI7UJK6RZO",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-09",
        "group": "test",
        "issuer": "Aperture",
        "account": "test-09@example.com",
        "secret": "7PLLF6NMOAV4ZSHI",
        "algorithm": "SHA512",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-10",
        "group": "test",
        "issuer": "Wonka",
        "account": "test-10@example.com",
        "secret": "CLXOJ6CY2645AHHZ",
        "algorithm": "SHA256",
        "digits": 8,
        "period": 30,
    },
    {
        "label": "test-11",
        "group": "test",
        "issuer": "Anvil",
        "account": "test-11@example.com",
        "secret": "N5KYVNEKSAQOHXQ7",
        "algorithm": "SHA1",
        "digits": 8,
        "period": 60,
    },
    {
        "label": "test-12",
        "group": "test",
        "issuer": "Acme",
        "account": "ops-02@example.com",
        "secret": "XTZ3CEOO6B4ZIFK6",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-13",
        "group": "test",
        "issuer": "Valkyrie",
        "account": "operator",
        "secret": "2EEZWHUISNMNREGR",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "test-14",
        "group": "test",
        "issuer": "Bifrost",
        "account": "test-14@example.com",
        "secret": "II5DMOITVSI4QEFGTJDSHKJONHEJS6KA",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },

    # ---- 品牌头像测试：issuer 命中品牌表；末条未命中走兜底色块 ----
    {
        "label": "brand-google",
        "group": "brand",
        "issuer": "Google",
        "account": "google@example.com",
        "secret": "ZZ3QMZ7F7GYNR5KT",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-github",
        "group": "brand",
        "issuer": "GitHub",
        "account": "github@example.com",
        "secret": "7EI6IFGPNPP4LFKT",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-microsoft",
        "group": "brand",
        "issuer": "Microsoft",
        "account": "microsoft@example.com",
        "secret": "Y65MI2IEXZ4FZUGJ",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-apple",
        "group": "brand",
        "issuer": "Apple",
        "account": "apple@example.com",
        "secret": "6IR7VKLPEKIWFFES",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-telegram",
        "group": "brand",
        "issuer": "Telegram",
        "account": "telegram@example.com",
        "secret": "VTOR442BEXZUCYCM",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-docker",
        "group": "brand",
        "issuer": "Docker",
        "account": "docker@example.com",
        "secret": "4YLJ5FMLG7HIMYUB",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-openai",
        "group": "brand",
        "issuer": "OpenAI",
        "account": "openai@example.com",
        "secret": "RN6RUMMHVM2V3QY3",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-deepseek",
        "group": "brand",
        "issuer": "DeepSeek",
        "account": "deepseek@example.com",
        "secret": "AZENEEI6YDFD2N6W",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-aliyun",
        "group": "brand",
        "issuer": "阿里云",
        "account": "aliyun@example.com",
        "secret": "4FX4QIPTIIUNCHLM",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-paypal",
        "group": "brand",
        "issuer": "PayPal",
        "account": "paypal@example.com",
        "secret": "VOFE625YJULBWNRC",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-playstation",
        "group": "brand",
        "issuer": "PlayStation",
        "account": "playstation@example.com",
        "secret": "KUBQ73I2HPOFOEC4",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-fallback",
        "group": "brand",
        "issuer": "Acme Corp",
        "account": "acme@example.com",
        "secret": "U46LIVR64LTSZYGO",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-firefox",
        "group": "brand",
        "issuer": "Firefox",
        "account": "firefox@example.com",
        "secret": "LGXMJZH4X4KBQOVJ",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-wechat",
        "group": "brand",
        "issuer": "WeChat",
        "account": "wechat@example.com",
        "secret": "UDJEAPCO7KAKP7XH",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-bilibili",
        "group": "brand",
        "issuer": "bilibili",
        "account": "bilibili@example.com",
        "secret": "GN2TQTYNVZRWNLH4",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-alipay",
        "group": "brand",
        "issuer": "Alipay",
        "account": "alipay@example.com",
        "secret": "VKWWGOWSPWDJ2L4K",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-redis",
        "group": "brand",
        "issuer": "Redis",
        "account": "redis@example.com",
        "secret": "C6K7SYV6JYNNAE6F",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-npm",
        "group": "brand",
        "issuer": "npm",
        "account": "npm@example.com",
        "secret": "OWV4WHBY6CZUFZNJ",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-claude",
        "group": "brand",
        "issuer": "Claude",
        "account": "claude@example.com",
        "secret": "NI2IWMVWUGZGSV2V",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-kimi",
        "group": "brand",
        "issuer": "Kimi",
        "account": "kimi@example.com",
        "secret": "ZSNATRL7T3BHG2DV",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-doubao",
        "group": "brand",
        "issuer": "Doubao",
        "account": "doubao@example.com",
        "secret": "E6PTMKYTX3BRARL4",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-gitee",
        "group": "brand",
        "issuer": "Gitee",
        "account": "gitee@example.com",
        "secret": "7MQV5AQWJTFBRUL3",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
    {
        "label": "brand-weibo",
        "group": "brand",
        "issuer": "Weibo",
        "account": "weibo@example.com",
        "secret": "PDOSBUT2ZW4VSPEG",
        "algorithm": "SHA1",
        "digits": 6,
        "period": 30,
    },
]

ALGORITHM_HASH = {
    "SHA1": hashlib.sha1,
    "SHA256": hashlib.sha256,
    "SHA512": hashlib.sha512,
}


def totp(secret: str, digits: int, period: int, algorithm: str, epoch: float | None = None) -> str:
    """用标准库算当前 TOTP，用来在终端对照 App 出的码是否一致（不依赖 pyotp）。"""
    key = base64.b32decode(secret.upper().replace(" ", "") + "=" * (-len(secret) % 8))
    counter = int((epoch if epoch is not None else time.time()) // period)
    msg = struct.pack(">Q", counter)
    digest = hmac.new(key, msg, ALGORITHM_HASH[algorithm]).digest()
    offset = digest[-1] & 0x0F
    binary = ((digest[offset] & 0x7F) << 24
              | digest[offset + 1] << 16
              | digest[offset + 2] << 8
              | digest[offset + 3])
    return str(binary % (10 ** digits)).zfill(digits)


def build_otpauth_url(acc: dict) -> str:
    """按 otpauth:// 规范拼 URL，和 App 端 ProcessSecret 解析的字段对应。"""
    label = urllib.parse.quote(f"{acc['issuer']}:{acc['account']}")
    query = urllib.parse.urlencode({
        "secret": acc["secret"],
        "issuer": acc["issuer"],
        "algorithm": acc["algorithm"],
        "digits": acc["digits"],
        "period": acc["period"],
    })
    return f"otpauth://totp/{label}?{query}"


def make_qr(url: str, out_path: str):
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_M,
        box_size=10,
        border=4,
    )
    qr.add_data(url)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    img.save(out_path)
    return qr


def print_terminal_qr(qr) -> None:
    """用 Unicode 半块字符在终端打印白底黑块二维码，可直接用手机扫码。"""
    matrix = qr.get_matrix()
    if len(matrix) % 2:
        matrix.append([False] * len(matrix[0]))
    # 每行单独重置为 256 色纯白底 + 黑字：避免终端主题把 ANSI 47 映射成灰底，
    # 也避免背景色在换行后失效。
    bg = "\033[48;5;255;30m"
    reset = "\033[0m"
    for top, bottom in zip(matrix[0::2], matrix[1::2]):
        line = "".join(
            "█" if t and b else "▀" if t else "▄" if b else " "
            for t, b in zip(top, bottom)
        )
        print(f"{bg}{line}{reset}")


def generate(acc: dict, args: argparse.Namespace) -> dict:
    # 命令行参数覆盖配置项
    if args.secret:
        acc["secret"] = args.secret
    if args.issuer:
        acc["issuer"] = args.issuer
    if args.account:
        acc["account"] = args.account
    if args.algorithm:
        acc["algorithm"] = args.algorithm
    if args.digits:
        acc["digits"] = args.digits
    if args.period:
        acc["period"] = args.period

    url = build_otpauth_url(acc)
    os.makedirs(OUT_DIR, exist_ok=True)
    safe_label = acc["label"].replace("/", "_")
    out_path = os.path.join(OUT_DIR, f"{safe_label}.png")
    qr = make_qr(url, out_path)

    code = totp(acc["secret"], acc["digits"], acc["period"], acc["algorithm"])
    remaining = acc["period"] - int(time.time()) % acc["period"]
    print(f"[{acc['label']}]")
    print(f"  账号  : {acc['issuer']}:{acc['account']}")
    print(f"  参数  : {acc['algorithm']} / {acc['digits']} 位 / {acc['period']} 秒")
    print(f"  二维码: {out_path}")
    print(f"  当前码: {code}（{remaining}s 后刷新，App 应对照一致）")
    if args.terminal:
        print_terminal_qr(qr)
    print()

    return {
        "label": acc["label"],
        "group": acc.get("group", ""),
        "issuer": acc["issuer"],
        "account": acc["account"],
        "algorithm": acc["algorithm"],
        "digits": acc["digits"],
        "period": acc["period"],
        "secret": acc["secret"],
        "file": os.path.basename(out_path),
        "url": url,
    }


def write_csv(records: list) -> str:
    """把生成的用例写成 accounts.csv 清单，方便真机逐条对照。"""
    import csv
    csv_path = os.path.join(OUT_DIR, "accounts.csv")
    fields = ["label", "group", "issuer", "account", "algorithm", "digits", "period", "secret", "file", "url"]
    with open(csv_path, "w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(records)
    return csv_path


def main() -> None:
    parser = argparse.ArgumentParser(description="生成真机扫码测试用的 otpauth 二维码（默认批量输出全部 PNG + CSV 清单）")
    parser.add_argument("--brand", action="store_true", help="只生成品牌头像测试账号（group=brand）")
    parser.add_argument("--index", type=int, help="只生成指定序号的单条账号（1 起），默认生成全部")
    parser.add_argument("--secret", help="Base32 密钥，覆盖默认")
    parser.add_argument("--issuer", help="发行方/账号名，覆盖默认")
    parser.add_argument("--account", help="账号标识，覆盖默认")
    parser.add_argument("--algorithm", choices=["SHA1", "SHA256", "SHA512"], help="哈希算法")
    parser.add_argument("--digits", type=int, help="验证码位数（6 或 8）")
    parser.add_argument("--period", type=int, help="刷新周期（秒）")
    parser.add_argument("--terminal", action="store_true", help="同时在终端打印字符二维码（默认只保存 PNG）")
    args = parser.parse_args()

    pool = [acc for acc in ACCOUNTS if not args.brand or acc.get("group") == "brand"]
    if args.index is not None:
        if not (1 <= args.index <= len(pool)):
            parser.error(f"--index 须在 1-{len(pool)} 之间")
        targets = [pool[args.index - 1]]
    else:
        targets = pool

    records = [generate(acc, args) for acc in targets]
    csv_path = write_csv(records)

    print(f"共生成 {len(records)} 条，二维码 PNG 与清单已输出到：{OUT_DIR}")
    print(f"清单文件：{csv_path}")
    print("提示：把 PNG 显示在电脑屏幕上，用真机「扫描添加」扫码即可。")


if __name__ == "__main__":
    main()
