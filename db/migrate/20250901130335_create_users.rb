class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      # Identità
      t.string  :first_name
      t.string  :last_name
      t.string  :email_address, null: false
      t.string  :prefix_tel
      t.string  :tel

      # Autenticazione
      t.string  :password_digest, null: false
      t.string  :session_token, null: false

      # Brand attivo
      t.integer :active_brand_list_item_id

      # Tracking
      t.datetime :last_sign_in_at
      t.integer  :sign_in_count, default: 0, null: false
      t.boolean :admin, default: false, null: false

      t.timestamps
    end

    add_index :users, :email_address, unique: true
    add_index :users, :session_token, unique: true
    add_index :users, [ :prefix_tel, :tel ], unique: true
  end
end
