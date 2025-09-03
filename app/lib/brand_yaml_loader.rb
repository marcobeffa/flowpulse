# app/lib/brand_yaml_loader.rb (crea la dir app/lib se non c’è)
class BrandYamlLoader
  ROOT = Rails.root.join("config/brands")

  def self.load(slug)
    path = ROOT.join("#{slug}.yml")
    return {} unless path.exist?
    YAML.load_file(path).deep_stringify_keys
  end
end
