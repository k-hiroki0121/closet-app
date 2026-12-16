# 本番では実行しない。`db:prepare` は DB を新規に作ったときにシードを自動実行するため、
# ガードがないと、公開リポジトリに載っているパスワードのユーザーが本番にできてしまう。
return unless Rails.env.development?

# 依存の順に並べる。新しいデータを足したら、ここに追記する。
%w[users items].each do |name|
  load Rails.root.join("db/seeds/#{name}.rb")
end
