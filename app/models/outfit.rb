# ある日に着たコーデ(着用の記録)。1日1コーデ。
class Outfit < ApplicationRecord
  belongs_to :user
  has_many :outfit_items, dependent: :destroy
  has_many :items, through: :outfit_items

  validates :worn_on, presence: true,
                      uniqueness: { scope: :user_id, message: "にはすでに記録があります" }

  # 画面から記録するときは、服を1つ以上選ぶ必要がある(save(context: :form) のときだけ有効)
  validates :items, presence: { message: "を1つ以上選んでください" }, on: :form
end
