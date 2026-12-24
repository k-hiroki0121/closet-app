require "rails_helper"

RSpec.describe "服の登録・編集・削除", type: :request do
  let(:user) { create_user }
  let(:other_user) { create_user(email_address: "other@example.com") }

  def valid_params(**overrides)
    { item: { name: "白Tシャツ", category: "tops", subcategory: "tshirt", color: "white",
              seasons: [ "", "spring", "summer" ] }.merge(overrides) }
  end

  def create_item_for(owner, **attrs)
    owner.items.create!({ name: "白Tシャツ", category: "tops", subcategory: "tshirt", color: "white" }.merge(attrs))
  end

  context "未ログイン" do
    it "一覧はログイン画面に移動する" do
      get items_path
      expect(response).to redirect_to(new_session_path)
    end

    it "登録もできない" do
      expect { post items_path, params: valid_params }.not_to change(Item, :count)
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログイン済み" do
    before { sign_in(user) }

    describe "一覧" do
      it "自分の服だけが表示される" do
        create_item_for(user, name: "自分の服")
        create_item_for(other_user, name: "他人の服")

        get items_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("自分の服")
        expect(response.body).not_to include("他人の服")
      end

      it "手放した服は、既定では表示されない" do
        create_item_for(user, name: "着ている服")
        create_item_for(user, name: "古い服").retire!

        get items_path

        expect(response.body).to include("着ている服")
        expect(response.body).not_to include("古い服")
      end

      it "着用回数と、1回あたりの金額(未着用・価格未登録も)が表示される" do
        worn = create_item_for(user, name: "着た服", price: 3_000)
        user.outfits.create!(worn_on: Date.new(2026, 12, 1)).items << worn
        user.outfits.create!(worn_on: Date.new(2026, 12, 2)).items << worn
        create_item_for(user, name: "未着用の服", price: 5_000)
        create_item_for(user, name: "価格なしの服")

        get items_path

        expect(response.body).to include("着用2回・1回あたり 1,500円")
        expect(response.body).to include("着用0回・未着用")
        expect(response.body).to include("着用0回・価格未登録")
      end

      it "「手放した服も表示」を選ぶと、手放した服も出る" do
        create_item_for(user, name: "着ている服")
        create_item_for(user, name: "古い服").retire!

        get items_path(show_retired: "1")

        expect(response.body).to include("着ている服")
        expect(response.body).to include("古い服")
      end

      context "絞り込み" do
        before do
          create_item_for(user, name: "白Tシャツ", color: "white", seasons: %w[summer])
          create_item_for(user, name: "黒コート", category: "outer", subcategory: "coat", color: "black", seasons: %w[winter])
          create_item_for(other_user, name: "他人の白T", color: "white", seasons: %w[summer])
        end

        it "カテゴリで絞り込める" do
          get items_path, params: { category: "outer" }
          expect(response.body).to include("黒コート")
          expect(response.body).not_to include("白Tシャツ")
        end

        it "色で絞り込める" do
          get items_path, params: { color: "white" }
          expect(response.body).to include("白Tシャツ")
          expect(response.body).not_to include("黒コート")
        end

        it "季節で絞り込める" do
          get items_path, params: { season: "winter" }
          expect(response.body).to include("黒コート")
          expect(response.body).not_to include("白Tシャツ")
        end

        it "絞り込んでも、他のユーザーの服は出ない" do
          get items_path, params: { color: "white" }
          expect(response.body).not_to include("他人の白T")
        end

        it "該当がなければ、その旨を表示する" do
          get items_path, params: { category: "shoes" }
          expect(response.body).to include("条件に合う服がありません")
        end

        it "配列などの不正なパラメータでもエラーにならない" do
          get items_path, params: { category: [ "outer" ], color: { a: "b" } }
          expect(response).to have_http_status(:ok)
        end
      end
    end

    describe "登録" do
      it "新規登録画面が表示される" do
        get new_item_path
        expect(response).to have_http_status(:ok)
      end

      it "正しい入力なら登録され、一覧に移動する" do
        expect { post items_path, params: valid_params }.to change { user.items.count }.by(1)

        expect(response).to redirect_to(items_path)
        expect(user.items.last.seasons).to eq %w[spring summer]
      end

      it "写真つきで登録できる" do
        photo = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/sample.png"), "image/png")

        post items_path, params: valid_params(photo: photo)

        expect(user.items.last.photo).to be_attached
      end

      it "カテゴリとサブカテゴリの組み合わせが違うと登録されない" do
        expect {
          post items_path, params: valid_params(category: "tops", subcategory: "sneakers")
        }.not_to change(Item, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "名前が空だと登録されない" do
        expect { post items_path, params: valid_params(name: "") }.not_to change(Item, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    describe "編集" do
      let!(:item) { create_item_for(user) }

      it "編集画面が表示される" do
        get edit_item_path(item)
        expect(response).to have_http_status(:ok)
      end

      it "更新できる" do
        patch item_path(item), params: valid_params(name: "黒Tシャツ", color: "black")

        expect(response).to redirect_to(items_path)
        expect(item.reload).to have_attributes(name: "黒Tシャツ", color: "black")
      end

      it "不正な入力なら更新されない" do
        patch item_path(item), params: valid_params(color: "rainbow")

        expect(response).to have_http_status(:unprocessable_content)
        expect(item.reload.color).to eq "white"
      end
    end

    describe "手放す" do
      it "手放した状態になり、一覧に移動する" do
        item = create_item_for(user)

        post retire_item_path(item)

        expect(response).to redirect_to(items_path)
        expect(response).to have_http_status(:see_other)
        expect(item.reload).to be_retired
        expect(item.retired_on).to eq Date.current
      end

      it "着用記録は残り、服も削除されない" do
        item = create_item_for(user)
        outfit = user.outfits.create!(worn_on: Date.new(2026, 12, 1))
        outfit.items << item

        expect { post retire_item_path(item) }.not_to change(Item, :count)

        expect(outfit.reload.items).to contain_exactly(item)
      end

      it "編集画面に、手放すボタンが出る。手放した服には出ない" do
        item = create_item_for(user)

        get edit_item_path(item)
        expect(response.body).to include("この服を手放す")

        item.retire!
        get edit_item_path(item)
        expect(response.body).not_to include("この服を手放す")
        expect(response.body).to include("に手放しました")
      end
    end

    describe "削除" do
      it "着用記録がある服は削除できず、編集画面に戻って理由を表示する" do
        item = create_item_for(user)
        user.outfits.create!(worn_on: Date.new(2026, 12, 1)).items << item

        expect { delete item_path(item) }.not_to change(Item, :count)

        expect(response).to redirect_to(edit_item_path(item))
        follow_redirect!
        expect(response.body).to include("着用記録がある服は削除できません")
      end

      it "削除できる" do
        item = create_item_for(user)

        expect { delete item_path(item) }.to change(Item, :count).by(-1)
        expect(response).to redirect_to(items_path)
      end
    end
  end
end
