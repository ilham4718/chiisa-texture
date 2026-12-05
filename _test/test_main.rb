# encoding: UTF-8
# Uji jalur main.rb + dialog.rb memakai stub API SketchUp.
# Jalankan: ruby -I _test/stub_lib _test/test_main.rb

require 'json'

$LOAD_PATH.unshift File.expand_path('stub_lib', __dir__)

require 'sketchup.rb'   # -> stub
load File.expand_path(File.join(__dir__, '..', 'chiisa_texture', 'main.rb'))

C = Chiisa::Texture
FIX = File.join(__dir__, 'fixtures')
PNG = File.join(FIX, 'tex_8x4.png')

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

def face_group(ents, n)
  g = ents.add_group
  n.times { |i| g.entities.add_face(Geom::Point3d.new(i, 0, 0)) }
  g
end

puts '--- pemuatan ---'
cek('versi', C::VERSION == '0.1.0', C::VERSION)
subs = UI.menu.items.select { |i| i.is_a?(Array) && i[0] == 'Chiisa Texture' }
cek('submenu Extensions terdaftar sekali', subs.length == 1, subs.length.to_s)
sub = subs.first
cek('submenu berisi 5 item', sub && sub[1].items.length == 5,
    sub ? sub[1].items.length.to_s : '-')
cek('show_dialog ada di modul', C.respond_to?(:show_dialog), '')
cek('self_test ada di modul', C.respond_to?(:self_test), '')
cek('show_help ada di modul', C.respond_to?(:show_help), '')
cek('show_log ada di modul', C.respond_to?(:show_log), '')

puts ''
puts '--- dialog ---'
d = C::Dialog.new({})
html = d.html
cek('placeholder terganti', !html.include?('__'), '')
cek('html panggil pick_image', html.include?('sketchup.pick_image'), '')
cek('html panggil apply', html.include?('sketchup.apply'), '')
cek('ada tiga target', %w[data-target="face" data-target="object"
                          data-target="material"].all? { |s| html.include?(s) }, '')
cek('ada pill rasio & dua sisi', html.include?('id="lock"') && html.include?('id="both"'), '')
cek('default lebar 600', html.include?('value="600.00"'), '')
cek('tidak ada checkbox mentah', !html.include?('type="checkbox"'), '')

shown = d.show
cek('show mengembalikan dialog', shown.is_a?(UI::HtmlDialog), shown.class.to_s)
cek('callback pick_image terdaftar', shown.callbacks.key?('pick_image'), '')
cek('callback apply terdaftar', shown.callbacks.key?('apply'), '')
cek('callback close_panel terdaftar', shown.callbacks.key?('close_panel'), '')
cek('dialog dipakai ulang', d.show.equal?(shown), '')

UI.openpanel_result = PNG
d.instance_variable_get(:@dialog).scripts.clear
d.handle_pick
script = d.instance_variable_get(:@dialog).scripts.last.to_s
cek('pick_image mengirim onImage', script.start_with?('window.onImage('), script[0, 30])
cek('pratinjau base64 png', script.include?('data:image/png;base64,'), '')
cek('dimensi ikut terkirim', script.include?('"width_px":8'), '')
cek('path tersimpan di dialog', d.instance_variable_get(:@values)['path'] == PNG, '')

puts ''
puts '--- tempel ke bidang ---'
Sketchup.model = Sketchup::Model.new
model = Sketchup.active_model
g = face_group(model.active_entities, 1)
model.selection.add(g.entities.grep(Sketchup::Face).first)

payload = JSON.generate('path' => PNG, 'width_mm' => 600, 'height_mm' => 0,
                        'target' => 'face', 'both_sides' => true)
res = C.apply_request(JSON.parse(payload))
cek('apply_request sukses', res[:ok] == true, res[:message].to_s)
cek('material dibuat', model.materials.size == 1, model.materials.size.to_s)
mat = model.materials['tex_8x4']
cek('nama material dari berkas', !mat.nil?, '')
cek('skala 600 x 300 mm', mat && (mm(mat.texture.width) - 600.0).abs < 1.0e-6 &&
    (mm(mat.texture.height) - 300.0).abs < 1.0e-6, '')
cek('bidang kena material',
    g.entities.grep(Sketchup::Face).first.material == mat, '')
cek('sisi belakang ikut',
    g.entities.grep(Sketchup::Face).first.back_material == mat, '')
cek('pesan menyebut 1 bidang', res[:message].include?('1 bidang'), res[:message])
cek('setelan tersimpan', C.last_settings['width_mm'].to_f == 600.0 &&
    C.last_settings['target'] == 'face', '')
cek('status bar diisi', Sketchup.status_text.include?('Chiisa Texture'), '')

d.instance_variable_get(:@dialog).scripts.clear
d.handle_apply(JSON.generate('path' => PNG, 'width_mm' => 200,
                             'height_mm' => 200, 'target' => 'material',
                             'both_sides' => false))
txt = d.instance_variable_get(:@dialog).scripts.last.to_s
cek('mode material saja jalan', txt.include?('dibuat'), txt[0, 70])
cek('mode material tidak menempel', !model.materials['tex_8x4 2'].nil? &&
    model.materials.size == 2, model.materials.size.to_s)

puts ''
puts '--- seleksi objek & peringatan ---'
Sketchup.model = Sketchup::Model.new
model = Sketchup.active_model
outer = model.active_entities.add_group
inner = outer.entities.add_group
inner.entities.add_face(Geom::Point3d.new(0, 0, 0))
outer.entities.add_face(Geom::Point3d.new(1, 0, 0))
model.selection.add(outer)

res = C.apply_request('path' => PNG, 'width_mm' => 300, 'target' => 'object',
                      'both_sides' => false)
cek('mode objek menembus group', res[:ok] && res[:faces] == 2,
    res[:faces].to_s + ' bidang')

Sketchup.model = Sketchup::Model.new
model = Sketchup.active_model
defn = Sketchup::ComponentDefinition.new('Ubin Lantai')
defn.entities.add_face(Geom::Point3d.new(0, 0, 0))
i1 = Sketchup::ComponentInstance.new(defn)
i2 = Sketchup::ComponentInstance.new(defn)
model.selection.add(i1)
model.selection.add(i2)

res = C.apply_request('path' => PNG, 'width_mm' => 300, 'target' => 'object')
cek('component bersama diperingatkan',
    res[:warnings].to_a.any? { |w| w.include?('dipakai bersama') },
    res[:warnings].inspect[0, 80])

puts ''
puts '--- penolakan ---'
Sketchup.model = Sketchup::Model.new
model = Sketchup.active_model
res = C.apply_request('path' => PNG, 'width_mm' => 300, 'target' => 'face')
cek('tanpa seleksi ditolak', !res[:ok] && res[:message].include?('tidak ada bidang'),
    res[:message])
cek('tidak ada material nyasar', model.materials.size.zero?, model.materials.size.to_s)

res = C.apply_request('path' => File.join(FIX, 'hilang.png'), 'width_mm' => 300)
cek('berkas hilang ditolak', !res[:ok] && res[:message].include?('hilang'), res[:message])

res = C.apply_request('path' => PNG, 'width_mm' => 0)
cek('lebar 0 ditolak', !res[:ok] && res[:message].include?('> 0'), res[:message])

d.handle_apply('bukan json')
txt = d.instance_variable_get(:@dialog).scripts.last.to_s
cek('payload rusak tidak meledak', txt.include?('gagal membaca'), txt[0, 60])

puts ''
puts '--- self test bawaan plugin ---'
idx = UI::MESSAGEBOX.length
ok = C.self_test
report = UI::MESSAGEBOX[idx] || ''
puts report.split("\n").map { |l| '      ' + l }.join("\n")
cek('self test lulus', ok == true, '')
cek('self test melaporkan SEMUA OK', report.include?('SEMUA OK'), '')
cek('self test tanpa ERROR', !report.include?('ERROR'), '')
cek('self test tanpa baris GAGAL',
    report.split("\n").none? { |l| l.include?('GAGAL') }, '')

puts ''
puts '--- loader extension ---'
before = Sketchup.extensions.length
load File.expand_path(File.join(__dir__, '..', 'chiisa_texture.rb'))
cek('loader mendaftar extension', Sketchup.extensions.length == before + 1,
    Sketchup.extensions.length.to_s)
cek('nama extension', Sketchup.extensions.last.name == 'Chiisa Texture',
    Sketchup.extensions.last.name)
cek('menu tidak dobel', UI.menu.items.count { |i| i.is_a?(Array) && i[0] == 'Chiisa Texture' } == 1,
    '')

puts ''
puts format('TOTAL %d PASS, %d GAGAL', $pass, $fail)
exit($fail.zero? ? 0 : 1)
