module AuthenticationHelpers
  def create_user(email_address: "user@example.com", password: "password123")
    User.create!(email_address: email_address, password: password)
  end

  # ログイン画面と同じ POST で、セッションを作る
  def sign_in(user, password: "password123")
    post session_path, params: { email_address: user.email_address, password: password }
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelpers, type: :request
end
