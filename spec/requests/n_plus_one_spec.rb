require "rails_helper"

# 服やコーデが複数あるときに、画面ごとに N+1 クエリが出ないことを確認する。
# N+1 を検出すると、Bullet(config/environments/test.rb)が例外を出して、このテストが失敗する。
RSpec.describe "N+1クエリが出ない", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create_user }

  around { |example| travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { example.run } }

  before do
    sign_in(user)

    # 写真つき・価格つきの服を6着。4着はコーデに入れ、2着は着ていない
    items = Array.new(6) do |i|
      user.items.create!(name: "服#{i}", category: i.even? ? "tops" : "bottoms", subcategory: i.even? ? "tshirt" : "denim",
                         color: "white", seasons: %w[winter], price: 3_000 * (i + 1)).tap do |item|
        item.photo.attach(io: File.open(Rails.root.join("spec/fixtures/files/sample.png")), filename: "sample.png", content_type: "image/png")
      end
    end

    (15..19).each do |day|
      user.outfits.create!(worn_on: Date.new(2026, 12, day)).items << items.first(4)
    end
  end

  it "Bullet が有効になっている(無効だと、このテストの意味がない)" do
    expect(Bullet).to be_enable
  end

  {
    "服の一覧" => -> { items_path },
    "服の一覧(手放した服も表示)" => -> { items_path(show_retired: "1") },
    "コーデのカレンダー" => -> { outfits_path },
    "コーデの作成画面" => -> { new_outfit_path(worn_on: "2026-12-10") },
    "着ていない服" => -> { unworn_items_path },
    "ダッシュボード" => -> { dashboard_path },
    "トップページ" => -> { root_path }
  }.each do |name, path|
    it name do
      get instance_exec(&path)

      expect(response).to have_http_status(:ok)
    end
  end

  it "コーデの編集画面" do
    get edit_outfit_path(user.outfits.first)

    expect(response).to have_http_status(:ok)
  end
end
