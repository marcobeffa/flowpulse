class AddMetaToListItems < ActiveRecord::Migration[8.0]
 def change
    add_column :list_items, :meta, :jsonb, default: {}, null: false
    add_index  :list_items, :meta, using: :gin
    add_reference :list_items, :user, null: true, foreign_key: true, index: true
  end
end
