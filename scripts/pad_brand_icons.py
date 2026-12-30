#!/usr/bin/env python3
"""
统一规整品牌图标 PNG 的四周留白。

现有素材为 192x192 透明底，按 fetch_brands 的 10px 安全边距出图；在小头像圆角
裁切下外角容易被蹭到。本脚本裁出图形内容，等比缩放到四周保留统一安全边距，
再居中贴回 192x192 透明画布，使圆角只切在透明留白区。

仅处理 features/accounts 模块 media 下的 brand_*.png，不改动 SVG 源。
"""

import glob
import os
from PIL import Image

CANVAS = 192
PADDING = 22  # 目标四周安全边距（px），圆角裁切落在透明区内

MEDIA_DIR = os.path.join(
    os.path.dirname(__file__),
    "..",
    "features", "accounts", "src", "main", "resources", "base", "media",
)


def pad_icon(path: str) -> None:
    im = Image.open(path).convert("RGBA")
    bbox = im.getbbox()
    if bbox is None:
        return
    content = im.crop(bbox)
    cw, ch = content.size

    inner = CANVAS - 2 * PADDING
    scale = min(inner / cw, inner / ch)
    nw, nh = max(1, round(cw * scale)), max(1, round(ch * scale))
    content = content.resize((nw, nh), Image.LANCZOS)

    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    ox = (CANVAS - nw) // 2
    oy = (CANVAS - nh) // 2
    canvas.paste(content, (ox, oy), content)
    canvas.save(path)

    print(f"{os.path.basename(path):32s} {cw}x{ch} -> {nw}x{nh} 边距 {ox}/{oy}")


def main() -> None:
    for f in sorted(glob.glob(os.path.join(MEDIA_DIR, "brand_*.png"))):
        pad_icon(f)


if __name__ == "__main__":
    main()
