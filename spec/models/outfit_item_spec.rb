require "rails_helper"

RSpec.describe OutfitItem, type: :model do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }
  let(:other_user) { User.create!(email_address: "other@example.com", password: "password123") }
  let(:item) { user.items.create!(name: "白Tシャツ", category: "tops", subcategory: "tshirt", color: "white") }
  let(:outfit) { user.outfits.create!(worn_on: Date.new(2026, 12, 1)) }

  it "自分の服なら、コーデに入れられる" do
    expect(OutfitItem.new(outfit: outfit, item: item)).to be_valid
  end

  it "同じ服を、同じコーデに2回入れられない" do
    OutfitItem.create!(outfit: outfit, item: item)

    expect(OutfitItem.new(outfit: outfit, item: item)).not_to be_valid
  end

  it "同じ服を、別の日のコーデには入れられる(着用回数になる)" do
    OutfitItem.create!(outfit: outfit, item: item)
    next_day = user.outfits.create!(worn_on: Date.new(2026, 12, 2))

    expect(OutfitItem.new(outfit: next_day, item: item)).to be_valid
  end

  it "他のユーザーの服は、コーデに入れられない" do
    others_item = other_user.items.create!(name: "他人の服", category: "tops", subcategory: "tshirt", color: "black")

    expect(OutfitItem.new(outfit: outfit, item: others_item)).not_to be_valid
  end
end
