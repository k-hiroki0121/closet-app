require "rails_helper"

RSpec.describe "共通レイアウト", type: :request do
  it "ログイン済みなら、ヘッダーにナビゲーションが出る" do
    sign_in(create_user)
    get items_path

    expect(response.body).to include("服を登録")
    expect(response.body).to include("ログアウト")
  end

  it "未ログインのログイン画面では、ナビゲーションは出ない" do
    get new_session_path

    expect(response.body).not_to include("ログアウト")
  end
end
