# encoding: UTF-8
# Chiisa Texture - loader extension untuk SketchUp.
# Pasang berkas ini + folder chiisa_texture ke folder Plugins.

require 'sketchup.rb'
require 'extensions.rb'

module Chiisa
  module Texture
    PLUGIN_ROOT = File.dirname(__FILE__) unless defined?(PLUGIN_ROOT)

    unless file_loaded?(__FILE__)
      ext = SketchupExtension.new(
        'Chiisa Texture',
        File.join(PLUGIN_ROOT, 'chiisa_texture', 'main.rb')
      )
      ext.description = 'Tempel material tekstur dengan skala nyata 1:1 ' \
                        '(satu gambar = ukuran mm yang kamu tentukan).'
      ext.version = '0.1.0'
      ext.creator = 'Chiisa'
      ext.copyright = '2026'
      Sketchup.register_extension(ext, true)
      file_loaded(__FILE__)
    end
  end
end
