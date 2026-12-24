# カテゴリごとの稼働率(手放していない服のうち、直近 days 日に着た服の割合)。
class CategoryUtilization
  DEFAULT_DAYS = 90

  Row = Data.define(:category, :total, :worn) do
    # 割合(%)。服が0着なら 0
    def rate
      total.zero? ? 0 : (worn * 100.0 / total).round
    end
  end

  def initialize(user, days: DEFAULT_DAYS, today: Date.current)
    @user = user
    @days = days
    @today = today
  end

  attr_reader :days

  # 服があるカテゴリだけを、カテゴリの定義順に返す
  def rows
    @rows ||= build_rows
  end

  # 全カテゴリを合わせた稼働率
  def overall
    Row.new(category: nil, total: rows.sum(&:total), worn: rows.sum(&:worn))
  end

  private

  def build_rows
    counts = @user.items.active.left_joins(:outfits).group(:category)
                  .pluck(:category, Arel.sql("COUNT(DISTINCT items.id)"), Arel.sql(worn_count_sql))

    counts.map { |category, total, worn| Row.new(category: category, total: total, worn: worn) }
          .sort_by { |row| Garment::CATEGORIES.keys.index(row.category) }
  end

  # 直近に着た服の数(同じ服を何度着ても、1着と数える)
  def worn_count_sql
    Item.sanitize_sql_array([ "COUNT(DISTINCT items.id) FILTER (WHERE outfits.worn_on > ?)", @today - @days ])
  end
end
