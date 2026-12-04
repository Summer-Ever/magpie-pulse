"""Generate Android launcher icons from generated artwork.

Run from the project root:  python tool/make_icons.py
Sources:  assets/icon/app_icon.png (full art), assets/icon/app_icon_foreground.png (mark)
Outputs:  android/app/src/main/res/mipmap-*/...  + assets/icon/preview-adaptive.png
"""
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
ICON_DIR = os.path.join(ROOT, 'assets', 'icon')

def _first(*names):
    for name in names:
        path = os.path.join(ICON_DIR, name)
        if os.path.exists(path):
            return path
    raise FileNotFoundError(names)


FULL_SRC = _first('app_icon_final.png', 'app_icon_clean.png', 'app_icon.png')
FG_SRC = _first('app_icon_foreground_final.png', 'app_icon_foreground.png')


def luminance(img):
    return img.convert('L')


def remove_watermark(img):
    """Fill the bottom-right watermark area with the row colour just left of it."""
    w, h = img.size
    x0, y0 = int(w * 0.76), int(h * 0.76)
    lum = luminance(img)
    px = lum.load()
    minx, miny, maxx, maxy = w, h, 0, 0
    for y in range(y0, h):
        for x in range(x0, w):
            if px[x, y] > 85:
                minx, maxx = min(minx, x), max(maxx, x)
                miny, maxy = min(miny, y), max(maxy, y)
    if maxx == 0:
        print('watermark: none found')
        return img
    print('watermark bbox', minx, miny, maxx, maxy)
    out = img.copy()
    op = out.load()
    band_lo = max(0, minx - 180)
    band_hi = max(1, minx - 20)
    fill_x0 = max(0, minx - 6)
    for y in range(miny, min(maxy + 12, h)):
        vals = sorted(px[x, y] for x in range(band_lo, band_hi))
        med = vals[len(vals) // 2]
        # sample actual rgb of the band, not just luminance
        r = g = b = 0
        n = 0
        for x in range(band_lo, band_hi, 7):
            rr, gg, bb = img.getpixel((x, y))
            r += rr; g += gg; b += bb; n += 1
        col = (r // n, g // n, b // n)
        for x in range(fill_x0, w):
            op[x, y] = col
    # soften the seam
    strip = out.crop((0, miny, w, min(maxy + 12, h))).filter(ImageFilter.GaussianBlur(2))
    out.paste(strip, (0, miny))
    return out


def build_foreground(src):
    """Key out the dark background, keep the bright bird + pulse line."""
    img = src.convert('RGB')
    w, h = img.size
    lum = luminance(img)
    alpha = lum.point(lambda v: 0 if v <= 40 else (255 if v >= 80 else int(255 * (v - 40) / 40)))
    d = ImageDraw.Draw(alpha)
    d.rectangle([int(w * 0.82), int(h * 0.82), w, h], fill=0)
    alpha = alpha.filter(ImageFilter.GaussianBlur(0.8))
    out = img.copy()
    out.putalpha(alpha)
    return out


def circle_mask(size):
    ss = 4
    mask = Image.new('L', (size * ss, size * ss), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size * ss - 1, size * ss - 1), fill=255)
    return mask.resize((size, size), Image.LANCZOS)


def radial_bg(size):
    """Navy radial glow matching the artwork palette."""
    w = 256
    img = Image.new('RGB', (w, w))
    px = img.load()
    cx, cy, rad = w * 0.5, w * 0.44, w * 0.72
    inner = (28, 36, 54)
    outer = (10, 13, 19)
    for y in range(w):
        for x in range(w):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 / rad
            t = min(1.0, d)
            px[x, y] = tuple(int(inner[i] + (outer[i] - inner[i]) * t) for i in range(3))
    return img.resize((size, size), Image.LANCZOS)


def save(img, rel):
    path = os.path.join(RES, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)
    print('wrote', os.path.relpath(path, ROOT))


def main():
    full = Image.open(FULL_SRC).convert('RGB')
    full = remove_watermark(full)
    full.save(os.path.join(ICON_DIR, 'app_icon_final.png'), optimize=True)

    fg = build_foreground(Image.open(FG_SRC))
    fg.save(os.path.join(ICON_DIR, 'app_icon_foreground_final.png'), optimize=True)

    for density, legacy, layer in [('mdpi', 48, 108), ('hdpi', 72, 162),
                                   ('xhdpi', 96, 216), ('xxhdpi', 144, 324),
                                   ('xxxhdpi', 192, 432)]:
        sq = full.resize((legacy, legacy), Image.LANCZOS)
        save(sq, f'mipmap-{density}/ic_launcher.png')
        round_img = sq.copy()
        round_img.putalpha(circle_mask(legacy))
        save(round_img, f'mipmap-{density}/ic_launcher_round.png')

        save(radial_bg(layer), f'mipmap-{density}/ic_launcher_background.png')
        save(fg.resize((layer, layer), Image.LANCZOS), f'mipmap-{density}/ic_launcher_foreground.png')
        mono = Image.new('RGBA', (layer, layer), (255, 255, 255, 0))
        mono.putalpha(fg.resize((layer, layer), Image.LANCZOS).getchannel('A'))
        save(mono, f'mipmap-{density}/ic_launcher_monochrome.png')

    xml = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
'''
    for name in ('ic_launcher', 'ic_launcher_round'):
        path = os.path.join(RES, 'mipmap-anydpi-v26', name + '.xml')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(xml)
        print('wrote', os.path.relpath(path, ROOT))

    # preview: what the launcher mask will show
    S = 432
    canvas = radial_bg(S)
    canvas.paste(fg.resize((S, S), Image.LANCZOS), (0, 0), fg.resize((S, S), Image.LANCZOS))
    crop = canvas.copy()
    crop.putalpha(circle_mask(S))
    crop = crop.resize((S * 2, S * 2), Image.LANCZOS)
    bg = Image.new('RGBA', (S * 2, S * 2), (240, 242, 246, 255))
    bg.paste(crop, (0, 0), crop)
    bg.save(os.path.join(ICON_DIR, 'preview-adaptive.png'))
    print('preview written')


if __name__ == '__main__':
    main()
