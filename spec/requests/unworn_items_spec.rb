require "rails_helper"

RSpec.describe "着ていない服", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create_user }
  let(:other_user) { create_user(email_address: "other@example.com") }

  def create_item(owner = user, name:, seasons: %w[winter])
    owner.items.create!(name: name, category: "outer", subcategory: "coat", color: "black", seasons: seasons)
  end

  around { |example| travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { example.run } }

  context "未ログイン" do
    it "ログイン画面に移動する" do
      get unworn_items_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログイン済み" do
    before { sign_in(user) }

    it "着ていない服が表示される(未着用・最終着用日・着用回数)" do
      create_item(name: "未着用のコート")
      worn = create_item(name: "古いコート")
      user.outfits.create!(worn_on: Date.new(2026, 10, 1)).items << worn

      get unworn_items_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("未着用のコート", "着用記録なし")
      expect(response.body).to include("古いコート", "最終着用: 10月1日(80日前)", "着用1回")
    end

    it "最近着た服や、季節外の服は表示されない" do
      recent = create_item(name: "昨日のコート")
      user.outfits.create!(worn_on: Date.new(2026, 12, 19)).items << recent
      create_item(name: "夏のTシャツ", seasons: %w[summer])

      get unworn_items_path

      expect(response.body).not_to include("昨日のコート")
      expect(response.body).not_to include("夏のTシャツ")
      expect(response.body).to include("着ていない服はありません")
    end

    it "30・60・90日を切り替えられる(既定は60日)" do
      coat = create_item(name: "45日前のコート")
      user.outfits.create!(worn_on: Date.new(2026, 12, 20) - 45).items << coat

      get unworn_items_path
      expect(response.body).not_to include("45日前のコート")
      expect(response.body).to include("60日以上着ていない")

      get unworn_items_path(days: 30)
      expect(response.body).to include("45日前のコート")
      expect(response.body).to include("30日以上着ていない")
    end

    it "不正な日数は、既定の60日になる" do
      get unworn_items_path(days: "abc")
      expect(response.body).to include("60日以上着ていない")

      get unworn_items_path(days: [ "30" ])
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("60日以上着ていない")

      get unworn_items_path(days: 7)
      expect(response.body).to include("60日以上着ていない")
    end

    it "他のユーザーの服は表示されない" do
      create_item(other_user, name: "他人のコート")

      get unworn_items_path

      expect(response.body).not_to include("他人のコート")
    end

    it "手放した服は表示されない" do
      create_item(name: "手放したコート").retire!

      get unworn_items_path

      expect(response.body).not_to include("手放したコート")
    end

    it "ヘッダーに、着ていない服へのリンクがある" do
      get items_path
      expect(response.body).to include(unworn_items_path)
    end
  end
end
