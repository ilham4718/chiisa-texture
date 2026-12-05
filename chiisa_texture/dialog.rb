# encoding: UTF-8
# Panel satu layar Chiisa Texture (UI::HtmlDialog).
#
# Kenapa HtmlDialog: pratinjau gambar dan penguncian rasio harus hidup
# sebelum tombol Tempel ditekan. UI.inputbox tidak bisa menampilkan gambar
# dan tidak bisa mematikan field.

require 'json'

module Chiisa
  module Texture
    class Dialog
      SPEC = {
        :dialog_title    => 'Chiisa Texture',
        :preferences_key => 'ChiisaTextureDialog',
        :scrollable      => true,
        :resizable       => true,
        :width           => 420,
        :height          => 640
      }

      def initialize(values)
        @values = values || {}
        @dialog = nil
      end

      def self.fmt(v)
        format('%.2f', v.to_f)
      end

      def html
        v = @values
        width  = (v['width_mm'] || DEFAULT_WIDTH_MM).to_f
        height = (v['height_mm'] || width).to_f
        lock   = v.key?('lock') ? (v['lock'].to_i != 0) : true
        both   = v.key?('both_sides') ? (v['both_sides'].to_i == 1) : true
        target = %w[face object material].include?(v['target'].to_s) ? v['target'].to_s : 'face'
        name   = File.basename(v['path'].to_s, File.extname(v['path'].to_s))
        name   = '' if name.nil?

        t = HTML.dup
        t = t.gsub('__WIDTH__')  { Dialog.fmt(width) }
        t = t.gsub('__HEIGHT__') { Dialog.fmt(height) }
        t = t.gsub('__LOCK__')   { lock ? '1' : '0' }
        t = t.gsub('__BOTH__')   { both ? '1' : '0' }
        t = t.gsub('__TARGET__') { target }
        t = t.gsub('__NAME__')   { name.to_s.gsub(/[<>&"]/, '') }
        t
      end

      def show
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return @dialog
        end

        @dialog = UI::HtmlDialog.new(SPEC)
        @dialog.set_html(html)

        @dialog.add_action_callback('pick_image') do |_ctx, _payload|
          handle_pick
        end

        @dialog.add_action_callback('apply') do |_ctx, payload|
          handle_apply(payload)
        end

        @dialog.add_action_callback('close_panel') do |_ctx, _payload|
          @dialog.close unless @dialog.nil?
        end

        begin
          @dialog.center
        rescue StandardError
          nil
        end

        @dialog.show
        @dialog
      end

      # ------------------------------------------------------------------
      def say(text, ok = true)
        d = @dialog
        return if d.nil?
        begin
          d.execute_script(
            'window.onStatus(' + JSON.generate(text.to_s) + ',' +
            (ok ? 'true' : 'false') + ')'
          )
        rescue StandardError
          nil
        end
      end

      def say_js(js)
        d = @dialog
        return if d.nil?
        begin
          d.execute_script(js)
        rescue StandardError
          nil
        end
      end

      def handle_pick
        dir = @values['dir'].to_s
        unless File.directory?(dir)
          begin
            dir = Dir.home
          rescue StandardError
            dir = ''
          end
        end

        path = UI.openpanel(
          'Pilih gambar tekstur', dir,
          'Gambar|*.png;*.jpg;*.jpeg;*.bmp;*.tga;*.tif;*.tiff||'
        )
        return if path.nil? || path.to_s.empty?

        begin
          info = Texture.image_info(path)
        rescue StandardError => e
          say('gagal membaca gambar: ' + e.message, false)
          return
        end

        info['preview'] = Texture.preview_data_uri(path)
        @values['path'] = path
        @values['dir'] = File.dirname(path)
        say_js('window.onImage(' + JSON.generate(info) + ')')
      rescue StandardError => e
        Texture.log('handle_pick: ' + e.message)
        say('gagal membuka gambar: ' + e.message, false)
      end

      def handle_apply(payload)
        req = begin
          JSON.parse(payload.to_s)
        rescue StandardError
          nil
        end

        if req.nil?
          say('gagal membaca permintaan', false)
          return
        end

        req['path'] = @values['path'].to_s if req['path'].to_s.empty?

        res = Texture.apply_request(req)
        msg = res[:message].to_s
        warns = res[:warnings].to_a
        msg += "\n" + warns.join("\n") unless warns.empty?
        say(msg, res[:ok] ? true : false)
      rescue StandardError => e
        Texture.log('handle_apply: ' + e.message)
        say('gagal: ' + e.message, false)
      end

      HTML = <<-HTML
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  * { box-sizing: border-box; }
  body { font-family: "Segoe UI", Arial, sans-serif; background:#1e1f24;
         color:#e8e8ea; margin:0; padding:12px 14px 16px; font-size:13px; }
  h1 { font-size:15px; margin:0 0 10px; color:#ff8fb1; letter-spacing:.3px; }
  #preview { height:168px; border:1px solid #3d404a; border-radius:6px;
             background-color:#2a2c33;
             background-image:linear-gradient(45deg,#33363e 25%,transparent 25%),
               linear-gradient(-45deg,#33363e 25%,transparent 25%),
               linear-gradient(45deg,transparent 75%,#33363e 75%),
               linear-gradient(-45deg,transparent 75%,#33363e 75%);
             background-size:16px 16px;
             background-position:0 0,0 8px,8px -8px,-8px 0;
             display:flex; align-items:center; justify-content:center;
             overflow:hidden; }
  #preview img { width:100%; height:100%; object-fit:contain; display:none; }
  #preview .empty { color:#6f727b; font-size:11px; text-align:center;
                    padding:0 18px; line-height:1.5; }
  .meta { margin-top:6px; font-size:11px; color:#8b8e98; min-height:15px; }
  .meta b { color:#c9cbd3; font-weight:600; }
  button.pick { width:100%; margin-top:8px; padding:8px; border:1px solid #ff8fb1;
                border-radius:6px; background:transparent; color:#ff8fb1;
                font-weight:600; font-size:12.5px; cursor:pointer; }
  button.pick:hover { background:#3a2630; }
  label { display:block; margin:10px 0 3px; color:#b9bbc4; font-size:11px;
          text-transform:uppercase; letter-spacing:.4px; }
  .row { display:flex; gap:10px; }
  .row > div { flex:1; }
  input[type=number] {
    width:100%; background:#2a2c33; color:#e8e8ea; border:1px solid #3d404a;
    border-radius:5px; padding:6px 8px; font-size:13px; }
  input:focus { outline:none; border-color:#ff8fb1; }
  input:disabled { color:#6b6e77; background:#24262c; border-color:#33363e; }
  .pills { display:flex; gap:6px; margin-top:6px; }
  .pill { flex:1; padding:7px 4px; border:1px solid #3d404a; border-radius:6px;
          background:#25272e; color:#9fa2ac; font-size:11.5px; cursor:pointer;
          font-weight:600; letter-spacing:.2px; }
  .pill.on { background:#ff8fb1; border-color:#ff8fb1; color:#20141a; }
  .pill.small { flex:0 0 auto; padding:7px 10px; min-width:74px; }
  .cap { font-size:10px; color:#7f828c; text-transform:uppercase;
         letter-spacing:.5px; margin:12px 0 4px; }
  #readout { margin-top:12px; padding:9px 10px; background:#191a1f;
             border:1px solid #2f323a; border-radius:6px; font-size:11.5px;
             line-height:1.55; color:#b9bbc4; min-height:54px; }
  #readout b { color:#e8e8ea; font-weight:600; }
  .warn { color:#ffb46b; }
  button.go { width:100%; margin-top:12px; padding:9px; border:none;
              border-radius:6px; background:#ff8fb1; color:#20141a;
              font-weight:700; font-size:13px; cursor:pointer;
              letter-spacing:.3px; }
  button.go:hover { background:#ffa6c1; }
  button.go:disabled { opacity:.45; cursor:default; }
  #status { margin-top:8px; font-size:11px; color:#7f828c; min-height:30px;
            white-space:pre-wrap; line-height:1.5; }
  #status.ok { color:#8fd6a4; }
  #status.err { color:#ff7b7b; }
  .hint { color:#6f727b; font-size:10px; margin-top:3px; line-height:1.4; }
</style>
</head>
<body>
  <h1>Chiisa Texture</h1>

  <div id="preview"><div class="empty">Belum ada gambar.<br>Klik tombol di bawah, lalu pilih satu berkas.</div></div>
  <div class="meta" id="meta"></div>

  <button class="pick" id="pick">Pilih Gambar</button>

  <div class="cap">Ukuran satu tile di model</div>
  <div class="row">
    <div>
      <label>Lebar (mm)</label>
      <input id="width" type="number" step="1" min="0.1" value="__WIDTH__">
    </div>
    <div>
      <label>Tinggi (mm)</label>
      <input id="height" type="number" step="1" min="0.1" value="__HEIGHT__">
    </div>
  </div>
  <div class="pills">
    <button class="pill small" id="lock">RASIO ON</button>
    <div class="hint" style="flex:1;margin-top:0">Rasio ON = tinggi ikut gambar.</div>
  </div>

  <div class="cap">Tempel ke</div>
  <div class="pills">
    <button class="pill" data-target="face">Bidang terpilih</button>
    <button class="pill" data-target="object">Objek terpilih</button>
    <button class="pill" data-target="material">Material saja</button>
  </div>

  <div class="pills">
    <button class="pill small" id="both">DUA SISI ON</button>
    <div class="hint" style="flex:1;margin-top:0">Sisi belakang ikut ditempel.</div>
  </div>

  <div id="readout"></div>

  <button class="go" id="go" disabled>Tempel</button>
  <div id="status"></div>

<script>
  var S = { path: '', w: 0, h: 0, lock: '__LOCK__' === '1',
            both: '__BOTH__' === '1', target: '__TARGET__' };
  var NAME = '__NAME__';

  function $(id) { return document.getElementById(id); }

  function num(id) {
    var v = parseFloat($(id).value);
    return isFinite(v) ? v : 0;
  }

  function fix(v, dec) {
    var m = Math.pow(10, dec);
    return (Math.round(v * m) / m).toString();
  }

  function setPill(id, on, textOn, textOff) {
    var b = $(id);
    b.className = on ? 'pill small on' : 'pill small';
    if (textOn) { b.textContent = on ? textOn : textOff; }
  }

  function paintTarget() {
    var list = document.querySelectorAll('.pill[data-target]');
    for (var i = 0; i < list.length; i++) {
      var on = (list[i].getAttribute('data-target') === S.target);
      list[i].className = on ? 'pill on' : 'pill';
    }
  }

  function applyAspect() {
    if (S.lock && S.w > 0 && S.h > 0) {
      var w = num('width');
      if (w > 0) { $('height').value = fix(w * S.h / S.w, 2); }
    }
  }

  function paint() {
    var w = num('width');
    var h = num('height');
    var html = '';
    if (w > 0 && h > 0) {
      var area = (w * h) / 1000000.0;
      html += '<b>1 tile</b> ' + fix(w, 2) + ' x ' + fix(h, 2) + ' mm';
      html += ' &nbsp; <b>luas</b> ' + fix(area, 4) + ' m2';
      if (S.w > 0 && S.h > 0) {
        var px_per_mm = S.w / w;
        html += '<br><b>Kerapatan</b> ' + fix(px_per_mm, 3) + ' px/mm';
        if (S.w > 1024 || S.h > 1024) {
          html += ' <span class="warn">(gambar > 1024 px: bisa dipotong SketchUp 2020)</span>';
        }
      }
    } else {
      html += '<span class="warn">Lebar dan tinggi harus > 0.</span>';
    }
    $('readout').innerHTML = html;
    $('go').disabled = (S.path === '' || w <= 0 || h <= 0);
  }

  function paintMeta() {
    if (S.path === '') { $('meta').innerHTML = ''; return; }
    var t = '<b>' + NAME + '</b>';
    if (S.w > 0 && S.h > 0) { t += ' &nbsp; ' + S.w + ' x ' + S.h + ' px'; }
    if (S.kb) { t += ' &nbsp; ' + S.kb + ' KB'; }
    $('meta').innerHTML = t;
  }

  window.onImage = function (info) {
    S.path = info.path || '';
    S.w = info.width_px || 0;
    S.h = info.height_px || 0;
    S.kb = info.size_kb || 0;
    NAME = info.name || '';
    $('preview').innerHTML = '<div class="empty">pratinjau tidak tersedia<br>(format TGA/TIF atau berkas > 3 MB)</div>';
    if (info.preview) {
      var img = new Image();
      img.onload = function () {
        if (!S.w || !S.h) {
          S.w = img.naturalWidth; S.h = img.naturalHeight;
          paintMeta(); applyAspect(); paint();
        }
      };
      img.src = info.preview;
      $('preview').innerHTML = '';
      $('preview').appendChild(img);
      img.style.display = 'block';
    }
    if (S.lock) { applyAspect(); }
    paintMeta(); paint();
    $('status').textContent = '';
  };

  window.onStatus = function (t, ok) {
    var s = $('status');
    s.textContent = t;
    s.className = ok ? 'ok' : 'err';
  };

  $('pick').addEventListener('click', function () {
    $('status').textContent = 'membuka berkas...';
    $('status').className = '';
    sketchup.pick_image();
  });

  $('lock').addEventListener('click', function () {
    S.lock = !S.lock;
    setPill('lock', S.lock, 'RASIO ON', 'RASIO OFF');
    $('height').disabled = S.lock;
    if (S.lock) { applyAspect(); }
    paint();
  });

  $('both').addEventListener('click', function () {
    S.both = !S.both;
    setPill('both', S.both, 'DUA SISI ON', 'DUA SISI OFF');
  });

  var tg = document.querySelectorAll('.pill[data-target]');
  for (var i = 0; i < tg.length; i++) {
    tg[i].addEventListener('click', function () {
      S.target = this.getAttribute('data-target');
      paintTarget(); paint();
    });
  }

  $('width').addEventListener('input', function () { applyAspect(); paint(); });
  $('height').addEventListener('input', paint);

  $('go').addEventListener('click', function () {
    var payload = {
      path: S.path,
      width_mm: num('width'),
      height_mm: num('height'),
      target: S.target,
      both_sides: S.both,
      lock: S.lock
    };
    $('status').textContent = 'menempel...';
    $('status').className = '';
    sketchup.apply(JSON.stringify(payload));
  });

  setPill('lock', S.lock, 'RASIO ON', 'RASIO OFF');
  $('height').disabled = S.lock;
  setPill('both', S.both, 'DUA SISI ON', 'DUA SISI OFF');
  paintTarget();
  paint();
</script>
</body>
</html>
      HTML
    end
  end
end
