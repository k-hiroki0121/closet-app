class OutfitsController < ApplicationController
  before_action :set_outfit, only: %i[edit update]
  before_action :load_items, only: %i[new edit]

  def index
    @month = parse_month(params[:month]) || Date.current.beginning_of_month

    # 表示中の月のコーデだけを取り、日付で引けるようにする(1日1コーデなので、日付は重ならない)
    @outfits_by_date = Current.user.outfits
                              .where(worn_on: @month.beginning_of_month..@month.end_of_month)
                              .includes(items: { photo_attachment: :blob })
                              .index_by(&:worn_on)
  end

  def new
    worn_on = parse_date(params[:worn_on]) || Date.current

    # 1日1コーデなので、すでに記録がある日は、その編集画面を開く
    if (existing = Current.user.outfits.find_by(worn_on: worn_on))
      return redirect_to edit_outfit_path(existing), notice: "この日はすでに記録があるので、編集画面を開きました"
    end

    @outfit = Current.user.outfits.new(worn_on: worn_on)
  end

  def create
    @outfit = Current.user.outfits.new

    if save_outfit
      redirect_to outfits_path, notice: "コーデを記録しました"
    else
      load_items
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if save_outfit
      redirect_to outfits_path, notice: "コーデを更新しました"
    else
      load_items
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_outfit
    @outfit = Current.user.outfits.find(params[:id])
  end

  # 選べるのは、自分の、手放していない服だけ
  def load_items
    @items = Current.user.items.active.with_attached_photo.order(created_at: :desc)
  end

  # 保存済みのコーデの服を差し替える
  def save_outfit
    saved = false

    Outfit.transaction do
      @outfit.assign_attributes(outfit_params.except(:item_ids))
      @outfit.items = selected_items
      saved = @outfit.save(context: :form)
      raise ActiveRecord::Rollback unless saved
    end

    saved
  end

  def selected_items
    ids = Array(outfit_params[:item_ids]).compact_blank
    Current.user.items.active.where(id: ids)
  end

  def outfit_params
    params.expect(outfit: [ :worn_on, :memo, { item_ids: [] } ])
  end

  # 指定の文字列を、その月の1日にする。
  def parse_month(value)
    Date.strptime(value.to_s, "%Y-%m")
  rescue Date::Error
    nil
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue Date::Error
    nil
  end
end
