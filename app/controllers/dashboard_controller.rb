class DashboardController < ApplicationController
  def show
    user = Current.user

    @active_count = user.items.active.count

    unworn = UnwornItems.new(user)
    @season = unworn.season
    @unworn_days = UnwornItems::DEFAULT_DAYS
    @unworn_items = unworn.call.to_a

    @utilization = CategoryUtilization.new(user)
    @costly_items = CostlyItems.new(user).call
  end
end
