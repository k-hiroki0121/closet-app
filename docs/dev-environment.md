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

プロジェクトを作ったあとは、プロジェクトの中にも `.tool-versions`(`ruby 3.4.13`)を置いてある。`rails new` が作る `.ruby-version` も、CI と Render が読むので消さない。バージョンを上げるときは、この 2 つを同時に変える。

```bash
cd /Users/<Macのユーザー名>/Documents/closet-app
asdf set ruby 3.4.13          # プロジェクトの .tool-versions に書かれる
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

## 8. VS Code から VM に接続する(Mac)

1. VS Code に拡張機能「Remote - SSH」を入れる。
2. `~/.ssh/config` の**先頭**に、Lima が作る SSH 設定の読み込みを足す。Lima はポート番号を変えることがあるので、設定の中身は書き写さず `Include` で読み込む。

```
Include ~/.lima/closet/ssh.config
```

3. `ssh lima-closet echo ok` で `ok` と出ることを確認する。
4. VS Code で「Remote-SSH: Connect to Host...」から `lima-closet` を選び、`/Users/<Macのユーザー名>/Documents/closet-app` を開く。
5. 拡張機能「Ruby LSP」は、接続先(VM 側)にインストールする。

## 9. Git と GitHub

### 初期設定(VM の中)

```bash
sudo apt-get install -y gh
gh auth login                 # GitHub.com / HTTPS / Yes / Login with a web browser
gh auth status

git config --global user.name "<公開してよい名前>"
git config --global user.email "<数字>+<ユーザー名>@users.noreply.github.com"
```

- コミットのメールアドレスは、公開リポジトリに載る。GitHub の「Settings → Emails」にある noreply のアドレスを使う。
- 同じ画面で「Keep my email addresses private」と「Block command line pushes that expose my email」をオンにする。

### 最初のコミットの前の確認

```bash
git add -A
git status                    # config/master.key が出ないこと
git ls-files | grep -E 'master\.key|\.env'   # 何も出ないこと
```

`config/master.key` は `.gitignore` の `/config/*.key` で無視される。`.kamal/secrets` はコミットされるが、鍵を読むコマンドだけで鍵そのものは入っていない。`config/credentials.yml.enc` は暗号化済みなので公開してよい。

### リポジトリの作成と最初の push

```bash
git commit -m "Initial commit: rails new with PostgreSQL, Tailwind and RSpec"
gh repo create closet-app --public --source=. --remote=origin --push
```

### 日々の流れ

1. チケットごとにブランチを切る(例: `t05-items-model`)。
2. コミットメッセージは日本語で、頭にチケット番号を付ける(例: `T05: itemsモデルを追加`)。
3. `git push -u origin ブランチ名` のあと `gh pr create`、または GitHub の画面で PR を作る。PR のタイトルも同じ形にする。
4. PR の説明に `Closes #Issue番号` を書く。Issue と PR は同じ連番を使うので、番号は `gh issue list --state all` か画面で確認する(Dependabot の PR が番号を使っている)。
5. 「Squash and merge」でマージする。マージ画面のタイトルが日本語になっているか確認する。
6. `git checkout main && git pull` で手元を最新にする。

リポジトリの「Settings → General → Pull Requests」で、マージ方法を Squash だけにして、「Default commit message」を「Pull request title and description」にしておくと、毎回の確認が減る。

## 10. CI(GitHub Actions)

`.github/workflows/ci.yml` に、`scan_ruby`(Brakeman と bundler-audit)、`scan_js`、`lint`(RuboCop)、`test`(RSpec)の 4 つのジョブがある。

- `test` は PostgreSQL をサービスコンテナで起動し、`bin/rails db:test:prepare` と `bundle exec rspec` を実行する。
- ローカルで同じチェックをするには、次を実行する。

```bash
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
bin/importmap audit
bundle exec rspec
```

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

### CI の `test` ジョブが `db/schema.rb doesn't exist yet` で落ちる

テーブルをまだ 1 つも作っていないと `db/schema.rb` がない。`bin/rails db:migrate` で空のスキーマを作り、コミットする。

### CI が `Could not open library 'vips.so.42'` で落ちる

`ruby-vips` を Gemfile に直接書くと、Rails の起動時に libvips が読み込まれる。`bin/importmap audit` のように Rails を起動するだけのジョブでも、OS に libvips がないと失敗する。`gem "ruby-vips", require: false` にして、起動時に読み込まないようにした。

### CI の bundler-audit が `Vulnerabilities found!` で落ちる

`image_processing` 1.14.0 に Critical の脆弱性(GHSA-jm85-wxjw-3vv5、GHSA-v99p-m5vm-fqqc)が見つかった。2.0.3 以上に上げる必要があるが、Gemfile の `"~> 1.2"` は 2.x を許可しないので、指定を `">= 2.0.3"` に変えた。2.x は画像処理のgemを同梱しないので、`ruby-vips` を Gemfile に足した。

### `Closes #番号` が Issue ではなく別の PR に紐付いた

Issue と PR は同じ連番を使う。Dependabot の PR が先に番号を使っていたので、Issue の番号がずれていた。`gh issue list --state all` で、実際の番号を確認してから書く。
