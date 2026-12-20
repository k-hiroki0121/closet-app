require "rails_helper"

# 他のユーザーの服は、URL を直接打っても見られず、変更もできない(存在しないのと同じ 404 になる)
RSpec.describe "服へのアクセス制限", type: :request do
  let(:user) { create_user }
  let(:other_user) { create_user(email_address: "other@example.com") }
  let!(:others_item) do
    other_user.items.create!(name: "他人の服", category: "tops", subcategory: "tshirt", color: "white")
  end

  def valid_params(**overrides)
    { item: { name: "乗っ取り", category: "tops", subcategory: "tshirt", color: "black" }.merge(overrides) }
  end

  context "未ログイン" do
    it "どの操作もログイン画面に移動し、データは変わらない" do
      get items_path
      expect(response).to redirect_to(new_session_path)

      get new_item_path
      expect(response).to redirect_to(new_session_path)

      get edit_item_path(others_item)
      expect(response).to redirect_to(new_session_path)

      expect { post items_path, params: valid_params }.not_to change(Item, :count)
      expect(response).to redirect_to(new_session_path)

      patch item_path(others_item), params: valid_params
      expect(response).to redirect_to(new_session_path)
      expect(others_item.reload.name).to eq "他人の服"

      expect { delete item_path(others_item) }.not_to change(Item, :count)
      expect(response).to redirect_to(new_session_path)

      post retire_item_path(others_item)
      expect(response).to redirect_to(new_session_path)
      expect(others_item.reload).to be_active
    end
  end

  context "他のユーザーの服" do
    before { sign_in(user) }

    it "編集画面を開けない(404)" do
      get edit_item_path(others_item)
      expect(response).to have_http_status(:not_found)
    end

    it "更新できない(404)" do
      patch item_path(others_item), params: valid_params

      expect(response).to have_http_status(:not_found)
      expect(others_item.reload.name).to eq "他人の服"
    end

    it "削除できない(404)" do
      expect { delete item_path(others_item) }.not_to change(Item, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "手放せない(404)" do
      post retire_item_path(others_item)

      expect(response).to have_http_status(:not_found)
      expect(others_item.reload).to be_active
    end

    it "存在しないIDと同じ応答になる(服があるかどうかを、外から区別できない)" do
      get edit_item_path(others_item)
      other_status = response.status

      get edit_item_path(id: 0)
      expect(response.status).to eq other_status
    end

    it "一覧に出ない" do
      get items_path
      expect(response.body).not_to include("他人の服")
    end
  end

  context "登録時に持ち主を偽装しようとする" do
    before { sign_in(user) }

    it "user_id を送っても、自分の服として登録される" do
      post items_path, params: valid_params.deep_merge(item: { user_id: other_user.id })

      expect(Item.find_by(name: "乗っ取り").user).to eq user
      expect(other_user.items.where(name: "乗っ取り")).to be_empty
    end
  end

  context "更新時に持ち主を変えようとする" do
    before { sign_in(user) }

    it "user_id を送っても、持ち主は変わらない" do
      mine = user.items.create!(name: "自分の服", category: "tops", subcategory: "tshirt", color: "white")

      patch item_path(mine), params: { item: { name: "改名", user_id: other_user.id } }

      expect(mine.reload).to have_attributes(name: "改名", user_id: user.id)
    end
  end
end
