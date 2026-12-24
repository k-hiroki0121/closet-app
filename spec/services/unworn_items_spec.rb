require "rails_helper"

RSpec.describe UnwornItems do
  let(:user) { User.create!(email_address: "owner@example.com", password: "password123") }
  let(:other_user) { User.create!(email_address: "other@example.com", password: "password123") }
  let(:today) { Date.new(2026, 12, 20) } # 冬

  def create_item(owner = user, name:, seasons: %w[winter], **attrs)
    owner.items.create!({ category: "outer", subcategory: "coat", color: "black", seasons: seasons, name: name }.merge(attrs))
  end

  def wear(owner, date, *items)
    owner.outfits.create!(worn_on: Date.parse(date)).tap { |outfit| outfit.items << items }
  end

  def names(days: 60, on: today)
    UnwornItems.new(user, days: days, today: on).call.map(&:name)
  end

  describe "着ていない期間" do
    it "最後に着てから days 日たった服は、対象になる(ちょうど60日前も含む)" do
      coat = create_item(name: "60日前のコート")
      wear(user, (today - 60).to_s, coat)

      expect(names).to eq [ "60日前のコート" ]
    end

    it "days 日たっていない服は、対象にならない(59日前)" do
      coat = create_item(name: "59日前のコート")
      wear(user, (today - 59).to_s, coat)

      expect(names).to be_empty
    end

    it "最近着た服は、対象にならない" do
      coat = create_item(name: "昨日着たコート")
      wear(user, (today - 1).to_s, coat)

      expect(names).to be_empty
    end

    it "一度も着ていない服は、対象になる" do
      create_item(name: "未着用のコート")

      expect(names).to eq [ "未着用のコート" ]
    end

    it "古い記録があっても、最近着ていれば対象にならない(最後に着た日で判定する)" do
      coat = create_item(name: "コート")
      wear(user, (today - 200).to_s, coat)
      wear(user, (today - 3).to_s, coat)

      expect(names).to be_empty
    end

    it "days を変えると、結果が変わる" do
      coat = create_item(name: "45日前のコート")
      wear(user, (today - 45).to_s, coat)

      expect(names(days: 30)).to eq [ "45日前のコート" ]
      expect(names(days: 60)).to be_empty
    end
  end

  describe "季節" do
    it "今の季節の服だけが対象になる(冬に夏服は出ない)" do
      create_item(name: "冬のコート", seasons: %w[winter])
      create_item(name: "夏のTシャツ", seasons: %w[summer])

      expect(names).to eq [ "冬のコート" ]
    end

    it "複数の季節の服は、どれかが今の季節なら対象になる" do
      create_item(name: "春冬のカーディガン", seasons: %w[spring winter])
      create_item(name: "春夏のシャツ", seasons: %w[spring summer])

      expect(names).to eq [ "春冬のカーディガン" ]
    end

    it "季節が未設定の服は、通年として、いつでも対象になる" do
      create_item(name: "通年のベルト", seasons: [])

      expect(names(on: Date.new(2026, 12, 20))).to eq [ "通年のベルト" ]
      expect(names(on: Date.new(2026, 7, 20))).to eq [ "通年のベルト" ]
    end

    it "日付が変わって季節が変わると、対象も変わる" do
      create_item(name: "冬のコート", seasons: %w[winter])
      create_item(name: "夏のTシャツ", seasons: %w[summer])

      expect(names(on: Date.new(2026, 7, 20))).to eq [ "夏のTシャツ" ]
    end

    it "判定に使った季節を返す" do
      expect(UnwornItems.new(user, today: today).season).to eq "winter"
    end
  end

  describe "対象外の服" do
    it "手放した服は、対象にならない" do
      create_item(name: "手放したコート").retire!

      expect(names).to be_empty
    end

    it "他のユーザーの服は、対象にならない" do
      create_item(other_user, name: "他人のコート")

      expect(names).to be_empty
    end
  end

  describe "並び順と集計" do
    it "着たことがない服が先頭で、そのあとは、最後に着た日が古い順に並ぶ" do
      older = create_item(name: "古い順1")
      oldest = create_item(name: "古い順0")
      create_item(name: "未着用")
      wear(user, (today - 100).to_s, older)
      wear(user, (today - 200).to_s, oldest)

      expect(names).to eq %w[未着用 古い順0 古い順1]
    end

    it "着用回数と最終着用日を持っている" do
      coat = create_item(name: "コート")
      wear(user, (today - 90).to_s, coat)
      wear(user, (today - 70).to_s, coat)

      item = UnwornItems.new(user, today: today).call.first

      expect(item.wear_count).to eq 2
      expect(item.last_worn_on).to eq today - 70
    end
  end
end
