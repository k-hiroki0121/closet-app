class CreateOutfitItems < ActiveRecord::Migration[8.1]
  def change
    create_table :outfit_items do |t|
      t.references :outfit, null: false, foreign_key: true
      t.references :item,   null: false, foreign_key: true
      t.timestamps
    end

    # 同じ服を、同じコーデに2回入れない
    add_index :outfit_items, [ :outfit_id, :item_id ], unique: true
  end
end
