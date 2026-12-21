#!/usr/bin/env python3
"""生成 iOS 26 Liquid Glass 风格应用图标（1024x1024，无透明通道）。

深蓝到紫的渐变底 + 彩色光晕，中央一块半透明玻璃圆角方块，
带顶部镜面高光和明亮描边，里面是白色 WiFi/路由器图形。
用法: python3 tool/generate_ios_icon.py
输出: assets/icon/app_icon_1024.png
"""
import pathlib

from PIL import Image, ImageDraw, ImageFilter

S = 2048  # 超采样绘制，最后缩到 1024 抗锯齿


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def diagonal_gradient(size, stops):
    """stops: [(位置0..1, (r,g,b)), ...] 沿对角线渐变。"""
    small = 256
    img = Image.new("RGB", (small, small))
    px = img.load()
    for y in range(small):
        for x in range(small):
            t = (x + y) / (2 * (small - 1))
            for i in range(len(stops) - 1):
                p0, c0 = stops[i]
                p1, c1 = stops[i + 1]
                if p0 <= t <= p1:
                    px[x, y] = lerp(c0, c1, (t - p0) / max(p1 - p0, 1e-6))
                    break
    return img.resize((size, size), Image.BICUBIC)


def blob(base, center, radius, color, alpha):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy = center
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
              fill=color + (alpha,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.55))
    base.alpha_composite(layer)


def main():
    img = diagonal_gradient(S, [
        (0.0, (10, 60, 180)),     # 深蓝
        (0.45, (40, 70, 220)),    # 蓝紫
        (0.75, (94, 60, 210)),    # 紫
        (1.0, (150, 60, 200)),    # 品紫
    ]).convert("RGBA")

    # 彩色光晕，让玻璃有东西可“折射”。
    blob(img, (int(S * 0.85), int(S * 0.12)), int(S * 0.34), (64, 210, 255), 150)
    blob(img, (int(S * 0.08), int(S * 0.55)), int(S * 0.30), (48, 209, 160), 110)
    blob(img, (int(S * 0.9), int(S * 0.92)), int(S * 0.32), (255, 90, 200), 100)

    # 中央玻璃块。
    inset = int(S * 0.185)
    box = [inset, inset, S - inset, S - inset]
    radius = int(S * 0.175)

    # 玻璃投影。
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ds = ImageDraw.Draw(shadow)
    ds.rounded_rectangle([box[0], box[1] + int(S * 0.03), box[2],
                          box[3] + int(S * 0.03)], radius, fill=(0, 0, 40, 130))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(int(S * 0.035))))

    # 玻璃填充：上亮下透的白色渐变，只保留在圆角内。
    glass = Image.new("RGBA", img.size, (0, 0, 0, 0))
    grad = Image.new("L", (1, S))
    for y in range(S):
        t = (y - box[1]) / max(box[3] - box[1], 1)
        grad.putpixel((0, y), int(105 - 55 * min(max(t, 0), 1)))
    alpha = grad.resize((S, S))
    white = Image.new("RGBA", img.size, (255, 255, 255, 255))
    white.putalpha(alpha)
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, radius, fill=255)
    glass.paste(white, (0, 0), Image.composite(alpha, Image.new("L", img.size, 0), mask))
    img.alpha_composite(glass)

    d = ImageDraw.Draw(img)
    # 玻璃描边（明亮，模拟边缘折射高光）。
    d.rounded_rectangle(box, radius, outline=(255, 255, 255, 200),
                        width=int(S * 0.008))
    # 顶部镜面高光带。
    hi = Image.new("RGBA", img.size, (0, 0, 0, 0))
    dh = ImageDraw.Draw(hi)
    dh.rounded_rectangle([box[0] + int(S * 0.05), box[1] + int(S * 0.018),
                          box[2] - int(S * 0.05), box[1] + int(S * 0.13)],
                         int(S * 0.07), fill=(255, 255, 255, 62))
    hi = hi.filter(ImageFilter.GaussianBlur(int(S * 0.02)))
    img.alpha_composite(hi)
    d = ImageDraw.Draw(img)

    # WiFi 弧线 + 路由器底座。
    cx = S // 2
    cy = int(S * 0.565)
    glyph = (255, 255, 255, 255)
    for r_frac, w_frac in [(0.205, 0.045), (0.145, 0.045), (0.088, 0.045)]:
        r = int(S * r_frac)
        d.arc([cx - r, cy - r, cx + r, cy + r], start=215, end=325,
              fill=glyph, width=int(S * w_frac))
    dot_r = int(S * 0.034)
    d.ellipse([cx - dot_r, cy - dot_r, cx + dot_r, cy + dot_r], fill=glyph)

    base_w, base_h = int(S * 0.34), int(S * 0.085)
    base_y = int(S * 0.665)
    d.rounded_rectangle([cx - base_w // 2, base_y, cx + base_w // 2,
                         base_y + base_h], int(S * 0.04), fill=glyph)
    # 底座上的指示灯（挖出玻璃色小点）。
    for dx in (-0.105, -0.035, 0.035):
        lx = cx + int(S * dx)
        ly = base_y + base_h // 2
        lr = int(S * 0.013)
        d.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=(70, 90, 220, 255))
    # 电源灯绿色。
    lx = cx + int(S * 0.105)
    ly = base_y + base_h // 2
    lr = int(S * 0.013)
    d.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=(48, 209, 88, 255))

    out = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    out_path = pathlib.Path("assets/icon/app_icon_1024.png")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out.save(out_path)
    print("written assets/icon/app_icon_1024.png", out.size, out.mode)


if __name__ == "__main__":
    main()
