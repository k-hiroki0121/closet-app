require "rails_helper"

RSpec.describe Item, type: :model do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }

  def build_item(**attrs)
    user.items.new({
      name: "白Tシャツ", category: "tops", subcategory: "tshirt", color: "white",
      seasons: %w[spring summer]
    }.merge(attrs))
  end

  describe "検証" do
    it "必須の項目がそろっていれば有効" do
      expect(build_item).to be_valid
    end

    it "名前が空だと無効" do
      expect(build_item(name: "")).not_to be_valid
    end

    it "カテゴリが一覧にないと無効" do
      expect(build_item(category: "unknown")).not_to be_valid
    end

    it "サブカテゴリがカテゴリに合っていないと無効" do
      item = build_item(category: "tops", subcategory: "pants")
      expect(item).not_to be_valid
      expect(item.errors).to include(:subcategory)
    end

    it "アクセサリーのサブカテゴリにネックレス・リング・ブレスレット・ピアス・イヤリングを選べる" do
      %w[necklace ring bracelet pierce earring].each do |sub|
        expect(build_item(category: "accessory", subcategory: sub)).to be_valid
      end
    end

    it "どのカテゴリにも「その他」のサブカテゴリがある" do
      Garment::CATEGORIES.each_key do |category|
        expect(build_item(category: category, subcategory: "other")).to be_valid
      end
    end

    it "色が一覧にないと無効" do
      expect(build_item(color: "rainbow")).not_to be_valid
    end

    it "知らない季節が含まれると無効" do
      expect(build_item(seasons: %w[summer monsoon])).not_to be_valid
    end

    it "季節は空でもよい" do
      expect(build_item(seasons: [])).to be_valid
    end

    it "金額は0以上の整数だけ" do
      expect(build_item(price: 3_980)).to be_valid
      expect(build_item(price: nil)).to be_valid
      expect(build_item(price: -1)).not_to be_valid
      expect(build_item(price: 10.5)).not_to be_valid
    end

    it "ステータスは active か retired だけ" do
      expect(build_item(status: "lost")).not_to be_valid
    end

    it "ユーザーがいないと無効" do
      expect(Item.new(category: "tops", subcategory: "tshirt", color: "white")).not_to be_valid
    end
  end

  describe "初期値" do
    it "ステータスは active、季節は空の配列" do
      item = user.items.new
      expect(item).to be_active
      expect(item.seasons).to eq []
    end
  end

  describe "写真" do
    it "1枚添付でき、一覧用のサムネイルを作れる" do
      item = build_item
      item.photo.attach(io: File.open(Rails.root.join("spec/fixtures/files/sample.png")), filename: "sample.png", content_type: "image/png")
      item.save!

      expect(item.photo).to be_attached
      expect(item.photo.variant(:thumb).processed).to be_present
    end

    it "写真がなくても登録できる" do
      expect(build_item).to be_valid
    end
  end

  describe "絞り込み" do
    let!(:white_tops) { build_item(name: "白T", seasons: %w[summer]).tap(&:save!) }
    let!(:black_coat) do
      build_item(name: "黒コート", category: "outer", subcategory: "coat", color: "black", seasons: %w[winter]).tap(&:save!)
    end
    let!(:white_denim) do
      build_item(name: "白デニム", category: "bottoms", subcategory: "denim", color: "white", seasons: Garment::SEASONS).tap(&:save!)
    end

    it ".by_category は指定したカテゴリだけを返す" do
      expect(Item.by_category("outer")).to contain_exactly(black_coat)
    end

    it ".by_color は指定した色だけを返す" do
      expect(Item.by_color("white")).to contain_exactly(white_tops, white_denim)
    end

    it ".in_season は指定した季節を含む服だけを返す" do
      expect(Item.in_season("summer")).to contain_exactly(white_tops, white_denim)
      expect(Item.in_season("winter")).to contain_exactly(black_coat, white_denim)
    end

    it "条件が空なら絞り込まず全件を返す" do
      expect(Item.by_category(nil).by_color("").in_season(nil)).to contain_exactly(white_tops, black_coat, white_denim)
    end

    it "条件は組み合わせられる" do
      expect(Item.by_color("white").in_season("winter")).to contain_exactly(white_denim)
    end
  end

  describe ".with_wear_stats" do
    let!(:often) { build_item(name: "よく着る服").tap(&:save!) }
    let!(:once) { build_item(name: "1回だけの服").tap(&:save!) }
    let!(:never) { build_item(name: "着ていない服").tap(&:save!) }

    def wear(date, *items)
      user.outfits.create!(worn_on: Date.parse(date)).tap { |outfit| outfit.items << items }
    end

    before do
      wear("2026-12-01", often)
      wear("2026-12-10", often, once)
      wear("2026-12-05", often)
    end

    it "服ごとの着用回数を返す" do
      stats = Item.with_wear_stats.index_by(&:name)

      expect(stats["よく着る服"].wear_count).to eq 3
      expect(stats["1回だけの服"].wear_count).to eq 1
    end

    it "服ごとの最終着用日を返す(記録の順番に関係なく、いちばん新しい日)" do
      stats = Item.with_wear_stats.index_by(&:name)

      expect(stats["よく着る服"].last_worn_on).to eq Date.new(2026, 12, 10)
      expect(stats["1回だけの服"].last_worn_on).to eq Date.new(2026, 12, 10)
    end

    it "着ていない服も含まれ、回数は0、最終着用日は nil になる" do
      stats = Item.with_wear_stats.index_by(&:name)

      expect(stats["着ていない服"].wear_count).to eq 0
      expect(stats["着ていない服"].last_worn_on).to be_nil
    end

    it "服の数だけ行が返る(コーデが複数あっても、重複しない)" do
      expect(Item.with_wear_stats.to_a.size).to eq 3
    end

    it "コーデを削除すると、集計に反映される" do
      user.outfits.find_by!(worn_on: Date.new(2026, 12, 10)).destroy!
      stats = Item.with_wear_stats.index_by(&:name)

      expect(stats["よく着る服"].wear_count).to eq 2
      expect(stats["よく着る服"].last_worn_on).to eq Date.new(2026, 12, 5)
      expect(stats["1回だけの服"].wear_count).to eq 0
    end

    it "手放した服も、着用の履歴は残る" do
      often.retire!

      expect(Item.with_wear_stats.find(often.id).wear_count).to eq 3
    end

    it "他のスコープと組み合わせられる" do
      once.retire!
      names = user.items.active.with_wear_stats.by_category("tops").order(:name).map(&:name)

      expect(names).to contain_exactly("よく着る服", "着ていない服")
    end

    it "他のユーザーの服の集計に、混ざらない" do
      other = User.create!(email_address: "other@example.com", password: "password123")
      others_item = other.items.create!(name: "他人の服", category: "tops", subcategory: "tshirt", color: "white")
      other.outfits.create!(worn_on: Date.new(2026, 12, 20)).items << others_item

      stats = user.items.with_wear_stats.index_by(&:name)

      expect(stats.keys).to contain_exactly("よく着る服", "1回だけの服", "着ていない服")
      expect(stats["よく着る服"].wear_count).to eq 3
    end
  end

  describe "#cost_per_wear" do
    def with_stats(item)
      Item.with_wear_stats.find(item.id)
    end

    def wear(date, item)
      user.outfits.create!(worn_on: Date.parse(date)).items << item
    end

    it "価格を着用回数で割った金額(円)を返す" do
      item = build_item(price: 3_000).tap(&:save!)
      wear("2026-12-01", item)
      wear("2026-12-02", item)
      wear("2026-12-03", item)

      expect(with_stats(item).cost_per_wear).to eq 1_000
    end

    it "割り切れないときは、四捨五入する" do
      item = build_item(price: 1_000).tap(&:save!)
      3.times { |i| wear("2026-12-0#{i + 1}", item) }

      expect(with_stats(item).cost_per_wear).to eq 333
    end

    it "一度も着ていなければ nil(0で割らない)" do
      item = build_item(price: 3_000).tap(&:save!)

      expect(with_stats(item).cost_per_wear).to be_nil
    end

    it "価格が未登録なら nil" do
      item = build_item(price: nil).tap(&:save!)
      wear("2026-12-01", item)

      expect(with_stats(item).cost_per_wear).to be_nil
    end

    it "価格が0円なら、0円" do
      item = build_item(price: 0).tap(&:save!)
      wear("2026-12-01", item)

      expect(with_stats(item).cost_per_wear).to eq 0
    end
  end

  describe "着用記録との関係" do
    it "着用記録がある服は削除できない" do
      item = build_item.tap(&:save!)
      user.outfits.create!(worn_on: Date.new(2026, 12, 1)).items << item

      expect(item.destroy).to be false
      expect(Item.exists?(item.id)).to be true
    end

    it "着用記録がない服は削除できる" do
      item = build_item.tap(&:save!)

      expect(item.destroy).to be_truthy
    end

    it "ユーザーを削除すると、着用記録も服も、まとめて削除される" do
      item = build_item.tap(&:save!)
      user.outfits.create!(worn_on: Date.new(2026, 12, 1)).items << item

      expect { user.destroy }.to change(Outfit, :count).by(-1).and change(Item, :count).by(-1)
    end
  end

  describe "ユーザーとの関係" do
    it "ユーザーを削除すると、その服も削除される" do
      build_item.save!
      expect { user.destroy }.to change(Item, :count).by(-1)
    end
  end

  describe "#retire!" do
    include ActiveSupport::Testing::TimeHelpers

    it "手放した状態にして、手放した日を記録する" do
      item = build_item.tap(&:save!)

      travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { item.retire! }

      expect(item.reload).to be_retired
      expect(item.retired_on).to eq Date.new(2026, 12, 20)
    end

    it "すでに手放している服は、手放した日を変えない" do
      item = build_item.tap(&:save!)
      travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { item.retire! }

      travel_to(Time.zone.local(2026, 12, 25, 12, 0)) { item.retire! }

      expect(item.reload.retired_on).to eq Date.new(2026, 12, 20)
    end

    it "着用記録のある服を手放しても、記録は残る" do
      item = build_item.tap(&:save!)
      outfit = user.outfits.create!(worn_on: Date.new(2026, 12, 1))
      outfit.items << item

      item.retire!

      expect(outfit.reload.items).to contain_exactly(item)
    end

    it "active スコープには、手放した服が含まれない" do
      kept = build_item(name: "残す服").tap(&:save!)
      gone = build_item(name: "手放す服").tap(&:save!)
      gone.retire!

      expect(user.items.active).to contain_exactly(kept)
      expect(user.items.retired).to contain_exactly(gone)
    end
  end
end
