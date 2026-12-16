class ItemsController < ApplicationController
  before_action :set_item, only: %i[edit update destroy]

  def index
    @items = Current.user.items.with_attached_photo.order(created_at: :desc)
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
    @item.destroy
    redirect_to items_path, notice: "服を削除しました", status: :see_other
  end

  private

  # 他のユーザーの服は current user 経由では見つからず、404 になる
  def set_item
    @item = Current.user.items.find(params[:id])
  end

  def item_params
    permitted = params.expect(item: [ :name, :category, :subcategory, :color, :brand, :price,
                                      :purchased_on, :memo, :photo, seasons: [] ])
    # チェックボックスが送る空文字("")を取り除く
    permitted[:seasons] = permitted[:seasons].compact_blank if permitted.key?(:seasons)
    permitted
  end
end
