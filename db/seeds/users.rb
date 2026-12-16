# 開発用ユーザー
DEV_EMAIL = "dev@example.com".freeze

User.find_or_create_by!(email_address: DEV_EMAIL) do |user|
  user.password = "password123"
end

puts "ユーザー: #{DEV_EMAIL}(パスワード: password123)"
