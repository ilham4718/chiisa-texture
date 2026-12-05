# encoding: UTF-8
# Uji modul material Chiisa Texture (tanpa UI).
# Jalankan: ruby -I _test/stub_lib _test/test_material.rb

$LOAD_PATH.unshift File.expand_path('stub_lib', __dir__)

require 'sketchup.rb'   # -> stub
load File.expand_path(File.join(__dir__, '..', 'chiisa_texture', 'material.rb'))

M = Chiisa::Texture::Mat

$pass = 0
$fail = 0

def cek(name, ok, detail = '')
  if ok
    $pass += 1
    puts format('PASS  %-46s %s', name, detail)
  else
    $fail += 1
    puts format('GAGAL %-46s %s', name, detail)
  end
  ok
end

def mm(inch)
  inch * 25.4
end

FIX = File.join(__dir__, 'fixtures')
PNG = File.join(FIX, 'tex_8x4.png')
JPG = File.join(FIX, 'tex_4x2.jpg')
BMP = File.join(FIX, 'tex_6x3.bmp')

puts '--- format & dimensi ---'
cek('png diterima', M.supported?('a.png'), '')
cek('PNG huruf besar diterima', M.supported?('a.PNG'), '')
cek('webp ditolak', !M.supported?('a.webp'), '')
cek('tga diterima', M.supported?('a.tga'), '')

cek('dimensi PNG 8x4', M.image_size(PNG) == [8, 4], M.image_size(PNG).inspect)
cek('dimensi JPG 4x2', M.image_size(JPG) == [4, 2], M.image_size(JPG).inspect)
cek('dimensi BMP 6x3', M.image_size(BMP) == [6, 3], M.image_size(BMP).inspect)
cek('berkas hilang -> nil', M.image_size(File.join(FIX, 'tidak_ada.png')).nil?, '')

model = Sketchup::Model.new

puts ''
puts '--- material & skala ---'
info = M.build(model, PNG, 600.0)
w = mm(info[:texture].width)
h = mm(info[:texture].height)
cek('lebar 600 mm', (w - 600.0).abs < 1.0e-6, format('%.4f mm', w))
cek('tinggi otomatis 300 mm (8:4)', (h - 300.0).abs < 1.0e-6, format('%.4f mm', h))
cek('nama dari berkas', info[:name] == 'tex_8x4', info[:name])

info2 = M.build(model, PNG, 300.0, 450.0, 'kayu_jati')
cek('lebar & tinggi manual', (mm(info2[:texture].width) - 300.0).abs < 1.0e-6 &&
    (mm(info2[:texture].height) - 450.0).abs < 1.0e-6, '')
cek('nama manual dipakai', info2[:name] == 'kayu_jati', info2[:name])

info3 = M.build(model, PNG, 100.0, nil, 'kayu_jati')
cek('nama bentrok dapat akhiran', info3[:name] == 'kayu_jati 2', info3[:name])
cek('material masuk ke model', model.materials.size == 3, model.materials.size.to_s)

bad = File.join(FIX, 'coba.webp')
File.binwrite(bad, 'bukan gambar')
begin
  M.build(model, bad, 100.0)
  cek('webp ditolak saat build', false, 'tidak melempar error')
rescue ArgumentError => e
  cek('webp ditolak saat build', e.message.include?('tidak didukung'), e.message)
end
cek('material gagal tidak tertinggal', model.materials.size == 3, model.materials.size.to_s)

puts ''
puts '--- penelusuran seleksi ---'
g = Sketchup::Entities.new.add_group
g.entities.add_face(Geom::Point3d.new(0, 0, 0))
g.entities.add_face(Geom::Point3d.new(1, 0, 0))

defn = Sketchup::ComponentDefinition.new('Ubin')
defn.entities.add_face(Geom::Point3d.new(0, 0, 0))
i1 = Sketchup::ComponentInstance.new(defn)
i2 = Sketchup::ComponentInstance.new(defn)

faces = M.collect_faces([g, i1, i2])
cek('bidang di group + component', faces.length == 3, faces.length.to_s + ' bidang')
cek('definisi dipakai 2 instance dihitung sekali', faces.length == 3, '')

cek('component bersama terdeteksi',
    M.shared_definitions([i1, i2]) == ['Ubin'],
    M.shared_definitions([i1, i2]).inspect)
cek('component tunggal tidak diperingatkan',
    M.shared_definitions([g]).empty?, '')

puts ''
puts '--- tempel bidang ---'
mat = info[:material]
grp = Sketchup::Entities.new.add_group
f1 = grp.entities.add_face(Geom::Point3d.new(0, 0, 0))
f2 = grp.entities.add_face(Geom::Point3d.new(1, 0, 0))
n = M.apply([f1, f2], mat, true)
cek('dua bidang kena', n == 2, n.to_s)
cek('material depan', f1.material == mat, '')
cek('material belakang ikut', f1.back_material == mat, '')

f3 = grp.entities.add_face(Geom::Point3d.new(2, 0, 0))
n = M.apply([f3], mat, false)
cek('dua sisi bisa dimatikan', n == 1 && f3.back_material.nil?, '')

f2.invalidate
n = M.apply([f2, f1], mat, true)
cek('bidang tidak valid dilewati', n == 1, n.to_s)

puts ''
puts format('TOTAL %d PASS, %d GAGAL', $pass, $fail)
exit($fail.zero? ? 0 : 1)
