namespace :brands do
  desc "Genera favicons, PWA icons e OG image per un brand (by id o slug)"
  task :generate_assets, [ :id_or_slug ] => :environment do |_, args|
    key = args[:id_or_slug]
    abort "Usage: rake brands:generate_assets[id_or_slug]" unless key.present?

    brand = ListItem.where(type_item: "brand").find_by(id: key) ||
            ListItem.where(type_item: "brand", slug: key).first ||
            abort("Brand non trovato: #{key}")

    puts "Generazione asset per #{brand.title} (slug=#{brand.slug || brand.id})"
    BrandAssetGenerator.new(brand).call!
    puts "✓ Fatto. File in /public/brands/#{brand.slug || brand.id}/favicons"
  end
end
