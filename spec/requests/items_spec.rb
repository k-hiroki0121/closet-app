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

      it "他のユーザーの服は編集も更新もできない(404)" do
        others = create_item_for(other_user, name: "他人の服")

        get edit_item_path(others)
        expect(response).to have_http_status(:not_found)

        patch item_path(others), params: valid_params(name: "乗っ取り")
        expect(response).to have_http_status(:not_found)
        expect(others.reload.name).to eq "他人の服"
      end
    end

    describe "削除" do
      it "削除できる" do
        item = create_item_for(user)

        expect { delete item_path(item) }.to change(Item, :count).by(-1)
        expect(response).to redirect_to(items_path)
      end

      it "他のユーザーの服は削除できない(404)" do
        others = create_item_for(other_user)

        expect { delete item_path(others) }.not_to change(Item, :count)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
