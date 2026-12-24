class ItemsController < ApplicationController
  before_action :set_item, only: %i[edit update destroy retire]

  def index
    @filters = filter_params
    @show_retired = @filters[:show_retired] == "1"

    # 手放した服は、指定がなければ表示しない
    items = Current.user.items.with_wear_stats.with_attached_photo
    items = items.active unless @show_retired
    @items = items.by_category(@filters[:category])
                  .by_color(@filters[:color])
                  .in_season(@filters[:season])
                  .order(created_at: :desc)
                  .load
    @filtered = @filters.to_h.values.any?(&:present?)
  end

  def new
    @item = Current.user.items.new
  end

  def create
    @item = Current.user.items.new(item_params)

    if @item.save
      redirect_to items_path, notice: "服を登録しました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @item.update(item_params)
      redirect_to items_path, notice: "服を更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @item.destroy
      redirect_to items_path, notice: "服を削除しました", status: :see_other
    else
      # 着用記録がある服は、履歴を残すため削除できない
      redirect_to edit_item_path(@item), alert: "着用記録がある服は削除できません", status: :see_other
    end
  end

  # 手放す(削除ではない)。コーデの履歴は残る
  def retire
    @item.retire!
    redirect_to items_path, notice: "「#{@item.name}」を手放しました", status: :see_other
  end

  private

  # 他のユーザーの服は current user 経由では見つからず、404 になる
  def set_item
    @item = Current.user.items.find(params[:id])
  end

  # 絞り込み条件。文字列以外(category[]=… など)は取り除かれる
  def filter_params
    params.permit(:category, :color, :season, :show_retired)
  end

  def item_params
    permitted = params.expect(item: [ :name, :category, :subcategory, :color, :brand, :price,
                                      :purchased_on, :memo, :photo, seasons: [] ])
    # チェックボックスが送る空文字("")を取り除く
    permitted[:seasons] = permitted[:seasons].compact_blank if permitted.key?(:seasons)
    permitted
  end
end
