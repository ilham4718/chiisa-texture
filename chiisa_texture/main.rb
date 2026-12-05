# encoding: UTF-8
# Chiisa Texture - tempel material tekstur dengan skala nyata (1:1).
#
# Menu: Extensions > Chiisa Texture > Panel Tekstur
#
# Satuan input: mm. Satu tile tekstur = ukuran nyata yang kamu isi,
# jadi gambar 1024 px bisa mewakili 600 mm di model.

require 'sketchup.rb'
require File.join(__dir__, 'material.rb')
require File.join(__dir__, 'dialog.rb')

module Chiisa
  module Texture
    PLUGIN_NAME      = 'Chiisa Texture'
    VERSION          = '0.1.0'
    SETTINGS_KEY     = 'chiisa_texture'
    DEFAULT_WIDTH_MM = 600.0
    PREVIEW_MAX      = 3 * 1024 * 1024 # batas berkas untuk pratinjau base64

    # PNG 8x4 (kotak-kotak pink) untuk self test. Ditulis ke TEMP saat uji,
    # supaya self test tidak butuh folder _test.
    TEST_PNG_B64 = 'iVBORw0KGgoAAAANSUhEUgAAAAgAAAAECAYAAACzzX7wAAAALklEQVR4n' \
                   'GP837/xPwMDA4PmzHoQxXA9vRFMw/hMYBIPYNTQMACbgK4TxidoAgDM1g' \
                   '3E8iHEFQAAAABJRU5ErkJggg=='

    module_function

    # ------------------------------------------------------------------
    # Log: supaya error di callback menu tidak hilang ditelan SketchUp.
    # ------------------------------------------------------------------
    def log_file
      File.join(ENV['TEMP'] || '.', 'chiisa_texture.log')
    end

    def log(msg)
      File.open(log_file, 'a') do |f|
        f.puts(format('[%s] %s', Time.now.strftime('%Y-%m-%d %H:%M:%S'), msg.to_s))
      end
      nil
    rescue StandardError
      nil
    end

    def fmt(v, dec = 2)
      s = format('%.' + dec.to_s + 'f', v.to_f)
      s = s.sub(/0+$/, '')
      s = s.sub(/\.$/, '')
      s = '0' if s.empty? || s == '-0'
      s
    end

    # ------------------------------------------------------------------
    # Setelan terakhir, disimpan per model.
    # ------------------------------------------------------------------
    def store_settings(hash)
      model = Sketchup.active_model
      return if model.nil?
      begin
        model.set_attribute(SETTINGS_KEY, 'last', hash)
      rescue StandardError
        nil
      end
    end

    def last_settings
      model = Sketchup.active_model
      return {} if model.nil?
      begin
        model.get_attribute(SETTINGS_KEY, 'last', {})
      rescue StandardError
        {}
      end
    end

    # ------------------------------------------------------------------
    # Info berkas gambar.
    # ------------------------------------------------------------------
    def image_info(path)
      p = path.to_s
      raise 'berkas tidak ditemukan' unless File.file?(p)
      unless Mat.supported?(p)
        raise 'format tidak didukung (' + File.extname(p).upcase + ')'
      end

      sz = Mat.image_size(p)
      {
        'path'      => p,
        'name'      => File.basename(p),
        'width_px'  => sz ? sz[0].to_i : 0,
        'height_px' => sz ? sz[1].to_i : 0,
        'size_kb'   => (File.size(p) / 1024.0).round(1),
        'supported' => true
      }
    end

    def preview_data_uri(path)
      p = path.to_s
      return nil unless File.file?(p)
      return nil if File.size(p) > PREVIEW_MAX

      mime = case File.extname(p).downcase
             when '.png' then 'image/png'
             when '.jpg', '.jpeg' then 'image/jpeg'
             when '.bmp' then 'image/bmp'
             else return nil
             end
      'data:' + mime + ';base64,' + [File.binread(p)].pack('m0')
    rescue StandardError
      nil
    end

    # ------------------------------------------------------------------
    # Inti: permintaan dari dialog. Hasil Hash { :ok, :message, :warnings }.
    # ------------------------------------------------------------------
    def apply_request(payload)
      model = Sketchup.active_model
      return { :ok => false, :message => 'tidak ada model aktif' } if model.nil?

      path = payload['path'].to_s
      return { :ok => false, :message => 'pilih gambar dulu' } if path.empty?
      return { :ok => false, :message => 'berkas hilang: ' + path } unless File.file?(path)
      unless Mat.supported?(path)
        return { :ok => false, :message => 'format tidak didukung (' + File.extname(path).upcase + ')' }
      end

      width = payload['width_mm'].to_f
      return { :ok => false, :message => 'lebar tile harus > 0' } unless width > 0.0
      height = payload['height_mm'].to_f
      height = nil if height <= 0.0

      target = payload['target'].to_s
      target = 'material' unless %w[face object material].include?(target)
      both = payload['both_sides'] ? true : false

      sel = model.selection
      faces = []
      if target != 'material'
        faces = if target == 'face'
                  sel.grep(Sketchup::Face).to_a
                else
                  Mat.collect_faces(sel.to_a)
                end
        if faces.empty?
          msg = target == 'face' ? 'tidak ada bidang terpilih' : 'tidak ada objek terpilih'
          return { :ok => false, :message => msg }
        end
      end

      warnings = []
      sz = Mat.image_size(path)
      if sz && sz.max.to_i > Mat::SAFE_PX
        warnings << format('gambar %d x %d px: SketchUp 2020 memotong ke 1024 px ' \
                           'kecuali Preferences > OpenGL > Use maximum texture size dicentang',
                           sz[0], sz[1])
      end
      unless target == 'material'
        shared = Mat.shared_definitions(sel.to_a)
        unless shared.empty?
          warnings << 'component dipakai bersama: ' + shared.join(', ') +
                      ' (semua instance ikut berubah)'
        end
      end

      info = nil
      count = 0
      model.start_operation('Chiisa Texture: tempel tekstur', true)
      begin
        info = Mat.build(model, path, width, height)
        count = Mat.apply(faces, info[:material], both) unless faces.empty?
        model.commit_operation
      rescue StandardError => e
        begin
          model.abort_operation
        rescue StandardError
          nil
        end
        log('apply_request: ' + e.message + "\n" + Array(e.backtrace).join("\n"))
        return { :ok => false, :message => 'gagal: ' + e.message }
      end

      tile = fmt(info[:width_mm]) + ' x ' + fmt(info[:height_mm]) + ' mm'
      msg = if target == 'material'
              'material "' + info[:name] + '" dibuat (' + tile + '), belum ditempel'
            else
              'material "' + info[:name] + '" ditempel ke ' + count.to_s +
                ' bidang (' + tile + ')'
            end

      store_settings(
        'path' => path, 'width_mm' => info[:width_mm],
        'height_mm' => info[:height_mm], 'target' => target,
        'both_sides' => both ? 1 : 0, 'dir' => File.dirname(path),
        'lock' => payload['lock'] ? 1 : 0
      )

      begin
        Sketchup.status_text = 'Chiisa Texture: ' + msg
      rescue StandardError
        nil
      end

      { :ok => true, :message => msg, :warnings => warnings,
        :name => info[:name], :faces => count,
        :width_mm => info[:width_mm], :height_mm => info[:height_mm] }
    rescue StandardError => e
      log('apply_request luar: ' + e.message)
      { :ok => false, :message => 'gagal: ' + e.message }
    end

    # ------------------------------------------------------------------
    # Uji mandiri tanpa menyisakan material / geometri.
    # ------------------------------------------------------------------
    def self_test
      lines = []
      ok_all = true
      add = lambda do |name, ok, detail|
        lines << format('%-38s %-6s %s', name, ok ? 'PASS' : 'GAGAL', detail.to_s)
        ok_all = false unless ok
      end

      tmp = File.join(ENV['TEMP'] || '.', 'chiisa_texture_selftest.png')
      mats = []
      grp = nil
      model = Sketchup.active_model

      lines << '--- berkas & dimensi ---'
      begin
        File.binwrite(tmp, TEST_PNG_B64.unpack1('m0'))
        sz = Mat.image_size(tmp)
        add.call('baca dimensi PNG 8x4', sz == [8, 4], sz.inspect)
      rescue StandardError => e
        add.call('tulis berkas uji', false, 'ERROR ' + e.message)
        sz = nil
      end

      add.call('webp ditolak', !Mat.supported?('a.webp'), '')
      add.call('png diterima', Mat.supported?('a.PNG'), '')
      add.call('nama dasar', Mat.base_name('C:/x/kayu_jati.png') == 'kayu_jati', '')

      lines << '--- material & skala ---'
      if model.nil?
        add.call('model aktif', false, 'tidak ada model')
      else
        begin
          model.start_operation('Chiisa Texture self-test', true)

          info = Mat.build(model, tmp, 600.0, nil, 'ChiisaTexUji')
          mats << info[:material]
          wmm = info[:texture].width * 25.4
          hmm = info[:texture].height * 25.4
          add.call('lebar tile 600 mm', (wmm - 600.0).abs < 0.05, fmt(wmm) + ' mm')
          add.call('tinggi ikut rasio 8:4', (hmm - 300.0).abs < 0.5, fmt(hmm) + ' mm')
          add.call('nama material', info[:name] == 'ChiisaTexUji', info[:name])

          info2 = Mat.build(model, tmp, 300.0, 300.0, 'ChiisaTexUji')
          mats << info2[:material]
          add.call('nama unik otomatis', info2[:name] == 'ChiisaTexUji 2', info2[:name])
          add.call('skala 300 x 300 mm',
                   (info2[:texture].width * 25.4 - 300.0).abs < 0.05 &&
                   (info2[:texture].height * 25.4 - 300.0).abs < 0.05, '')

          grp = model.active_entities.add_group
          f = grp.entities.add_face(
            Geom::Point3d.new(0, 0, 0), Geom::Point3d.new(100.mm, 0, 0),
            Geom::Point3d.new(100.mm, 100.mm, 0), Geom::Point3d.new(0, 100.mm, 0)
          )
          n = Mat.apply([f], info[:material], true)
          add.call('tempel ke bidang', n == 1 && f.material == info[:material], n.to_s + ' bidang')
          add.call('sisi belakang ikut', f.back_material == info[:material], '')
        rescue StandardError => e
          add.call('pembangunan di SketchUp', false, 'ERROR ' + e.message)
        ensure
          begin
            model.start_operation('Chiisa Texture self-test: bersihkan', true)
            begin
              model.active_entities.erase_entities(grp) if grp && grp.valid?
            rescue StandardError
              nil
            end
            mats.each do |m|
              begin
                model.materials.remove(m)
              rescue StandardError
                nil
              end
            end
            model.commit_operation
          rescue StandardError
            nil
          end
        end
      end

      lines << '--- dialog ---'
      begin
        html = Dialog.new({}).html
        add.call('placeholder terganti', !html.include?('__'), '')
        add.call('html panggil pick_image', html.include?('sketchup.pick_image'), '')
        add.call('html panggil apply', html.include?('sketchup.apply'), '')
        add.call('show_dialog ada di modul', Texture.respond_to?(:show_dialog), '')
      rescue StandardError => e
        add.call('dialog', false, 'ERROR ' + e.message)
      end

      begin
        File.delete(tmp) if File.file?(tmp)
      rescue StandardError
        nil
      end

      lines << ''
      lines << (ok_all ? 'SEMUA OK' : 'ADA YANG GAGAL')
      lines << ('Chiisa Texture v' + VERSION)
      UI.messagebox(lines.join("\n"))
      ok_all
    end

    # ------------------------------------------------------------------
    def show_help
      UI.messagebox(
        'Chiisa Texture v' + VERSION + "\n\n" \
        "1. Extensions > Chiisa Texture > Panel Tekstur.\n" \
        "2. Klik Pilih Gambar (PNG/JPG/BMP/TGA/TIF).\n" \
        "3. Isi lebar nyata satu tile, misal 600 mm untuk ubin 60 cm.\n" \
        "   Tinggi ikut rasio gambar; matikan RASIO kalau mau sendiri.\n" \
        "4. Pilih target: bidang terpilih, objek terpilih, atau material saja.\n" \
        "5. Klik Tempel.\n\n" \
        "Skala: satu tile = ukuran yang kamu isi. Contoh gambar ubin pabrik\n" \
        "berlabel 600x600 mm -> isi 600, tekstur jadi 1:1 di model.\n\n" \
        "Catatan:\n" \
        "- SketchUp 2020 memotong tekstur > 1024 px; centang\n" \
        "  Preferences > OpenGL > Use maximum texture size kalau perlu.\n" \
        "- Material hanya hidup di model. Simpan permanen lewat panel\n" \
        "  Colors/Materials: klik kanan material > Save as.\n" \
        "- Rotasi/geser tekstur tetap manual: klik kanan > Texture > Position."
      )
    end

    def show_log
      if !File.file?(log_file)
        UI.messagebox('Belum ada log: ' + log_file)
        return
      end
      lines = File.readlines(log_file)
      tail = lines.last(40)
      UI.messagebox("Chiisa Texture v" + VERSION + "\n\n" + tail.join + "\n\n" + log_file)
    rescue StandardError => e
      UI.messagebox('Gagal membaca log: ' + e.message)
    end

    def show_dialog
      Dialog.new(last_settings).show
    end
  end
end

# ----------------------------------------------------------------------
# Menu + toolbar
# ----------------------------------------------------------------------
unless file_loaded?(__FILE__)
  cmd = UI::Command.new('Panel Tekstur') { Chiisa::Texture.show_dialog }
  cmd.tooltip = 'Chiisa Texture: tempel tekstur dengan skala nyata'
  cmd.status_bar_text = 'Pilih gambar, isi ukuran tile (mm), tempel ke bidang.'
  cmd.menu_text = 'Panel Tekstur'

  test = UI::Command.new('Self Test') { Chiisa::Texture.self_test }
  test.status_bar_text = 'Uji material, skala, dan dialog tanpa menyisakan data.'

  help = UI::Command.new('Bantuan') { Chiisa::Texture.show_help }
  help.status_bar_text = 'Cara pakai Chiisa Texture.'

  logcmd = UI::Command.new('Lihat Log') { Chiisa::Texture.show_log }
  logcmd.status_bar_text = 'Lihat 40 baris terakhir chiisa_texture.log.'

  icons = File.join(__dir__, 'icons')
  small = File.join(icons, 'texture24.png')
  large = File.join(icons, 'texture32.png')
  if File.exist?(small) && File.exist?(large)
    cmd.small_icon = small
    cmd.large_icon = large
  end

  menu = UI.menu('Extensions')
  sub = menu.add_submenu(Chiisa::Texture::PLUGIN_NAME)
  sub.add_item(cmd)
  sub.add_separator
  sub.add_item(test)
  sub.add_item(help)
  sub.add_item(logcmd)

  tb = UI::Toolbar.new(Chiisa::Texture::PLUGIN_NAME)
  tb.add_item(cmd)
  tb.restore

  file_loaded(__FILE__)
end
