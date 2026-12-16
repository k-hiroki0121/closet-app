require "rails_helper"

RSpec.describe "ログイン・ログアウト", type: :request do
  let!(:user) { create_user }

  it "ログイン画面を表示できる" do
    get new_session_path
    expect(response).to have_http_status(:ok)
  end

  it "正しいメールアドレスとパスワードでログインできる" do
    post session_path, params: { email_address: user.email_address, password: "password123" }
    expect(response).to redirect_to(root_path)
    expect(user.sessions.count).to eq 1
  end

  it "パスワードが違うとログインできない" do
    post session_path, params: { email_address: user.email_address, password: "wrong-password" }
    expect(response).to redirect_to(new_session_path)
    expect(user.sessions.count).to eq 0
  end

  it "ログアウトするとセッションが消え、トップページに入れなくなる" do
    sign_in(user)
    delete session_path
    expect(response).to redirect_to(new_session_path)
    expect(user.sessions.count).to eq 0

    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "ログイン前に開こうとしたページへ、ログイン後に戻る" do
    get root_path
    post session_path, params: { email_address: user.email_address, password: "password123" }
    expect(response).to redirect_to("http://www.example.com/")
  end
end
