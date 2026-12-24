class UnwornItemsController < ApplicationController
  def index
    @days = parse_days(params[:days])
    finder = UnwornItems.new(Current.user, days: @days)
    @season = finder.season
    @items = finder.call.to_a
  end

  private

  # 選べる日数以外(空・文字・配列など)は、既定の日数にする
  def parse_days(value)
    days = value.to_s.to_i
    UnwornItems::DAYS_OPTIONS.include?(days) ? days : UnwornItems::DEFAULT_DAYS
  end
end
