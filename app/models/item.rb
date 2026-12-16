class Item < ApplicationRecord
  include Garment

  belongs_to :user

  enum :status, { active: "active", retired: "retired" }, validate: true

  # 絞り込み用。条件が空(nil / "")のときは、絞り込まずに全件を返す
  scope :by_category, ->(category) { where(category: category) if category.present? }
  scope :by_color, ->(color) { where(color: color) if color.present? }
  scope :in_season, ->(season) { where("seasons && ARRAY[?]::text[]", season) if season.present? }
end
