# 手持ちの服(Item)と検討中の服(Candidate)に共通する、列の選択肢と検証。
module Garment
  extend ActiveSupport::Concern

  CATEGORIES = {
    "tops"      => %w[tshirt shirt polo knit vest hoodie sweat cardigan jersey tank other],
    "bottoms"   => %w[denim slacks chino cargo sweatpants skirt shorts other],
    "outer"     => %w[tailored denim_jacket riders blouson nylon down chester trench coat other],
    "onepiece"  => %w[dress allinone other],
    "shoes"     => %w[sneakers slipon boots dress loafers moccasin pumps sandals other],
    "bag"       => %w[tote backpack shoulder handbag boston body clutch business other],
    "accessory" => %w[hat scarf belt necklace ring bracelet pierce earring watch glasses socks other]
  }.freeze
  COLORS  = %w[white black gray navy blue red pink green beige brown yellow purple orange silver gold other].freeze
  SEASONS = %w[spring summer autumn winter].freeze

  # 日付から、その日の季節を決める(春=3〜5月、夏=6〜8月、秋=9〜11月、冬=12〜2月)
  def self.season_of(date)
    case date.month
    when 3..5 then "spring"
    when 6..8 then "summer"
    when 9..11 then "autumn"
    else "winter"
    end
  end

  included do
    has_one_attached :photo do |attachable|
      attachable.variant :thumb, resize_to_limit: [ 400, 400 ]
    end

    validates :name, presence: true
    validates :category, inclusion: { in: CATEGORIES.keys }
    validates :color,    inclusion: { in: COLORS }
    validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
    validate :subcategory_matches_category
    validate :seasons_are_known
  end

  private

  def subcategory_matches_category
    return if CATEGORIES.fetch(category, []).include?(subcategory)

    errors.add(:subcategory, :inclusion)
  end

  def seasons_are_known
    errors.add(:seasons, :inclusion) unless (seasons - SEASONS).empty?
  end
end
