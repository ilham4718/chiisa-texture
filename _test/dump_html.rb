# encoding: UTF-8
# Cetak HTML dialog ke stdout (untuk cek sintaks JS di luar SketchUp).
# Jalankan: ruby -I _test/stub_lib _test/dump_html.rb > panel.html

$LOAD_PATH.unshift File.expand_path('stub_lib', __dir__)

require 'sketchup.rb'
load File.expand_path(File.join(__dir__, '..', 'chiisa_texture', 'main.rb'))

$stdout.set_encoding('UTF-8')
print Chiisa::Texture::Dialog.new({}).html
