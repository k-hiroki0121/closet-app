require "rails_helper"

RSpec.describe Outfit, type: :model do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }
  let(:other_user) { User.create!(email_address: "other@example.com", password: "password123") }

  def create_item(owner = user, name: "白Tシャツ")
    owner.items.create!(name: name, category: "tops", subcategory: "tshirt", color: "white")
  end

  describe "検証" do
    it "着た日があれば有効" do
      expect(user.outfits.new(worn_on: Date.new(2026, 12, 1))).to be_valid
    end

    it "着た日が空だと無効" do
      expect(user.outfits.new(worn_on: nil)).not_to be_valid
    end

    it "同じユーザーが同じ日に、2つ記録することはできない(1日1コーデ)" do
      user.outfits.create!(worn_on: Date.new(2026, 12, 1))

      expect(user.outfits.new(worn_on: Date.new(2026, 12, 1))).not_to be_valid
    end

    it "別の日なら記録できる" do
      user.outfits.create!(worn_on: Date.new(2026, 12, 1))

      expect(user.outfits.new(worn_on: Date.new(2026, 12, 2))).to be_valid
    end

    it "別のユーザーなら、同じ日でも記録できる" do
      user.outfits.create!(worn_on: Date.new(2026, 12, 1))

      expect(other_user.outfits.new(worn_on: Date.new(2026, 12, 1))).to be_valid
    end

    it "画面から記録するとき(:form)は、服が1つ以上必要" do
      outfit = user.outfits.new(worn_on: Date.new(2026, 12, 1))

      expect(outfit.valid?(:form)).to be false
      expect(outfit.errors[:items]).to be_present

      outfit.items << create_item
      expect(outfit.valid?(:form)).to be true
    end

    it "バリデーションを通らなくても、DB の一意制約で二重登録を防ぐ" do
      user.outfits.create!(worn_on: Date.new(2026, 12, 1))

      expect {
        user.outfits.new(worn_on: Date.new(2026, 12, 1)).save!(validate: false)
      }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "服との関係" do
    it "複数の服を含められる" do
      shirt = create_item(name: "白T")
      denim = create_item(name: "デニム")
      outfit = user.outfits.create!(worn_on: Date.new(2026, 12, 1))

      outfit.items << [ shirt, denim ]

      expect(outfit.reload.items).to contain_exactly(shirt, denim)
    end

    it "コーデを削除しても、服は残る" do
      item = create_item
      outfit = user.outfits.create!(worn_on: Date.new(2026, 12, 1))
      outfit.items << item

      expect { outfit.destroy }.to change(OutfitItem, :count).by(-1)
      expect(Item.exists?(item.id)).to be true
    end
  end
end
