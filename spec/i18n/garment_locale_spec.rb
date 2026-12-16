require "rails_helper"

# 分類を足したのに、日本語の表示名を書き忘れると、画面に "translation missing" が出るのを防ぐ
RSpec.describe "Garment の日本語表示名" do
  it "カテゴリ・サブカテゴリ・色・季節のすべてに表示名がある" do
    Garment::CATEGORIES.each do |category, subcategories|
      expect(I18n.exists?("garment.categories.#{category}", :ja)).to be(true), "categories.#{category}"
      subcategories.each do |sub|
        expect(I18n.exists?("garment.subcategories.#{category}.#{sub}", :ja)).to be(true), "subcategories.#{category}.#{sub}"
      end
    end
    Garment::COLORS.each { |color| expect(I18n.exists?("garment.colors.#{color}", :ja)).to be(true), "colors.#{color}" }
    Garment::SEASONS.each { |season| expect(I18n.exists?("garment.seasons.#{season}", :ja)).to be(true), "seasons.#{season}" }
  end
end
