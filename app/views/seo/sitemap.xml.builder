xml.instruct! :xml, version: "1.0", encoding: "UTF-8"
xml.urlset xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9" do
  xml.url do
    xml.loc root_url(host: @host)
    xml.changefreq "daily"
    xml.priority "0.9"
  end
  @projects.find_each do |p|
    xml.url do
      xml.loc project_url(p, host: @host)
      xml.changefreq "weekly"
      xml.priority "0.6"
    end
  end
end
