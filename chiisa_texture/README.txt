CHIISA TEXTURE v0.1.0
=====================

Tempel gambar sebagai material tekstur di SketchUp 2020 (juga jalan di
2018/2025), dengan skala nyata: satu gambar = ukuran mm yang kamu isi.
Jadi tekstur ubin 600x600 mm tidak perlu ditarik-tarik pakai pin.

PASANG
------
1. Salin chiisa_texture.rb dan folder chiisa_texture ke folder Plugins:
   %APPDATA%\SketchUp\SketchUp 2020\SketchUp\Plugins
   (atau pakai Extensions Manager dengan chiisa_texture_v0.1.0.rbz)
2. Buka SketchUp. Menu Extensions > Chiisa Texture.

PAKAI
-----
1. Extensions > Chiisa Texture > Panel Tekstur.
2. Pilih Gambar (PNG/JPG/BMP/TGA/TIF).
3. Isi LEBAR nyata satu tile, misal 600 mm untuk ubin 60 cm.
   Tinggi ikut rasio gambar. Matikan RASIO kalau mau tinggi sendiri.
4. Pilih target:
   - Bidang terpilih  : hanya bidang yang sedang diseleksi.
   - Objek terpilih   : semua bidang di group/component terpilih.
   - Material saja    : material dibuat, belum ditempel.
5. Tempel.

SATUAN
------
Skala dihitung dari ukuran tile, bukan dari ukuran objek:
- gambar 1024 px, lebar 600 mm  -> 1.71 px/mm
- gambar 1024 px, lebar 200 mm  -> 5.12 px/mm

SketchUp 2020 memotong tekstur di 1024 px kecuali
Preferences > OpenGL > Use maximum texture size dicentang.

BATAS
-----
- Rotasi/geser tekstur belum bisa dari plugin (API SketchUp tidak
  mengekspos pin tekstur). Pakai klik kanan > Texture > Position.
- Material hanya hidup di dalam model. Simpan permanen lewat panel
  Colors/Materials: klik kanan material > Save as.
- Komponen yang dipakai beberapa instance: menempel ke definisinya
  berarti semua instance ikut berubah. Plugin memberi peringatan.
- WEBP belum didukung. Konversi dulu ke PNG/JPG.
- Sisi belakang ikut ditempel kalau "DUA SISI" ON (default).

UJI
---
Menu Extensions > Chiisa Texture > Self Test.
Log error: %TEMP%\chiisa_texture.log (menu Lihat Log).

Tes headless (butuh Ruby):
  ruby -I _test/stub_lib _test/test_material.rb
  ruby -I _test/stub_lib _test/test_main.rb
