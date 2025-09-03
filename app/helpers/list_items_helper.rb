# app/helpers/list_items_helper.rb
module ListItemsHelper
  # Etichetta leggibile per ogni type_item
  def type_item_label(list_item)
    mapping = {
      "brand"          => "Brand",
      "project"        => "Progetto",
      "role"           => "Ruolo",
      "role_cycle"     => "Ciclo di Ruolo",
      "step"           => "Step",
      "servizi_eventi" => "Servizi & Eventi",
      "prodotti"       => "Prodotti",
      "sheets"         => "Schede",
      "itemsheets"     => "ItemSchede",
      "questionaire"   => "Questionario",
      "question"       => "Domanda",
      "answer"         => "Risposta",
      "course"         => "Corso",
      "chapter"        => "Capitolo",
      "content"        => "Contenuto",
       "link"           => "Link"
    }
   mapping.fetch(list_item.type_item, list_item.type_item.to_s.titleize)
  end

  # Classi Tailwind per badge (bg + text)
  def type_item_color_classes(list_item)
    case list_item.type_item
    when "brand"          then [ "bg-indigo-100",   "text-indigo-800" ]
    when "project"        then [ "bg-emerald-100",  "text-emerald-800" ]
    when "role"           then [ "bg-amber-100",    "text-amber-800" ]
    when "role_cycle"     then [ "bg-sky-100",      "text-sky-800" ]
    when "step"           then [ "bg-pink-100",     "text-pink-800" ]
    when "servizi_eventi" then [ "bg-fuchsia-100",  "text-fuchsia-800" ]
    when "prodotti"       then [ "bg-orange-100",   "text-orange-800" ]
    when "sheets"         then [ "bg-violet-100",   "text-violet-800" ]
    when "itemsheets"     then [ "bg-lime-100",     "text-lime-800" ]
    when "questionaire"   then [ "bg-cyan-100",     "text-cyan-800" ]
    when "question"       then [ "bg-blue-100",     "text-blue-800" ]
    when "answer"         then [ "bg-green-100",    "text-green-800" ]
    when "course"         then [ "bg-rose-100",     "text-rose-800" ]
    when "chapter"        then [ "bg-teal-100",     "text-teal-800" ]
    when "content"        then [ "bg-gray-100",     "text-gray-800" ]
    when "link"           then [ "bg-yellow-100",   "text-yellow-800" ] # 👈 giallo per i link
    else                       [ "bg-stone-100",    "text-stone-800" ]
    end
  end

  # Piccole icone SVG per ogni tipo (path heroicons-like)
  def type_item_icon_svg(list_item)
    path = case list_item.type_item
    when "brand"          then "M3 7l9-4 9 4v10l-9 4-9-4V7z"                        # cubo/logo
    when "project"        then "M4 6h16M4 10h16M4 14h10M4 18h10"                    # lista
    when "role"           then "M12 14c3.866 0 7 1.79 7 4v2H5v-2c0-2.21 3.134-4 7-4zm0-2a4 4 0 110-8 4 4 0 010 8z" # utente
    when "role_cycle"     then "M12 6v6l4 2M21 12a9 9 0 11-9-9 9 9 0 019 9z"        # orologio
    when "step"           then "M4 7h16M4 12h10M4 17h6"                              # progressivo
    when "servizi_eventi" then "M5 8h14M5 12h10M5 16h8"                              # elenco servizi
    when "prodotti"       then "M3 7l9-4 9 4-9 4-9-4zm0 6l9 4 9-4"                   # scatola
    when "sheets"         then "M8 4h6l4 4v10a2 2 0 01-2 2H8a2 2 0 01-2-2V6a2 2 0 012-2z" # documento
    when "itemsheets"     then "M5 12h14M12 5v14"                                    # plus/list
    when "questionaire"   then "M9 7h6M7 11h10M9 15h6"                                # modulo
    when "question"       then "M12 18h.01M9 9a3 3 0 116 0c0 2-3 2-3 4"              # punto/interrogativo
    when "answer"         then "M5 12h14M5 16h10M5 8h10"                              # risposta/testo
    when "course"         then "M4 6h16v12H4zM8 10h8"                                  # lavagna/corso
    when "chapter"        then "M6 5h8l4 4v10H6z"                                     # capitolo
    when "content"        then "M4 6h16M4 10h12M4 14h14"
    when "link"           then "M10 13a5 5 0 007.07 0l1.42-1.42a5 5 0 00-7.07-7.07l-1.42 1.42M14 11a5 5 0 00-7.07 0l-1.42 1.42a5 5 0 007.07 7.07l1.42-1.42" # 👈 icona chain/link
    # testo
    else                      "M12 3l9 4-9 4-9-4 9-4z"
    end

    tag.svg(class: "w-3 h-3", fill: "currentColor", viewBox: "0 0 24 24", aria: { hidden: true }) do
      tag.path(d: path)
    end
  end

  # Badge completo (icona + label)
  def type_item_badge(list_item)
    bg, fg = type_item_color_classes(list_item)
    content_tag :span,
      class: "inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs font-medium #{bg} #{fg}",
      title: type_item_label(list_item) do
      type_item_icon_svg(list_item) + content_tag(:span, type_item_label(list_item))
    end
  end
  # Ritorna HTML per <select>, con le opzioni dei brand indentate ad albero
  # Ritorna HTML per <select>, con le opzioni dei brand indentate ad albero
  def brand_options_for_select(selected_id = nil, include_blank: true)
    tree = ListItem.brands.arrange(order: :position)
    options = []

    # 👇 Aggiungi l'opzione vuota/nil se richiesto
    options << [ "--- Seleziona un brand ---", nil ] if include_blank

    build_brand_options(tree, options)
    options_for_select(options, selected_id)
  end

  private

  # nodes_hash: { node => { child => {...}, ... } }
  def build_brand_options(nodes_hash, options, prefix = "")
    keys = nodes_hash.keys
    keys.each_with_index do |node, idx|
      children = nodes_hash[node]
      last     = (idx == keys.size - 1)

      connector = prefix.present? ? (last ? "└─ " : "├─ ") : ""
      label = "#{prefix}#{connector}#{node.title.presence || "Brand ##{node.id}"}"
      options << [ label, node.id ]

      child_prefix = prefix + (last ? "   " : "│  ")
      build_brand_options(children, options, child_prefix) if children.present?
    end
  end
end
