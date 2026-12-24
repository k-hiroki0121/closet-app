class Item < ApplicationRecord
  include Garment

  belongs_to :user
  # 着用記録のある服は削除できない
  has_many :outfit_items, dependent: :restrict_with_error
  has_many :outfits, through: :outfit_items

  enum :status, { active: "active", retired: "retired" }, validate: true

  # 手放す。コーデの着用履歴は残る
  def retire!
    return if retired?

    update!(status: :retired, retired_on: Date.current)
  end

  # 着用回数(wear_count)と最終着用日(last_worn_on)を求める
  scope :with_wear_stats, lambda {
    left_joins(:outfits)
      .select("items.*", "COUNT(outfits.id) AS wear_count", "MAX(outfits.worn_on) AS last_worn_on")
      .group("items.id")
  }

  # 1回あたりの金額(円)。価格が未登録、または一度も着ていないときは nil
  def cost_per_wear
    return if price.nil? || wear_count.zero?

    (price.to_f / wear_count).round
  end

  # 絞り込み用。条件が空(nil / "")のときは、絞り込まずに全件を返す
  scope :by_category, ->(category) { where(category: category) if category.present? }
  scope :by_color, ->(color) { where(color: color) if color.present? }
  scope :in_season, ->(season) { where("seasons && ARRAY[?]::text[]", season) if season.present? }
end
