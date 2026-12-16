# コーデに含まれる服
class OutfitItem < ApplicationRecord
  belongs_to :outfit
  belongs_to :item

  validates :item_id, uniqueness: { scope: :outfit_id }
  validate :item_belongs_to_outfit_owner

  private

  # 他人の服をコーデに入れられないようにする
  def item_belongs_to_outfit_owner
    errors.add(:item, :invalid) if item && outfit && item.user_id != outfit.user_id
  end
end
