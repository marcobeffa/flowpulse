# app/controllers/list_items_controller.rb
class ListItemsController < ApplicationController
  before_action :set_list_item, only: [ :show, :edit, :update, :destroy, :move, :indent ]
  before_action :verify_admin

  layout "admin_flowpulse"
  def index
    @list_item = ListItem.new
    if authenticated?
      active = ListItem.find_by(id: Current.user.active_brand_list_item_id)

      if active.slug == "flowpulse-org"
        @list_items = ListItem.brands.roots.ordered
      else
        # mostra solo il brand attivo (come prima)
        @list_items = ListItem.where(id: active.id)
      end

    end
  end

  def show
  end

  def toggle_expanded
    @list_item = ListItem.find(params[:id])
    @list_item.update!(expanded: !@list_item.expanded?)

    respond_to do |format|
      format.json { render json: { expanded: @list_item.expanded? } }
    end
  end

  def new
    @list_item =  Current.user.list_items.build
    @parent_id = params[:parent_id]

    if @parent_id.present?
      @parent_item = ListItem.find(@parent_id)
      puts "DEBUG: Parent found: #{@parent_item.title}"
    end
  end

  def create
    @list_item = Current.user.list_items.build(list_item_params)

    parent = nil
    if params[:list_item][:parent_id].present?
      parent = ListItem.find(params[:list_item][:parent_id])
    elsif params[:parent_id].present?
      parent = ListItem.find(params[:parent_id])
    end

    @list_item.parent = parent if parent.present?

    if @list_item.save
      if parent.present? && !parent.expanded?
        parent.update(expanded: true)
      end

      redirect_to list_items_path, notice: "Item creato con successo!"
    else
      @parent_id = params[:parent_id] || params[:list_item][:parent_id]
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @list_item.update(list_item_params)
      redirect_to list_items_path, notice: "Item aggiornato con successo!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def sort
    params[:item_ids].each_with_index do |id, index|
      ListItem.find(id).update(position: index + 1)
    end

    head :ok
  end

  def move
    new_position = params[:position].to_i
    new_parent_id = params[:parent_id].presence

    if new_parent_id
      new_parent = ListItem.find(new_parent_id)
      @list_item.parent = new_parent
    else
      @list_item.parent = nil
    end

    @list_item.position = new_position
    @list_item.save!

    head :ok
  rescue => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  # NUOVA AZIONE: Indent
  def indent
    target_parent_id = params[:target_parent_id]

    if target_parent_id.blank?
      render json: { error: "Target parent ID required" }, status: :unprocessable_entity
      return
    end

    target_parent = ListItem.find(target_parent_id)

    # Sposta l'elemento sotto il nuovo parent
    @list_item.parent = target_parent

    # Mettilo in ultima posizione tra i children del nuovo parent
    max_position = target_parent.children.maximum(:position) || 0
    @list_item.position = max_position + 1

    @list_item.save!

    # Espandi il parent se non è già espanso
    unless target_parent.expanded?
      target_parent.update!(expanded: true)
    end

    head :ok

  rescue ActiveRecord::RecordNotFound
    render json: { error: "Target parent not found" }, status: :not_found
  rescue => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def outdent
    current_parent = @list_item.parent

    if current_parent
      @list_item.parent = current_parent.parent
      @list_item.position = current_parent.position + 1

      if current_parent.parent
        current_parent.parent.children.where("position > ?", current_parent.position).update_all("position = position + 1")
      else
        ListItem.roots.where("position > ?", current_parent.position).update_all("position = position + 1")
      end

      @list_item.save!
    end

    redirect_to list_items_path
  rescue => e
    redirect_to list_items_path, alert: "Errore durante l'outdentazione: #{e.message}"
  end

  def destroy
    old_parent = @list_item.parent
    old_position = @list_item.position || 0
    children = @list_item.children.to_a

    children.each_with_index do |child, index|
      new_position = old_position + index + 1

      if old_parent
        child.update!(parent: old_parent, position: new_position)
      else
        child.update!(parent: nil, position: new_position)
      end
    end

    siblings_to_update = if old_parent
      old_parent.children.where("position > ?", old_position + children.length)
    else
      ListItem.roots.where("position > ?", old_position + children.length)
    end

    siblings_to_update.each do |sibling|
      sibling.update_column(:position, sibling.position + children.length)
    end

    @list_item.destroy!

    respond_to do |format|
      format.html { redirect_to list_items_url, notice: "Elemento eliminato. I sotto-elementi sono stati spostati al livello superiore." }
      format.json { head :no_content }
    end
  end

  def export_yaml
    @list_item = ListItem.friendly.find(params[:id])

    yaml_data = generate_yaml_structure(@list_item)

    respond_to do |format|
      format.yaml do
        send_data yaml_data.to_yaml,
                  filename: "#{@list_item.slug || @list_item.id}.yml",
                  type: "application/x-yaml"
      end
      format.html { redirect_to @list_item, notice: "Esportazione completata" }
    end
  end

  private

  def generate_yaml_structure(item)
    structure = {
      "slug" => item.slug,
      "title" => item.title,
      "content" => item.content,
      "position" => item.position,
      "text_color" => item.text_color,
      "background_color" => item.background_color,
      "expanded" => item.expanded,
      "is_link" => item.is_link?,
      "linked_item_slug" => item.is_link? ? item.linked_item&.slug : nil
    }

    if item.has_children?
      structure["children"] = item.children
                                 .order(Arel.sql("COALESCE(position, 0) ASC, id ASC"))
                                 .map { |child| generate_yaml_structure(child) }
    end

    structure
  end

  def set_list_item
     @list_item = ListItem.friendly.find(params[:id])
  end

  def list_item_params
    params.require(:list_item).permit(:title, :content, :parent_id, :position, :expanded, :link_item_id, :link, :slug, :text_color, :background_color, :type_item)
  end

  def reorder_positions
    ListItem.roots.order(:position, :id).each_with_index do |item, index|
      item.update_column(:position, index + 1)
    end

    ListItem.all.group_by(&:parent_id).each do |parent_id, siblings|
      next if parent_id.nil?

      siblings.sort_by { |item| [ item.position || 0, item.id ] }.each_with_index do |item, index|
        item.update_column(:position, index + 1)
      end
    end
  end
 def verify_admin
    return if Current.user&.admin?

   redirect_to root_path, alert: "Non autorizzato."
  end
end
