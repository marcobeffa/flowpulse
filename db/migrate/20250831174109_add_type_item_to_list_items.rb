class AddTypeItemToListItems < ActiveRecord::Migration[8.0]
  def change
    add_column :list_items, :type_item, :integer, null: false, default: 1
  end
end
