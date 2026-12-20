require "rails_helper"

RSpec.describe "コーデの記録", type: :request do
  include ActiveSupport::Testing::TimeHelpers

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

      expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
      expect(response).to redirect_to(new_session_path)

      outfit = create_user(email_address: "owner@example.com").outfits.create!(worn_on: Date.new(2026, 12, 17))
      expect { delete outfit_path(outfit) }.not_to change(Outfit, :count)
      expect(response).to redirect_to(new_session_path)
    end
  end

  context "ログイン済み" do
    before { sign_in(user) }

    describe "一覧(カレンダー)" do
      around { |example| travel_to(Time.zone.local(2026, 12, 17, 12, 0)) { example.run } }

      it "今月のカレンダーが表示される" do
        get outfits_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("2026年12月")
      end

      it "記録がある日は編集画面へ、ない日はその日付の記録フォームへのリンクになる" do
        outfit = user.outfits.create!(worn_on: Date.new(2026, 12, 10))
        outfit.items << shirt

        get outfits_path

        expect(response.body).to include(%(href="#{edit_outfit_path(outfit)}"))
        expect(response.body).to include(%(href="#{new_outfit_path(worn_on: '2026-12-11')}"))
        expect(response.body).not_to include(%(href="#{new_outfit_path(worn_on: '2026-12-10')}"))
      end

      it "コーデに含まれる服の写真が、その日のマスに出る" do
        shirt.photo.attach(io: File.open(Rails.root.join("spec/fixtures/files/sample.png")), filename: "sample.png", content_type: "image/png")
        user.outfits.create!(worn_on: Date.new(2026, 12, 10)).items << shirt

        get outfits_path

        expect(response.body).to include('alt="白Tシャツ"')
      end

      it "他のユーザーのコーデは出ない" do
        others_outfit = other_user.outfits.create!(worn_on: Date.new(2026, 12, 10))
        others_outfit.items << others_item

        get outfits_path

        expect(response.body).not_to include(edit_outfit_path(others_outfit))
        expect(response.body).to include(%(href="#{new_outfit_path(worn_on: '2026-12-10')}"))
      end

      it "月を指定して、前の月や次の月を表示できる" do
        november = user.outfits.create!(worn_on: Date.new(2026, 11, 20))
        november.items << shirt

        get outfits_path, params: { month: "2026-11" }

        expect(response.body).to include("2026年11月")
        expect(response.body).to include(edit_outfit_path(november))
      end

      it "表示中の月以外のコーデは、リンクにならない" do
        november = user.outfits.create!(worn_on: Date.new(2026, 11, 20))
        november.items << shirt

        get outfits_path

        expect(response.body).not_to include(edit_outfit_path(november))
      end

      it "前の月・次の月・今月へのリンクがある" do
        get outfits_path, params: { month: "2026-11" }

        expect(response.body).to include("month=2026-10", "month=2026-12")
        expect(response.body).to include("今月")
      end

      it "今月を表示しているときは、今月リンクを出さない" do
        get outfits_path

        expect(response.body).not_to include(">今月<")
      end

      it "不正な月の指定は、今月にもどる" do
        get outfits_path, params: { month: "abc" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("2026年12月")
      end
    end

    describe "前回のコーデをコピー" do
      around { |example| travel_to(Time.zone.local(2026, 12, 20, 12, 0)) { example.run } }

      def record(owner, date, items, memo: nil)
        owner.outfits.create!(worn_on: date, items: items, memo: memo)
      end

      it "直近のコーデの服が、今日のコーデとして記録される(メモはコピーしない)" do
        record(user, "2026-12-10", [ shirt ])
        record(user, "2026-12-18", [ shirt, denim ], memo: "雨だった")

        expect { post copy_last_outfits_path }.to change(user.outfits, :count).by(1)

        copied = user.outfits.find_by!(worn_on: Date.new(2026, 12, 20))
        expect(copied.items).to contain_exactly(shirt, denim)
        expect(copied.memo).to be_blank
        expect(response).to redirect_to(outfits_path)
        expect(flash[:notice]).to include("12月18日")
      end

      it "手放した服は、コピーしない" do
        record(user, "2026-12-18", [ shirt, denim ])
        denim.update!(status: :retired)

        post copy_last_outfits_path

        expect(user.outfits.find_by!(worn_on: Date.new(2026, 12, 20)).items).to contain_exactly(shirt)
      end

      it "前回の服がすべて手放した服なら、記録せず、メッセージを出す" do
        record(user, "2026-12-18", [ shirt ])
        shirt.update!(status: :retired)

        expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
        expect(response).to redirect_to(outfits_path)
        expect(flash[:alert]).to be_present
      end

      it "前回のコーデがなければ、記録せず、メッセージを出す" do
        expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
        expect(response).to redirect_to(outfits_path)
        expect(flash[:alert]).to be_present
      end

      it "今日すでに記録があれば、その編集画面に移動する" do
        record(user, "2026-12-18", [ shirt ])
        today = record(user, "2026-12-20", [ denim ])

        expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
        expect(response).to redirect_to(edit_outfit_path(today))
      end

      it "今日より後の日付のコーデは、コピー元にしない" do
        record(user, "2026-12-25", [ shirt ])

        expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
        expect(flash[:alert]).to be_present
      end

      it "他のユーザーのコーデは、コピー元にしない" do
        record(other_user, "2026-12-18", [ others_item ])

        expect { post copy_last_outfits_path }.not_to change(Outfit, :count)
        expect(flash[:alert]).to be_present
      end

      it "一覧にボタンが出る" do
        get outfits_path
        expect(response.body).to include("前回と同じコーデで、今日を記録")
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

    describe "削除" do
      let!(:outfit) do
        user.outfits.create!(worn_on: Date.new(2026, 12, 17), memo: "消すコーデ").tap { |o| o.items << [ shirt, denim ] }
      end

      it "コーデが削除され、一覧に移動する(服は残る)" do
        items_before = Item.count

        expect { delete outfit_path(outfit) }
          .to change(Outfit, :count).by(-1)
          .and change(OutfitItem, :count).by(-2)

        expect(Item.count).to eq items_before
        expect(response).to redirect_to(outfits_path)
        expect(response).to have_http_status(:see_other)
        expect(flash[:notice]).to eq "コーデを削除しました"
      end

      it "削除したあと、同じ日に、あらためて記録できる" do
        delete outfit_path(outfit)

        post outfits_path, params: outfit_params(worn_on: "2026-12-17", item_ids: [ shirt.id ])
        expect(user.outfits.find_by(worn_on: Date.new(2026, 12, 17)).items).to contain_exactly(shirt)
      end

      it "編集画面に、削除ボタンがある" do
        get edit_outfit_path(outfit)
        expect(response.body).to include("このコーデを削除")
      end

      it "他のユーザーのコーデは、削除できない(404)" do
        others_outfit = other_user.outfits.create!(worn_on: Date.new(2026, 12, 17))

        expect { delete outfit_path(others_outfit) }.not_to change(Outfit, :count)
        expect(response).to have_http_status(:not_found)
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
