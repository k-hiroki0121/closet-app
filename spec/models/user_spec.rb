require "rails_helper"

RSpec.describe User, type: :model do
  def build_user(**attrs)
    User.new({ email_address: "user@example.com", password: "password123" }.merge(attrs))
  end

  it "メールアドレスとパスワードがあれば有効" do
    expect(build_user).to be_valid
  end

  it "メールアドレスがなければ無効" do
    expect(build_user(email_address: "")).not_to be_valid
  end

  it "メールアドレスの形式が正しくなければ無効" do
    expect(build_user(email_address: "not-an-email")).not_to be_valid
  end

  it "パスワードが8文字未満なら無効" do
    expect(build_user(password: "short")).not_to be_valid
  end

  it "メールアドレスを小文字にそろえ、前後の空白を除く" do
    user = build_user(email_address: "  User@Example.COM ")
    expect(user.email_address).to eq "user@example.com"
  end

  it "大文字小文字だけが違うメールアドレスは重複として扱う" do
    build_user.save!
    expect(build_user(email_address: "USER@example.com")).not_to be_valid
  end
end
