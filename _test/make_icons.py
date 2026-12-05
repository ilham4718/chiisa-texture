"""Ikon toolbar Chiisa Texture (24 & 32 px): keping tekstur dengan serat."""
import math
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "chiisa_texture", "icons")

PINK = (255, 143, 177, 255)
LIGHT = (255, 214, 227, 255)
DARK = (32, 20, 26, 255)


def swatch(size):
    ss = 8
    w = size * ss
    img = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    pad = w * 0.08
    box = [pad, pad, w - pad, w - pad]
    r = w * 0.14
    d.rounded_rectangle(box, radius=r, fill=(37, 39, 46, 255),
                        outline=PINK, width=max(2, int(w * 0.055)))

    # serat kayu: tiga gelombang horizontal di dalam keping
    inner_pad = w * 0.19
    left = inner_pad
    right = w - inner_pad
    top = inner_pad
    bottom = w - inner_pad
    amp = (bottom - top) * 0.16
    lw = max(1, int(w * 0.040))
    for k, frac in enumerate((0.28, 0.5, 0.72)):
        cy = top + (bottom - top) * frac
        pts = []
        n = 40
        for i in range(n + 1):
            t = i / float(n)
            x = left + (right - left) * t
            phase = t * 2 * math.pi * 1.15 + k * 1.1
            y = cy + amp * math.sin(phase)
            pts.append((x, y))
        d.line(pts, fill=LIGHT if k == 1 else PINK, width=lw, joint="curve")

    return img.resize((size, size), Image.LANCZOS)


def main():
    if not os.path.isdir(OUT):
        os.makedirs(OUT)
    for s in (24, 32):
        path = os.path.join(OUT, "texture%d.png" % s)
        swatch(s).save(path)
        print("tulis", path)


if __name__ == "__main__":
    main()
