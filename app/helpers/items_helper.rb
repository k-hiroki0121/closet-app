module ItemsHelper
  def category_options
    Garment::CATEGORIES.keys.map { |category| [ t("garment.categories.#{category}"), category ] }
  end

  def subcategory_options(category)
    Garment::CATEGORIES.fetch(category, []).map do |sub|
      [ t("garment.subcategories.#{category}.#{sub}"), sub ]
    end
  end

  # カテゴリ選択に合わせて、サブカテゴリの選択肢を切り替えるために JS へ渡す
  def subcategory_options_by_category
    Garment::CATEGORIES.keys.index_with { |category| subcategory_options(category) }
  end

  def color_options
    Garment::COLORS.map { |color| [ t("garment.colors.#{color}"), color ] }
  end

  def season_options
    Garment::SEASONS.map { |season| [ t("garment.seasons.#{season}"), season ] }
  end

  def category_label(item)
    t("garment.categories.#{item.category}")
  end

  def subcategory_label(item)
    t("garment.subcategories.#{item.category}.#{item.subcategory}")
  end

  def color_label(item)
    t("garment.colors.#{item.color}")
  end

  def cost_per_wear_label(item)
    return "価格未登録" if item.price.nil?
    return "未着用" if item.wear_count.zero?

    "1回あたり #{number_with_delimiter(item.cost_per_wear)}円"
  end

  def seasons_label(item)
    item.seasons.map { |season| t("garment.seasons.#{season}") }.join("・")
  end
end
