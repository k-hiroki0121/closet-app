class CreateItems < ActiveRecord::Migration[8.1]
  def change
    create_table :items do |t|
      t.references :user, null: false, foreign_key: true
      t.string  :name
      t.string  :category,    null: false
      t.string  :subcategory, null: false
      t.string  :color,       null: false
      t.text    :seasons,     array: true, null: false, default: []
      t.string  :brand
      t.integer :price
      t.date    :purchased_on
      t.string  :status,      null: false, default: "active"
      t.date    :retired_on
      t.text    :memo
      t.timestamps
    end

    add_index :items, [ :user_id, :status ]
    add_index :items, [ :user_id, :category ]
    add_index :items, :seasons, using: :gin
  end
end
