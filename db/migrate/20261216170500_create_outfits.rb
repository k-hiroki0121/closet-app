class CreateOutfits < ActiveRecord::Migration[8.1]
  def change
    create_table :outfits do |t|
      t.references :user, null: false, foreign_key: true
      t.date :worn_on, null: false
      t.text :memo
      t.timestamps
    end

    # 1日1コーデ。同じ日の二重カウントを DB でも防ぐ
    add_index :outfits, [ :user_id, :worn_on ], unique: true
  end
end
