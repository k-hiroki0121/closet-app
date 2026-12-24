require "rails_helper"

RSpec.describe CostlyItems do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }
  let(:other_user) { User.create!(email_address: "other@example.com", password: "password123") }

  def create_item(owner = user, name:, price:)
    owner.items.create!(name: name, category: "tops", subcategory: "tshirt", color: "white", price: price)
  end

  def wear(item, times)
    times.times { |i| user.outfits.create!(worn_on: Date.new(2026, 1, 1) + (item.id * 100) + i).items << item }
  end

  def names(limit: 5)
    CostlyItems.new(user, limit: limit).call.map(&:name)
  end

  it "一度も着ていない服が先頭(価格が高い順)で、そのあとは、1回あたりの金額が高い順に並ぶ" do
    create_item(name: "安くてよく着る", price: 1_000).tap { |i| wear(i, 10) } # 1回あたり100円
    create_item(name: "高くて少ない", price: 30_000).tap { |i| wear(i, 2) }   # 1回あたり15,000円
    create_item(name: "未着用・安い", price: 2_000)
    create_item(name: "未着用・高い", price: 20_000)

    expect(names).to eq %w[未着用・高い 未着用・安い 高くて少ない 安くてよく着る]
  end

  it "価格が未登録の服は、含めない" do
    create_item(name: "価格なし", price: nil)
    create_item(name: "価格あり", price: 1_000)

    expect(names).to eq [ "価格あり" ]
  end

  it "limit で、件数を絞る" do
    3.times { |i| create_item(name: "服#{i}", price: 1_000 * (i + 1)) }

    expect(names(limit: 2)).to eq %w[服2 服1]
  end

  it "手放した服は、含めない" do
    create_item(name: "手放した服", price: 10_000).retire!

    expect(names).to be_empty
  end

  it "他のユーザーの服は、含めない" do
    create_item(other_user, name: "他人の服", price: 10_000)

    expect(names).to be_empty
  end

  it "wear_count と cost_per_wear を使える" do
    create_item(name: "服", price: 3_000).tap { |i| wear(i, 3) }

    item = CostlyItems.new(user).call.first

    expect(item.wear_count).to eq 3
    expect(item.cost_per_wear).to eq 1_000
  end
end
