module UnwornItemsHelper
  # 「最終着用: 12月1日(19日前)」/「着用記録なし」
  def last_worn_label(item)
    return "着用記録なし" if item.last_worn_on.nil?

    days_ago = (Date.current - item.last_worn_on).to_i
    "最終着用: #{l(item.last_worn_on, format: "%-m月%-d日")}(#{days_ago}日前)"
  end
end
