#!/usr/bin/env python3
"""把液态玻璃图标安装到 iOS / Android 工程。

仓库里不存放二进制 PNG（图标由脚本生成），所以本地克隆后或
CI 编译前先运行一次：
    pip install pillow
    python3 tool/install_icons.py
"""
import json
import pathlib
import subprocess
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent


def ensure_source_icon() -> pathlib.Path:
    icon = ROOT / "assets/icon/app_icon_1024.png"
    if not icon.exists():
        subprocess.run(
            [sys.executable, str(ROOT / "tool/generate_ios_icon.py")],
            cwd=ROOT,
            check=True,
        )
    return icon


def install_ios_icons(src: Image.Image) -> None:
    iconset = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((iconset / "Contents.json").read_text())
    for item in contents["images"]:
        filename = item.get("filename")
        if not filename:
            continue
        size_pt = float(item["size"].split("x")[0])
        scale = int(item["scale"].rstrip("x"))
        px = round(size_pt * scale)
        src.resize((px, px), Image.LANCZOS).save(iconset / filename)
    print("iOS AppIcon installed")


def install_launch_images(src: Image.Image) -> None:
    launch = ROOT / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
    for name, px in [("LaunchImage.png", 168),
                     ("LaunchImage@2x.png", 336),
                     ("LaunchImage@3x.png", 504)]:
        canvas = Image.new("RGB", (px, px), (8, 16, 36))
        icon_px = int(px * 0.72)
        icon = src.resize((icon_px, icon_px), Image.LANCZOS)
        offset = (px - icon_px) // 2
        canvas.paste(icon, (offset, offset))
        canvas.save(launch / name)
    print("iOS LaunchImage installed")


def install_android_icons(src: Image.Image) -> None:
    sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in sizes.items():
        dest = ROOT / "android/app/src/main/res" / folder / "ic_launcher.png"
        dest.parent.mkdir(parents=True, exist_ok=True)
        src.resize((px, px), Image.LANCZOS).save(dest)
    print("Android launcher icons installed")


def main() -> None:
    src = Image.open(ensure_source_icon()).convert("RGB")
    install_ios_icons(src)
    install_launch_images(src)
    install_android_icons(src)


if __name__ == "__main__":
    main()
