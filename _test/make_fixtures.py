"""Buat gambar uji kecil untuk tes headless Chiisa Texture.

Juga mencetak PNG 8x4 dalam base64 supaya bisa ditanam di self test
plugin (self test harus jalan tanpa folder _test).
"""
import base64
import io
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures")


def make(w, h, mode):
    img = Image.new("RGB", (w, h), (40, 40, 48))
    d = ImageDraw.Draw(img)
    for y in range(h):
        for x in range(w):
            if (x // 2 + y // 2) % 2 == 0:
                d.point((x, y), fill=(255, 143, 177))
    return img.convert(mode)


def main():
    if not os.path.isdir(OUT):
        os.makedirs(OUT)
    png = make(8, 4, "RGBA")
    png.save(os.path.join(OUT, "tex_8x4.png"))
    png.convert("RGB").resize((4, 2)).save(os.path.join(OUT, "tex_4x2.jpg"), quality=90)
    # BMP 6x3
    make(6, 3, "RGB").save(os.path.join(OUT, "tex_6x3.bmp"))
    print("tulis fixture di", OUT)

    buf = io.BytesIO()
    png.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    print("PNG 8x4 base64 length:", len(b64))
    print("B64=" + b64)


if __name__ == "__main__":
    main()
