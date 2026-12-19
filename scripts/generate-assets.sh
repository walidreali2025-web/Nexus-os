#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
ASSETS_DIR="${ROOT_DIR}/common/includes.chroot/usr/share/nexus"
PLYMOUTH_DIR="${ROOT_DIR}/common/includes.chroot/usr/share/plymouth/themes/nexus"
mkdir -p "${ASSETS_DIR}" "${PLYMOUTH_DIR}"

python3 - "${ASSETS_DIR}/wallpaper.png" "${PLYMOUTH_DIR}/splash-logo.png" "${ASSETS_DIR}/nexus-user.png" <<'PY'
import math
import sys
from PIL import Image, ImageDraw

wallpaper_path, splash_path, user_path = sys.argv[1:]

# 1920x1080 dark gradient with a subtle violet/cyan horizon grid.
w, h = 1920, 1080
img = Image.new("RGB", (w, h), (10, 10, 15))
draw = ImageDraw.Draw(img)
for y in range(h):
    t = y / (h - 1)
    rgb = (int(10 + 12*t), int(10 + 2*t), int(15 + 26*t))
    draw.line((0, y, w, y), fill=rgb)

horizon = int(h * 0.58)
for x in range(0, w + 1, 80):
    draw.line((x, horizon, x, h), fill=(58, 22, 110), width=1)
for y in range(horizon, h + 1, 40):
    draw.line((0, y, w, y), fill=(0, 100, 130), width=1)
draw.line((0, horizon, w, horizon), fill=(0, 210, 230), width=2)

cx, cy, r = w // 2, int(h * 0.42), 110
hexagon = [
    (int(cx + r*math.cos(math.radians(60*i - 90))),
     int(cy + r*math.sin(math.radians(60*i - 90))))
    for i in range(6)
]
draw.polygon(hexagon, fill=(20, 14, 36), outline=(122, 40, 255), width=4)
draw.line((cx-42, cy+52, cx-42, cy-52), fill=(0, 240, 255), width=12)
draw.line((cx-42, cy-52, cx+42, cy+52), fill=(0, 240, 255), width=12)
draw.line((cx+42, cy+52, cx+42, cy-52), fill=(0, 240, 255), width=12)
img.save(wallpaper_path, optimize=True)

# Transparent 512px Plymouth logo.
s = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
sd = ImageDraw.Draw(s)
scx = scy = 256
sr = 190
poly = [
    (int(scx + sr*math.cos(math.radians(60*i - 90))),
     int(scy + sr*math.sin(math.radians(60*i - 90))))
    for i in range(6)
]
sd.polygon(poly, fill=(20, 14, 36, 235), outline=(122, 40, 255, 255), width=8)
sd.line((186, 341, 186, 171), fill=(0, 240, 255, 255), width=20)
sd.line((186, 171, 326, 341), fill=(0, 240, 255, 255), width=20)
sd.line((326, 341, 326, 171), fill=(0, 240, 255, 255), width=20)
s.save(splash_path, optimize=True)
s.save(user_path, optimize=True)
PY

echo "Generated wallpaper.png, splash-logo.png and nexus-user.png"
