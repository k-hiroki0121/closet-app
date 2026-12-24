require "rails_helper"

RSpec.describe CategoryUtilization do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }
  let(:other_user) { User.create!(email_address: "other@example.com", password: "password123") }
  let(:today) { Date.new(2026, 12, 20) }

  def create_item(owner = user, name:, category: "tops", subcategory: "tshirt")
    owner.items.create!(name: name, category: category, subcategory: subcategory, color: "white")
  end

  def wear(owner, date, *items)
    owner.outfits.create!(worn_on: Date.parse(date)).tap { |outfit| outfit.items << items }
  end

  def rows(days: 90)
    CategoryUtilization.new(user, days: days, today: today).rows
  end

  it "カテゴリごとに、服の数と、直近に着た服の数を返す" do
    shirt = create_item(name: "シャツ")
    create_item(name: "着ていないシャツ")
    pants = create_item(name: "パンツ", category: "bottoms", subcategory: "denim")
    wear(user, "2026-12-10", shirt, pants)

    expect(rows.map { |r| [ r.category, r.total, r.worn ] }).to eq [ [ "tops", 2, 1 ], [ "bottoms", 1, 1 ] ]
  end

  it "割合(%)は、四捨五入する" do
    a = create_item(name: "A")
    create_item(name: "B")
    create_item(name: "C")
    wear(user, "2026-12-10", a)

    expect(rows.first.rate).to eq 33
  end

  it "同じ服を何度着ても、1着と数える" do
    shirt = create_item(name: "シャツ")
    wear(user, "2026-12-10", shirt)
    wear(user, "2026-12-11", shirt)
    wear(user, "2026-12-12", shirt)

    expect(rows.first).to have_attributes(total: 1, worn: 1)
  end

  it "直近 days 日より前にしか着ていない服は、着た服に数えない(境界: 90日前は含まない、89日前は含む)" do
    old = create_item(name: "90日前")
    recent = create_item(name: "89日前")
    wear(user, (today - 90).to_s, old)
    wear(user, (today - 89).to_s, recent)

    expect(rows.first).to have_attributes(total: 2, worn: 1)
  end

  it "days を変えると、結果が変わる" do
    shirt = create_item(name: "シャツ")
    wear(user, (today - 45).to_s, shirt)

    expect(rows(days: 30).first.worn).to eq 0
    expect(rows(days: 60).first.worn).to eq 1
  end

  it "手放した服は、数えない" do
    create_item(name: "手放すシャツ").retire!
    create_item(name: "残すシャツ")

    expect(rows.first.total).to eq 1
  end

  it "他のユーザーの服は、数えない" do
    create_item(other_user, name: "他人のシャツ")

    expect(rows).to be_empty
  end

  it "服がなければ、空になる(全体の稼働率は0%)" do
    utilization = CategoryUtilization.new(user, today: today)

    expect(utilization.rows).to be_empty
    expect(utilization.overall).to have_attributes(total: 0, worn: 0, rate: 0)
  end

  it "全体の稼働率は、全カテゴリを合わせて計算する" do
    shirt = create_item(name: "シャツ")
    create_item(name: "パンツ", category: "bottoms", subcategory: "denim")
    wear(user, "2026-12-10", shirt)

    expect(CategoryUtilization.new(user, today: today).overall).to have_attributes(total: 2, worn: 1, rate: 50)
  end

  it "カテゴリは、定義した順に並ぶ" do
    create_item(name: "靴", category: "shoes", subcategory: "sneakers")
    create_item(name: "シャツ")
    create_item(name: "コート", category: "outer", subcategory: "coat")

    expect(rows.map(&:category)).to eq %w[tops outer shoes]
  end
end
