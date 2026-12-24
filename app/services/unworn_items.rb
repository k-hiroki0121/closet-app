# 「着ていない服」を探す。
class UnwornItems
  DAYS_OPTIONS = [ 30, 60, 90 ].freeze
  DEFAULT_DAYS = 60

  def initialize(user, days: DEFAULT_DAYS, today: Date.current)
    @user = user
    @days = days
    @today = today
  end

  # 判定に使う、今の季節
  def season
    Garment.season_of(@today)
  end

  # wear_count と last_worn_on を持つ Item の Relation
  def call
    @user.items.active.with_wear_stats.with_attached_photo
         .where("cardinality(items.seasons) = 0 OR items.seasons && ARRAY[?]::text[]", season)
         .having("MAX(outfits.worn_on) IS NULL OR MAX(outfits.worn_on) <= ?", @today - @days)
         .order(Arel.sql("MAX(outfits.worn_on) ASC NULLS FIRST"), :name)
  end
end
