# app/services/brand_asset_generator.rb
require "mini_magick"
require "fileutils"

class BrandAssetGenerator
  SIZES = {
    pwa_192: 192,
    pwa_512: 512,
    maskable_512: 512,
    apple_touch: 180,
    favicon_32: 32,
    favicon_16: 16,
    og_w: 1200,
    og_h: 630
  }

  def initialize(brand_item)
    @brand     = brand_item
    @meta      = brand_item.meta || {}
    @slug      = @brand.slug.presence || @brand.id.to_s
    @primary   = @meta.dig("palette", "--color-primary") || "#0ea5e9"
    @logo_svg  = @meta.dig("logo", "light_url") || "/logos/#{@slug}.svg"
    @font_path = @meta.dig("fonts", "ttf_path") # opzionale: es. /public/fonts/Inter.ttf
    @base_dir  = Rails.root.join("public", "brands", @slug)
    @fav_dir   = @base_dir.join("favicons")
    FileUtils.mkdir_p @fav_dir
  end

  def call!
    raster = rasterize_svg_to_png(@logo_svg, 1024) # PNG grande di partenza

    make_icon(raster, :pwa_192)
    make_icon(raster, :pwa_512)
    make_maskable_icon(raster, :maskable_512, bg: @primary)
    make_icon(raster, :apple_touch)

    make_icon(raster, :favicon_32)
    make_icon(raster, :favicon_16)
    make_multi_ico! # favicon.ico 16/32/48

    og = generate_og!(raster)

    update_meta_paths!(og_path: og)

    true
  end

  private

  def rasterize_svg_to_png(rel_path, size)
    src = Rails.root.join("public", rel_path.delete_prefix("/"))
    raise "Logo SVG non trovato: #{src}" unless File.exist?(src)
    png = MiniMagick::Image.open(src.to_s)
    png.format "png"
    png.resize "#{size}x#{size}"
    out = @base_dir.join("logo_#{size}.png")
    png.write out.to_s
    out
  end

  def make_icon(raster_path, key)
    size = SIZES.fetch(key)
    out  = out_path("#{key}.png")
    img  = MiniMagick::Image.open(raster_path.to_s)
    img.resize "#{size}x#{size}"
    img.write out.to_s
    out
  end

  def make_maskable_icon(raster_path, key, bg:)
    size = SIZES.fetch(key)
    out  = out_path("#{key}.png")

    # sfondo tondo/squircle con margine di sicurezza
    bg_img = MiniMagick::Image.open("xc:#{bg}")
    bg_img.combine_options do |c|
      c.resize "#{size}x#{size}!"
    end
    # arrotonda gli angoli (squircle semplice)
    bg_img.format "png"
    mask = MiniMagick::Tool::Convert.new do |m|
      m.size "#{size}x#{size}"
      m << "xc:none"
      m.fill "white"
      radius = (size * 0.2).to_i
      m.draw "roundrectangle 0,0,#{size-1},#{size-1},#{radius},#{radius}"
      m << "png:-"
    end
    bg_img.composite(MiniMagick::Image.read(mask.call)) do |c|
      c.compose "DstIn"
    end

    # scala il logo dentro con padding ~24%
    logo = MiniMagick::Image.open(raster_path.to_s)
    inner = (size * 0.52).to_i
    logo.resize "#{inner}x#{inner}"

    final = bg_img.composite(logo) do |c|
      offset = (size - inner) / 2
      c.compose "Over"
      c.geometry "+#{offset}+#{offset}"
    end
    final.write out.to_s
    out
  end

  def make_multi_ico!
    # genera anche 48x48 per ICO
    mk = ->(px) do
      src = out_path("favicon_#{px}.png")
      img = MiniMagick::Image.open(out_path("favicon_32.png").to_s)
      img.resize "#{px}x#{px}"
      img.write src.to_s if px != 32
      src
    end
    p16 = out_path("favicon_16.png")
    p32 = out_path("favicon_32.png")
    p48 = mk.call(48)

    MiniMagick::Tool::Convert.new do |c|
      c << p16.to_s
      c << p32.to_s
      c << p48.to_s
      c << out_path("favicon.ico").to_s
    end
  end

  def generate_og!(raster_path)
    w = SIZES[:og_w]; h = SIZES[:og_h]
    out = out_path("og-image.jpg")

    # sfondo solido (o gradient semplice)
    bg = MiniMagick::Tool::Convert.new do |m|
      m.size "#{w}x#{h}"
      m << "gradient:#{@primary}-#111111"
      m << "jpg:-"
    end
    canvas = MiniMagick::Image.read(bg.call)

    # overlay banda scura semi-trasparente in basso
    overlay = MiniMagick::Tool::Convert.new do |m|
      m.size "#{w}x#{(h*0.32).to_i}"
      m << "xc:#00000088"
      m << "png:-"
    end
    band = MiniMagick::Image.read(overlay.call)
    canvas = canvas.composite(band) do |c|
      c.compose "Over"
      c.geometry "+0+#{(h*0.68).to_i}"
    end

    # logo grande a sinistra
    logo = MiniMagick::Image.open(raster_path.to_s)
    logo_w = (w*0.22).to_i
    logo.resize "#{logo_w}x#{logo_w}"
    canvas = canvas.composite(logo) do |c|
      c.compose "Over"
      c.geometry "+64+64"
    end

    # titolo (nome brand) sulla banda
    if @brand.title.present?
      draw_text!(canvas, @brand.title, x: 64, y: (h*0.78).to_i, size: 64, weight: 700)
    end

    # tagline (seo.description) se presente
    if (desc = @meta.dig("seo", "description")).present?
      draw_text!(canvas, desc, x: 64, y: (h*0.78).to_i + 80, size: 36, weight: 400, max_w: (w*0.8).to_i)
    end

    canvas.quality 85
    canvas.write out.to_s
    out
  end

  def draw_text!(image, text, x:, y:, size:, weight:, max_w: nil)
    args = []
    args << "-font" << @font_path if @font_path.present? && File.exist?(Rails.root.join("public", @font_path.delete_prefix("/")))
    args << "-pointsize" << size.to_s
    args << "-fill" << "white"
    args << "-weight" << weight.to_s

    # bounding box: crea immagine testo e composita (per evitare cut)
    caption = MiniMagick::Tool::Convert.new do |m|
      m.background "none"
      m.fill "white"
      m.pointsize size
      m.font @font_path if @font_path.present?
      if max_w
        m.size "#{max_w}x"
        m.gravity "NorthWest"
        m << "caption:#{text}"
      else
        m << "label:#{text}"
      end
      m << "png:-"
    end
    txt = MiniMagick::Image.read(caption.call)
    image.composite(txt) do |c|
      c.compose "Over"
      c.geometry "+#{x}+#{y}"
    end
  end

  def out_path(name)
    @fav_dir.join(name)
  end

  def update_meta_paths!(og_path:)
    fav  = @meta["favicon"]  ||= {}
    pwa  = @meta["pwa"]      ||= {}
    saf  = @meta["safari"]   ||= {}
    og   = @meta["opengraph"]||= {}

    fav["svg"]        ||= "/brands/#{@slug}/favicons/favicon.svg" # se la crei a mano
    fav["ico"]         = "/brands/#{@slug}/favicons/favicon.ico"
    fav["apple_touch"] = "/brands/#{@slug}/favicons/apple-touch-icon.png"

    pwa["192"]         = "/brands/#{@slug}/favicons/pwa_192.png"
    pwa["512"]         = "/brands/#{@slug}/favicons/pwa_512.png"
    pwa["maskable_512"]= "/brands/#{@slug}/favicons/maskable_512.png"

    saf["pinned_tab"] ||= "/brands/#{@slug}/favicons/safari-pinned-tab.svg" # opzionale

    og["image_url"]    = "/brands/#{@slug}/favicons/og-image.jpg"

    @brand.update!(meta: @meta)
  end
end
