module ApplicationHelper
  require "redcarpet"

  def markdown(text)
    renderer = Redcarpet::Render::HTML.new(
      filter_html: true,
      hard_wrap: true
    )
    options = {
      autolink: true,
      tables: true,
      fenced_code_blocks: true,
      strikethrough: true,
      underline: true
    }
    markdown = Redcarpet::Markdown.new(renderer, options)
    raw markdown.render(text || "")
  end
end
