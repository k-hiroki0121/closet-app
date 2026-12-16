# ある日に着たコーデ(着用の記録)。1日1コーデ。
class Outfit < ApplicationRecord
  belongs_to :user
  has_many :outfit_items, dependent: :destroy
  has_many :items, through: :outfit_items

  validates :worn_on, presence: true, uniqueness: { scope: :user_id }
end
