"""Paket chiisa_texture_src -> chiisa_texture_v0.1.0.rbz"""
import os
import sys
import zipfile

SRC = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(SRC)
VER = "0.1.0"
OUT = os.path.join(ROOT, "chiisa_texture_v%s.rbz" % VER)

SKIP_DIRS = {"_test", "__MACOSX", "_backup"}


def main():
    n = 0
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        for base, dirs, files in os.walk(SRC):
            dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
            for f in files:
                if f.lower().endswith((".rbz", ".pyc")):
                    continue
                full = os.path.join(base, f)
                rel = os.path.relpath(full, SRC).replace("\\", "/")
                z.write(full, rel)
                n += 1
    print("tulis %s (%d berkas, %.1f KB)" %
          (OUT, n, os.path.getsize(OUT) / 1024.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
