# 開発環境のセットアップメモ

Mac(ホスト)上の Lima の VM(Ubuntu 24.04)で開発する。コードは Mac 側のフォルダ(`~/Documents/closet-app`)に置き、VM にマウントして使う。コードの編集は Mac 側、コマンドの実行は VM の中で行う。

| 項目 | バージョン |
| --- | --- |
| Lima | 2.0.3 |
| asdf | 0.17.0 |
| Ruby | 3.4.13 |
| Rails | 8.1.4.1 |
| PostgreSQL | 16 |

## 1. Lima のインスタンスを作る(Mac のターミナル)

専用のインスタンス `closet` を作る。設定ファイルは、リポジトリの外(`~/Documents/closet-lima.yaml`)に置く。マウントはプロジェクトのフォルダだけにしている。

```bash
cat > ~/Documents/closet-lima.yaml <<'EOF'
minimumLimaVersion: 2.0.0

base:
  - template://_images/ubuntu-24.04

vmType: vz
cpus: 4
memory: "6GiB"
disk: "60GiB"

mounts:
  - location: "~/Documents/closet-app"
    writable: true

containerd:
  system: false
  user: false

user:
  name: <VMのユーザー名>
  home: /home/<VMのユーザー名>

provision:
  - mode: system
    script: |
      #!/bin/bash
      set -eux
      export DEBIAN_FRONTEND=noninteractive
      apt-get update
      apt-get install -y build-essential git curl libssl-dev libyaml-dev zlib1g-dev \
        libreadline-dev libffi-dev libgmp-dev libpq-dev libvips42 postgresql postgresql-contrib
      sudo -u postgres psql -tc "SELECT 1 FROM pg_roles WHERE rolname='<VMのユーザー名>'" | grep -q 1 \
        || sudo -u postgres createuser -s <VMのユーザー名>
EOF

limactl start --name=closet ~/Documents/closet-lima.yaml
```

`provision` は VM を作るときに自動で実行される初期設定。必要なパッケージ(ビルド道具、PostgreSQL、libvips など)を入れ、PostgreSQL に VM のユーザーを管理者として作る。

## 2. VM に入って動作を確認する

```bash
limactl shell closet
ls /Users/<Macのユーザー名>/Documents/closet-app
psql postgres -c "select version();"
```

psql の結果が長くて `(END)` で止まるときは `q` を押す。次回から出ないようにするには、VM の中で次を実行する。

```bash
echo '\pset pager off' > ~/.psqlrc
```

## 3. asdf を入れる(VM の中)

asdf 0.17 は Go 製のバイナリ。GitHub のリリースから入れる。

```bash
curl -fsSL -o /tmp/asdf.tar.gz https://github.com/asdf-vm/asdf/releases/download/v0.17.0/asdf-v0.17.0-linux-arm64.tar.gz
sudo tar -xzf /tmp/asdf.tar.gz -C /usr/local/bin
asdf --version
```

shims に PATH を通す(必須)。

```bash
grep asdf ~/.bashrc || echo 'export PATH="${ASDF_DATA_DIR:-$HOME/.asdf}/shims:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

## 4. Ruby を入れる(VM の中)

```bash
asdf plugin add ruby
asdf latest ruby 3.4          # 最新の 3.4.x を確認する
asdf install ruby 3.4.13
asdf set --home ruby 3.4.13   # ~/.tool-versions に書かれる
ruby -v
```

## 5. Rails を入れる(VM の中)

```bash
gem install rails
rails -v                      # Rails 8.1.4.1
```

`rails` が見つからないときは `asdf reshim ruby` を実行する。

## 6. プロジェクトを作る(VM の中)

```bash
cd /Users/<Macのユーザー名>/Documents/closet-app
rails new . -d postgresql -c tailwind -T
bin/rails db:create
bin/dev
```

- `-d postgresql`: DB に PostgreSQL を使う
- `-c tailwind`: CSS に Tailwind を使う
- `-T`: Minitest を入れない(テストは RSpec を使う)

ブラウザで `http://localhost:3000` を開いて、Rails の初期画面が出れば完了。

## 7. RSpec を入れる(VM の中)

`rails new` で Minitest を外したので、RSpec を足す。`Gemfile` の `:development, :test` グループに `rspec-rails` を追加済み。

```bash
cd /Users/<Macのユーザー名>/Documents/closet-app
bundle install
bin/rails generate rspec:install
bundle exec rspec
```

`bundle exec rspec` が `0 examples, 0 failures` と表示されれば導入できている。

### `rails new` の結果で分かったこと

- Git はすでに初期化されている(`main` ブランチ、コミットはまだない)。
- `.gitignore` に `/config/*.key` と `/.env*` が入っている。`config/master.key` は Git に載らない。
- `.github/workflows/ci.yml` には、セキュリティスキャンと RuboCop のジョブだけがある。`-T` で Minitest を外したので、テストのジョブは無い。RSpec 用のジョブは T02 で足す。
- `config/database.yml` の `production` は、`primary`、`cache`、`queue`、`cable` の 4 つの DB を使う設定になっている。Render が用意する DB は 1 つなので、T03 で扱い方を決める。

## 技術選定の補足

### PostgreSQL を使う理由

Rails 8 の標準は SQLite だが、あえて PostgreSQL を選んだ。

- 季節を配列カラム(`text[]`)で持ち、GIN インデックスで「この季節の服」を絞り込む設計にしている。SQLite では同じ書き方ができない。
- 将来、画像の類似検索(pgvector、T30)を足す余地がある。
- 本番の Render が PostgreSQL を提供しているので、開発と本番で DB が揃う。環境の差で起きる不具合を減らせる。
- 実務でよく使われる DB で、集計クエリ(`GROUP BY` や窓関数)を、ダッシュボード(T17〜T22)の実装を通して学べる。

### Tailwind CSS を使う理由

- 見た目を HTML のクラスで直接指定できる。CSS ファイルを行き来せずに画面を作れるので、1 人開発で速い。
- スマホ向けの調整(`sm:` や `md:` などの画面幅ごとの指定)が書きやすい。T09 でスマホ対応が必要になる。
- Rails 8 では `-c tailwind` で標準的に導入できる。単体のバイナリを使うので Node.js が不要で、Node.js を入れない方針と合う。
- 注意点は、クラス名が長くなりやすいこと。繰り返し使う部品は、ビューのパーシャルにまとめる。

## 日常の操作

| やりたいこと | コマンド(Mac のターミナル) |
| --- | --- |
| VM を起動する | `limactl start closet` |
| VM に入る | `limactl shell closet` |
| VM を止める | `limactl stop closet` |
| VM の一覧と状態 | `limactl list` |
| VM を作り直す(コードは消えない) | `limactl delete closet` のあと、1 の手順をやり直す |

コードはマウントした Mac 側のフォルダにあるので、VM を消しても残る。ただし `config/master.key` は Git に入れないので、パスワード管理ツールなどに控えを置いておく。

## つまずいたこと

### `ruby` が見つからない(`Command 'ruby' not found`)

asdf の shims に PATH が通っていなかった。`echo $PATH | tr ':' '\n' | grep asdf` が何も表示しなければ、PATH の設定が抜けている。3 の PATH の設定を実行して、`source ~/.bashrc` を行う。
