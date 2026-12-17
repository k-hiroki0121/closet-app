module OutfitsHelper
  WEEKDAYS = %w[日 月 火 水 木 金 土].freeze

  # カレンダーに並べる日付を、1週間(日曜〜土曜)ずつに分けて返す。
  # 月の1日を含む週の日曜日から、月末を含む週の土曜日まで。
  def calendar_weeks(month)
    first = month.beginning_of_month.beginning_of_week(:sunday)
    last = month.end_of_month.end_of_week(:sunday)
    (first..last).each_slice(7).to_a
  end

  # URL の ?month=2026-12 に使う形式
  def month_param(date)
    date.strftime("%Y-%m")
  end

  # 日曜は赤、土曜は青、それ以外は通常の色
  def weekday_color(date)
    case date.wday
    when 0 then "text-red-500"
    when 6 then "text-blue-500"
    else "text-gray-700"
    end
  end
end
