require "rails_helper"

RSpec.describe "トップページ", type: :request do
  it "未ログインならログイン画面に移動する" do
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "ログイン済みなら表示される" do
    user = create_user
    sign_in(user)
    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(user.email_address)
  end
end
