require "rails_helper"

RSpec.describe "コーデの記録", type: :request do
  let(:user) { create_user }
  let(:other_user) { create_user(email_address: "other@example.com") }

  def create_item_for(owner, name:, **attrs)
    owner.items.create!({ name: name, category: "tops", subcategory: "tshirt", color: "white" }.merge(attrs))
  end

  let!(:shirt) { create_item_for(user, name: "白Tシャツ") }
  let!(:denim) { create_item_for(user, name: "デニム", category: "bottoms", subcategory: "denim") }
  let!(:others_item) { create_item_for(other_user, name: "他人の服") }

  def outfit_params(worn_on: "2026-12-17", item_ids: [ shirt.id, denim.id ], **extra)
    { outfit: { worn_on: worn_on, item_ids: [ "", *item_ids ], **extra } }
  end

  context "未ログイン" do
    it "どの画面もログイン画面に移動する" do
      get outfits_path
      expect(response).to redirect_to(new_session_path)

      get new_outfit_path
      expect(response).to redirect_to(new_session_path)

      expect { post outfits_path, params: outfit_params }.not_to change(Outfit, :count)
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログイン済み" do
    before { sign_in(user) }

    describe "一覧" do
      it "自分のコーデだけが、日付の新しい順に表示される" do
        user.outfits.create!(worn_on: Date.new(2026, 12, 1), memo: "古いコーデ").items << shirt
        user.outfits.create!(worn_on: Date.new(2026, 12, 10), memo: "新しいコーデ").items << denim
        other_user.outfits.create!(worn_on: Date.new(2026, 12, 5), memo: "他人のコーデ").items << others_item

        get outfits_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("古いコーデ", "新しいコーデ")
        expect(response.body).not_to include("他人のコーデ")
        expect(response.body.index("新しいコーデ")).to be < response.body.index("古いコーデ")
      end
    end

    describe "新規作成画面" do
      it "自分の服だけが、選択肢に並ぶ" do
        get new_outfit_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("白Tシャツ", "デニム")
        expect(response.body).not_to include("他人の服")
      end

      it "手放した服は、選択肢に並ばない" do
        create_item_for(user, name: "手放した服").update!(status: :retired, retired_on: Date.new(2026, 11, 1))

        get new_outfit_path

        expect(response.body).not_to include("手放した服")
      end

      it "日付を指定できる" do
        get new_outfit_path, params: { worn_on: "2026-12-25" }

        expect(response.body).to include('value="2026-12-25"')
      end

      it "すでに記録がある日なら、その編集画面に移動する" do
        existing = user.outfits.create!(worn_on: Date.new(2026, 12, 17))
        existing.items << shirt

        get new_outfit_path, params: { worn_on: "2026-12-17" }

        expect(response).to redirect_to(edit_outfit_path(existing))
      end
    end

    describe "作成" do
      it "選んだ服を含むコーデが記録され、一覧に移動する" do
        expect { post outfits_path, params: outfit_params(memo: "仕事") }.to change { user.outfits.count }.by(1)

        outfit = user.outfits.last
        expect(response).to redirect_to(outfits_path)
        expect(outfit).to have_attributes(worn_on: Date.new(2026, 12, 17), memo: "仕事")
        expect(outfit.items).to contain_exactly(shirt, denim)
      end

      it "服を1つも選ばないと記録されない" do
        expect { post outfits_path, params: outfit_params(item_ids: []) }.not_to change(Outfit, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("服を1つ以上選んでください")
      end

      it "他のユーザーの服は、選んでも含まれない" do
        post outfits_path, params: outfit_params(item_ids: [ shirt.id, others_item.id ])

        expect(user.outfits.last.items).to contain_exactly(shirt)
      end

      it "他のユーザーの服だけを選んだ場合は、記録されない" do
        expect { post outfits_path, params: outfit_params(item_ids: [ others_item.id ]) }.not_to change(Outfit, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "手放した服は、送られても含まれない" do
        retired = create_item_for(user, name: "手放した服")
        retired.update!(status: :retired, retired_on: Date.new(2026, 11, 1))

        post outfits_path, params: outfit_params(item_ids: [ shirt.id, retired.id ])

        expect(user.outfits.last.items).to contain_exactly(shirt)
      end

      it "すでに記録がある日には、重ねて記録できない" do
        user.outfits.create!(worn_on: Date.new(2026, 12, 17)).items << shirt

        expect { post outfits_path, params: outfit_params }.not_to change(Outfit, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("すでに記録があります")
      end

      it "日付が空だと記録されない" do
        expect { post outfits_path, params: outfit_params(worn_on: "") }.not_to change(Outfit, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "失敗しても、選んだ服は、選択されたまま再表示される" do
        post outfits_path, params: outfit_params(worn_on: "")

        expect(response.body).to match(/value="#{shirt.id}"\s+checked/)
      end
    end

    describe "編集と更新" do
      let!(:outfit) do
        user.outfits.create!(worn_on: Date.new(2026, 12, 17), memo: "元のメモ").tap { |o| o.items << shirt }
      end

      it "編集画面で、今の服が選択済みになっている" do
        get edit_outfit_path(outfit)

        expect(response).to have_http_status(:ok)
        expect(response.body).to match(/value="#{shirt.id}"\s+checked/)
        expect(response.body).not_to match(/value="#{denim.id}"\s+checked/)
      end

      it "服とメモを差し替えられる" do
        patch outfit_path(outfit), params: outfit_params(item_ids: [ denim.id ], memo: "新しいメモ")

        expect(response).to redirect_to(outfits_path)
        expect(outfit.reload.items).to contain_exactly(denim)
        expect(outfit.memo).to eq "新しいメモ"
      end

      it "服を1つも選ばない更新は失敗し、元の服が残る" do
        patch outfit_path(outfit), params: outfit_params(item_ids: [])

        expect(response).to have_http_status(:unprocessable_content)
        expect(outfit.reload.items).to contain_exactly(shirt)
      end

      it "日付を変えられる" do
        patch outfit_path(outfit), params: outfit_params(worn_on: "2026-12-18", item_ids: [ shirt.id ])

        expect(outfit.reload.worn_on).to eq Date.new(2026, 12, 18)
      end

      it "他のユーザーのコーデは、編集も更新もできない(404)" do
        others_outfit = other_user.outfits.create!(worn_on: Date.new(2026, 12, 17), memo: "他人のコーデ")
        others_outfit.items << others_item

        get edit_outfit_path(others_outfit)
        expect(response).to have_http_status(:not_found)

        patch outfit_path(others_outfit), params: outfit_params(item_ids: [ shirt.id ], memo: "乗っ取り")
        expect(response).to have_http_status(:not_found)
        expect(others_outfit.reload.memo).to eq "他人のコーデ"
      end
    end
  end
end
