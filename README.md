# Chiisa Texture

Tempel gambar sebagai material tekstur dengan skala nyata: satu gambar = ukuran mm yang kamu isi.

| Item | Isi |
| --- | --- |
| Versi | 0.1.0 |
| SketchUp | 2018, 2020, 2025 |
| Paket | `dist/chiisa_texture_v0.1.0.rbz` |

## Fungsi

- Pilih PNG/JPG/BMP/TGA/TIF, isi lebar nyata satu tile (mis. 600 mm).
- Tinggi ikut rasio gambar; rasio bisa dimatikan.
- Target: bidang terpilih, semua bidang di group terpilih, atau seluruh model.
- Tidak perlu tarik-tarik pin untuk menskala.

## Cara pakai

1. Extensions > Chiisa Texture > Panel Tekstur.
2. Pilih gambar dan isi lebar nyata.
3. Pilih target, lalu Apply.

## Instalasi

1. Tutup SketchUp.
2. Extension Manager > Install Extension -> pilih `dist/chiisa_texture_v0.1.0.rbz`.
3. Atau salin manual: `chiisa_texture.rb` dan folder `chiisa_texture/` ke `%APPDATA%\SketchUp\SketchUp 20XX\SketchUp\Plugins\`.

## Struktur

```text
chiisa_texture.rb           # loader extension
chiisa_texture/          # modul plugin + ikon
_test/                     # uji headless (tanpa SketchUp)
dist/                      # riwayat rbz
```

## Catatan

- Memakai `Texture#size=` (bukan width=/height=) supaya skala tidak direset SketchUp.

## Lisensi

MIT, lihat [LICENSE](LICENSE). Bebas dipakai, diubah, dan dibagikan asal atribusi dipertahankan.

Plugin ini tidak resmi dan tidak berafiliasi dengan Trimble Inc. atau SketchUp. Merek dan data katalog yang disebut adalah milik pemiliknya masing-masing.
