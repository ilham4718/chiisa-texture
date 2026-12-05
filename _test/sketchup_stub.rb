# encoding: UTF-8
# Stub API SketchUp secukupnya untuk menguji chiisa_texture/main.rb,
# material.rb, dan dialog.rb di Ruby biasa (tanpa membuka SketchUp).
#
# Bagian yang ditiru: material + tekstur (termasuk skala inci), entities
# bersarang (group & component), seleksi, UI.openpanel, menu, HtmlDialog.
# Tujuannya menangkap kesalahan Ruby/API, bukan meniru render.

require 'set'

# SketchUp: 1 mm = 1/25.4 inci. Panjang internal selalu inci.
class Numeric
  def mm
    self / 25.4
  end
end

module Geom
  class Point3d
    attr_reader :x, :y, :z

    def initialize(x = 0.0, y = 0.0, z = 0.0)
      @x = x.to_f
      @y = y.to_f
      @z = z.to_f
    end

    def to_a
      [@x, @y, @z]
    end
  end
end

module Sketchup
  class Color
    attr_reader :red, :green, :blue

    def initialize(r = 0, g = 0, b = 0)
      @red = r
      @green = g
      @blue = b
    end
  end

  # Texture asli SketchUp hanya punya pembaca width/height dan setter size=.
  # Stub sengaja tidak menyediakan width=/height= supaya kode yang salah
  # langsung ketahuan di tes headless.
  class Texture
    attr_reader :filename, :width, :height

    def initialize(path)
      @filename = path.to_s
      @width = 1.0  # inci
      @height = 1.0
    end

    def size=(v)
      if v.is_a?(Array)
        @width = v[0].to_f
        @height = v[1].to_f
      else
        ratio = (@width > 0.0) ? (@height / @width) : 1.0
        @width = v.to_f
        @height = @width * ratio
      end
      v
    end
  end

  class Material
    attr_reader :name
    attr_accessor :color

    def initialize(name)
      @name = name.to_s
      @texture = nil
    end

    def texture=(path)
      ext = File.extname(path.to_s).downcase
      @texture = %w[.jpg .jpeg .png .bmp .tga .tif .tiff].include?(ext) ? Texture.new(path) : nil
    end

    def texture
      @texture
    end
  end

  class Materials
    attr_reader :store

    def initialize
      @store = {}
    end

    def add(name)
      key = name.to_s
      raise ArgumentError, "material '#{key}' sudah ada" if @store.key?(key)
      mat = Material.new(key)
      @store[key] = mat
      mat
    end

    def [](name)
      @store[name.to_s]
    end

    def remove(mat)
      @store.delete(mat.name)
      true
    end

    def size
      @store.size
    end

    def names
      @store.keys
    end

    def each(&block)
      @store.values.each(&block)
    end
  end

  class Face
    attr_accessor :material, :back_material

    def initialize
      @valid = true
    end

    def valid?
      @valid
    end

    def invalidate
      @valid = false
    end
  end

  class Entities
    include Enumerable

    attr_reader :items

    def initialize
      @items = []
    end

    def each(&block)
      @items.each(&block)
    end

    def grep(klass)
      @items.select { |e| e.is_a?(klass) }
    end

    def add_face(*points)
      f = Face.new
      f.instance_variable_set(:@points, points.flatten)
      @items << f
      f
    end

    def add_group
      g = Group.new
      @items << g
      g
    end

    def erase_entities(e)
      @items.delete(e)
      e.instance_variable_set(:@deleted, true) if e.respond_to?(:deleted=)
      true
    end
  end

  class Group
    attr_reader :entities
    attr_accessor :name, :deleted

    def initialize
      @entities = Entities.new
      @name = ''
      @deleted = false
      @attrs = {}
    end

    def valid?
      !@deleted
    end

    def set_attribute(d, k, v)
      @attrs[[d, k]] = v
    end

    def get_attribute(d, k, default = nil)
      @attrs.fetch([d, k], default)
    end
  end

  class ComponentDefinition
    attr_reader :entities
    attr_accessor :name

    def initialize(name = 'Component')
      @entities = Entities.new
      @name = name
      @instances = []
    end

    def instances
      @instances
    end

    def _add_instance(inst)
      @instances << inst
    end
  end

  class ComponentInstance
    attr_reader :definition

    def initialize(defn)
      @definition = defn
      defn._add_instance(self)
      @valid = true
    end

    def valid?
      @valid
    end
  end

  class Selection
    include Enumerable

    attr_reader :items

    def initialize
      @items = []
    end

    def each(&block)
      @items.each(&block)
    end

    def add(e)
      @items << e
      true
    end

    def clear
      @items.clear
      true
    end

    def grep(klass)
      @items.select { |e| e.is_a?(klass) }
    end

    def length
      @items.length
    end
  end

  class Model
    attr_reader :materials, :selection, :operations
    attr_accessor :active_entities

    def initialize
      @materials = Materials.new
      @selection = Selection.new
      @active_entities = Entities.new
      @attrs = {}
      @operations = []
    end

    def start_operation(name, _disable = false)
      @operations << [:start, name]
      true
    end

    def commit_operation
      @operations << [:commit, nil]
      true
    end

    def abort_operation
      @operations << [:abort, nil]
      true
    end

    def set_attribute(d, k, v)
      @attrs[[d, k]] = v
    end

    def get_attribute(d, k, default = nil)
      @attrs.fetch([d, k], default)
    end

    def active_view
      nil
    end
  end

  class Extension
    attr_accessor :description, :version, :creator, :copyright
    attr_reader :name, :path

    def initialize(name, path)
      @name = name
      @path = path
    end
  end

  @model = Model.new
  @status_text = ''

  class << self
    attr_accessor :model, :status_text

    def active_model
      @model
    end

    def register_extension(ext, do_load = true)
      @extensions ||= []
      @extensions << ext
      load(ext.path) if do_load && ext.path && File.exist?(ext.path)
      ext
    end

    def extensions
      @extensions ||= []
    end

    def version
      '99.0.0'
    end
  end
end

module UI
  MESSAGEBOX = []

  class Command
    attr_accessor :tooltip, :status_bar_text, :menu_text,
                  :small_icon, :large_icon

    def initialize(_name, &block); end
  end

  class Menu
    attr_reader :items

    def initialize
      @items = []
    end

    def add_item(cmd)
      @items << cmd
      cmd
    end

    def add_separator
      @items << :separator
    end

    def add_submenu(name)
      m = Menu.new
      @items << [name, m]
      m
    end
  end

  class Toolbar
    def initialize(_name); end
    def add_item(_c); true; end
    def restore; true; end
  end

  class HtmlDialog
    attr_reader :html
    attr_accessor :visible

    def initialize(_opts = {}); end

    def set_html(html)
      @html = html
      true
    end

    def callbacks
      @callbacks ||= {}
    end

    def scripts
      @scripts ||= []
    end

    def add_action_callback(name, &block)
      callbacks[name.to_s] = block
    end

    def show
      @visible = true
      true
    end

    def visible?
      @visible ? true : false
    end

    def center; true; end
    def bring_to_front; true; end
    def close
      @visible = false
      true
    end

    def execute_script(js)
      scripts << js.to_s
      true
    end
  end

  @openpanel_result = nil

  class << self
    attr_accessor :openpanel_result

    def messagebox(text, *_args)
      MESSAGEBOX << text.to_s
      1
    end

    def menu(_name = '')
      @menu ||= Menu.new
    end

    def openpanel(_title, _dir, _filter)
      @openpanel_result
    end

    def start_timer(_sec, _repeat = false); true; end
  end
end

# SketchUp punya SketchupExtension sebagai kelas top-level.
SketchupExtension = Sketchup::Extension

def file_loaded?(_path)
  $__loaded_files && $__loaded_files.include?(_path)
end

def file_loaded(_path)
  $__loaded_files ||= []
  $__loaded_files << _path
  true
end
