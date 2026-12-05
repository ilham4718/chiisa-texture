# encoding: UTF-8
# Chiisa Texture - inti material: baca dimensi gambar, buat material,
# set skala nyata, lalu tempel ke bidang.
#
# Berkas ini tidak menyentuh UI, jadi bisa diuji headless dengan stub.

module Chiisa
  module Texture
    module Mat
      SUPPORTED = %w[.jpg .jpeg .png .bmp .tga .tif .tiff].freeze
      SAFE_PX   = 1024
      MAX_DEPTH = 32

      module_function

      # ------------------------------------------------------------------
      # Nama & format berkas
      # ------------------------------------------------------------------
      def supported?(path)
        SUPPORTED.include?(File.extname(path.to_s).downcase)
      end

      def base_name(path)
        File.basename(path.to_s, File.extname(path.to_s))
      end

      def unique_name(model, base)
        name = base.to_s
        return 'Tekstur' if name.empty?
        return name if model.materials[name].nil?

        i = 2
        i += 1 while model.materials[name + ' ' + i.to_s]
        name + ' ' + i.to_s
      end

      # ------------------------------------------------------------------
      # Dimensi piksel tanpa library tambahan (header saja).
      # Hasil: [lebar, tinggi] atau nil kalau format tidak dikenali.
      # ------------------------------------------------------------------
      def png_size(b)
        return nil unless b.length >= 24
        return nil unless b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47
        w = (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19]
        h = (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23]
        [w, h]
      end

      def jpeg_size(b)
        n = b.length
        return nil unless n > 4 && b[0] == 0xFF && b[1] == 0xD8
        i = 2
        while i + 2 < n
          i += 1 while i < n && b[i] != 0xFF
          i += 1 while i < n && b[i] == 0xFF
          break if i >= n
          m = b[i]
          i += 1
          next if m == 0xD8 || m == 0xD9 || m == 0x01 || (m >= 0xD0 && m <= 0xD7)
          break if i + 1 >= n
          len = (b[i] << 8) | b[i + 1]
          break if len < 2
          if m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC
            return nil if i + 6 >= n
            h = (b[i + 3] << 8) | b[i + 4]
            w = (b[i + 5] << 8) | b[i + 6]
            return [w, h]
          end
          i += len
        end
        nil
      end

      def bmp_size(b)
        return nil unless b.length >= 26 && b[0] == 0x42 && b[1] == 0x4D
        w = b[18] | (b[19] << 8) | (b[20] << 16) | (b[21] << 24)
        h = b[22] | (b[23] << 8) | (b[24] << 16) | (b[25] << 24)
        h -= 4_294_967_296 if h >= 2_147_483_648
        [w, h.abs]
      end

      def image_size(path)
        p = path.to_s
        return nil unless File.file?(p)
        head = File.binread(p, 128 * 1024)
        return nil if head.nil?
        b = head.bytes
        png_size(b) || jpeg_size(b) || bmp_size(b)
      rescue StandardError
        nil
      end

      # ------------------------------------------------------------------
      # Buat material + set skala nyata.
      # width_mm / height_mm = ukuran satu tile di model (mm).
      # height_mm <= 0 -> dihitung dari rasio gambar.
      # ------------------------------------------------------------------
      def build(model, path, width_mm, height_mm = nil, name = nil)
        raise ArgumentError, 'tidak ada model aktif' if model.nil?

        p = path.to_s
        raise ArgumentError, 'berkas tidak ditemukan: ' + p unless File.file?(p)
        unless supported?(p)
          raise ArgumentError, 'format tidak didukung (' + File.extname(p).upcase + ')'
        end

        w = width_mm.to_f
        raise ArgumentError, 'lebar tile harus > 0' unless w > 0.0

        h = height_mm.to_f
        if h <= 0.0
          sz = image_size(p)
          h = (sz && sz[0].to_i > 0) ? w * sz[1].to_f / sz[0].to_f : 0.0
        end

        base = name.to_s.strip
        base = base_name(p) if base.empty?

        mat = model.materials.add(unique_name(model, base))
        begin
          # putih = tanpa tint; warna material mengalikan tekstur di SketchUp
          mat.color = Sketchup::Color.new(255, 255, 255)
        rescue StandardError
          nil
        end

        tex = nil
        begin
          mat.texture = p
          tex = mat.texture
          if tex.nil?
            raise 'tekstur gagal dimuat (format tidak dikenali SketchUp)'
          end

          # Sketchup::Texture tidak punya width= / height=; yang resmi hanya
          # size= (angka tunggal = jaga rasio, array dua angka = paksa lebar
          # & tinggi). Ini yang membuat skala 1:1 presisi.
          if h > 0.0
            tex.size = [w.mm.to_f, h.mm.to_f]
          else
            tex.size = w.mm.to_f
          end
          raise 'gagal menyetel skala tekstur' if tex.width.to_f <= 0.0
        rescue StandardError
          begin
            model.materials.remove(mat)
          rescue StandardError
            nil
          end
          raise
        end

        {
          :material => mat, :texture => tex, :name => mat.name,
          :width_mm => w, :height_mm => h, :path => p
        }
      end

      # ------------------------------------------------------------------
      # Telusuri seleksi: kumpulkan bidang, termasuk di dalam group dan
      # component. Definisi component hanya dikunjungi sekali supaya
      # bidang bersama tidak dihitung dobel.
      # ------------------------------------------------------------------
      def collect_faces(items)
        acc = []
        walk(items, acc, {}, 0)
        acc
      end

      def walk(items, acc, seen, depth)
        return if depth > MAX_DEPTH
        Array(items).each do |e|
          case e
          when Sketchup::Face
            next if seen[e.object_id]
            seen[e.object_id] = true
            acc << e
          when Sketchup::Group
            walk(e.entities, acc, seen, depth + 1)
          when Sketchup::ComponentInstance
            begin
              walk(e.definition.entities, acc, seen, depth + 1)
            rescue StandardError
              next
            end
          end
        end
      end

      def collect_definitions(items, acc = [], depth = 0)
        return acc if depth > MAX_DEPTH
        Array(items).each do |e|
          case e
          when Sketchup::Group
            collect_definitions(e.entities, acc, depth + 1)
          when Sketchup::ComponentInstance
            d = e.definition
            acc << d unless acc.include?(d)
            collect_definitions(d.entities, acc, depth + 1)
          end
        end
        acc
      end

      def shared_definitions(items)
        names = []
        collect_definitions(items).each do |d|
          begin
            next unless d.instances.length > 1
            n = d.name.to_s
            names << (n.empty? ? 'component' : n)
          rescue StandardError
            nil
          end
        end
        names.uniq
      end

      # ------------------------------------------------------------------
      # Tempel material ke bidang. both = true -> sisi belakang juga.
      # ------------------------------------------------------------------
      def apply(faces, mat, both = true)
        n = 0
        faces.each do |f|
          begin
            next unless f.valid?
            f.material = mat
            f.back_material = mat if both
            n += 1
          rescue StandardError
            next
          end
        end
        n
      end
    end
  end
end
