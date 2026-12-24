require "rails_helper"

RSpec.describe "ダッシュボード", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create_user }
  let(:other_user) { create_user(email_address: "other@example.com") }

  def create_item(owner = user, name:, category: "tops", subcategory: "tshirt", **attrs)
    owner.items.create!({ name: name, category: category, subcategory: subcategory, color: "white", seasons: %w[winter] }.merge(attrs))
  end

  around { |example| travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { example.run } }

  context "未ログイン" do
    it "ログイン画面に移動する" do
      get dashboard_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログイン済み" do
    before { sign_in(user) }

    it "服がなくても表示される" do
      get dashboard_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("まだ服が登録されていません", "価格を登録した服がありません", "着ていない服はありません")
    end

    it "指標のカードが表示される(登録数・着ていない服・稼働率)" do
      worn = create_item(name: "最近着たシャツ")
      create_item(name: "着ていないシャツ")
      create_item(name: "手放したシャツ").retire!
      user.outfits.create!(worn_on: Date.new(2026, 12, 18)).items << worn

      get dashboard_path

      expect(response.body).to include("登録している服")
      expect(response.body).to match(%r{>2<span[^>]*>着</span>}) # 登録している服(手放した服は数えない)
      expect(response.body).to include("着ていない服(冬・60日以上)")
      expect(response.body).to include("2着のうち、1着を着た")
      expect(response.body).to include(">50<")
    end

    it "着ていない服が表示される" do
      create_item(name: "着ていないシャツ")

      get dashboard_path

      expect(response.body).to include("着ていないシャツ", "着用記録なし")
    end

    it "カテゴリ別の稼働率が表示される" do
      worn = create_item(name: "シャツ")
      create_item(name: "シャツ2")
      pants = create_item(name: "パンツ", category: "bottoms", subcategory: "denim")
      user.outfits.create!(worn_on: Date.new(2026, 12, 18)).items << [ worn, pants ]

      get dashboard_path

      expect(response.body).to include("トップス", "1/2着(50%)")
      expect(response.body).to include("ボトムス", "1/1着(100%)")
    end

    it "コスパが悪い服が表示される(未着用と、1回あたりの金額)" do
      create_item(name: "未着用の高い服", price: 20_000)
      worn = create_item(name: "着ている服", price: 3_000)
      user.outfits.create!(worn_on: Date.new(2026, 12, 18)).items << worn
      user.outfits.create!(worn_on: Date.new(2026, 12, 19)).items << worn
      create_item(name: "価格なしの服")

      get dashboard_path

      expect(response.body).to include("未着用の高い服", "未着用")
      expect(response.body).to include("着ている服", "1回あたり 1,500円")

      costly_section = response.body[response.body.index("コスパが悪い服")..]
      expect(costly_section.index("未着用の高い服")).to be < costly_section.index("着ている服")
      expect(costly_section).not_to include("価格なしの服")
    end

    it "他のユーザーの服は表示されない" do
      create_item(other_user, name: "他人のシャツ", price: 10_000)

      get dashboard_path

      expect(response.body).not_to include("他人のシャツ")
    end

    it "ヘッダーとトップページに、ダッシュボードへのリンクがある" do
      get root_path

      expect(response.body).to include(dashboard_path)
    end
  end
end
