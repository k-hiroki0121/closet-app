# コスパが悪い服。価格を登録した服を、次の順に並べて、上位 limit 着を返す。
class CostlyItems
  def initialize(user, limit: 5)
    @user = user
    @limit = limit
  end

  def call
    priced = @user.items.active.where.not(price: nil).with_wear_stats.with_attached_photo.to_a

    priced.sort_by { |item| sort_key(item) }.first(@limit)
  end

  private

  def sort_key(item)
    if item.wear_count.zero?
      [ 0, -item.price, item.name ]
    else
      [ 1, -item.cost_per_wear, item.name ]
    end
  end
end
