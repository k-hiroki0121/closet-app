require "rails_helper"

RSpec.describe "新規登録", type: :request do
  let(:valid_params) do
    { user: { email_address: "new@example.com", password: "password123", password_confirmation: "password123" } }
  end

  it "登録画面を表示できる" do
    get new_registration_path
    expect(response).to have_http_status(:ok)
  end

  it "登録するとユーザーが作られ、ログイン状態になる" do
    expect { post registration_path, params: valid_params }.to change(User, :count).by(1)
    expect(response).to redirect_to(root_path)

    get root_path
    expect(response).to have_http_status(:ok)
  end

  it "パスワード(確認)が違うと登録できない" do
    params = valid_params.deep_merge(user: { password_confirmation: "different" })
    expect { post registration_path, params: params }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "すでに登録されたメールアドレスでは登録できない" do
    create_user(email_address: "new@example.com")
    expect { post registration_path, params: valid_params }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
  end
end
