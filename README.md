# sagasu

俳優・作家・アーティスト・団体などの「表現者」と、その作品の発表・発売年月を記録して眺めるアプリです。
改名、活動休止、復帰、団体への加入と脱退を作品と同じ年表に並べて表示します。

## はじめる

Ruby 4.0.10 が必要です。[mise](https://mise.jdx.dev/) なら次のように入れられます。rbenv などでもかまいません。
Mac では先に `xcode-select --install` を実行しておきます。Windows では WSL の中で動かします。

```sh
mise use -g ruby@4.0.10
```

クローンして起動します。

```sh
git clone https://github.com/usutani/sagasu.git
cd sagasu
bin/setup --skip-server
bin/dev
```

`bin/setup` は gem とデータベースを用意し、架空のサンプルデータも入れます。
起動したら http://localhost:3000 を開きます。開発環境には `admin@example.com` / `password` でログインできます。登録した内容は `storage/development.sqlite3` に保存されます。

最新版にするときは、次を実行してから起動し直します。gem の追加やデータベースの変更も反映します。

```sh
git pull
bin/setup --skip-server
```

### スマートフォンからも開く

同じ Wi-Fi につないだスマートフォンなどから開くときは、次のように起動します。

```sh
bin/dev -b 0.0.0.0
```

PC の IP アドレスを調べ、`http://<IPアドレス>:3000` を開きます。

- Linux：`ip -4 route get 1.1.1.1` の `src` の後ろ
- Mac：`ipconfig getifaddr en0`（何も出なければ `en1`）

PC では開けるのにスマートフォンで開けないときは、PC のファイアウォールを確認します。Omarchy などで ufw が有効なら、同じ Wi-Fi の中からだけ 3000 番を許可します。
`192.168.1.0/24` は、PC の IP アドレスの最後の数字を `0` に変えたものにします。

```sh
sudo ufw allow from 192.168.1.0/24 to any port 3000 proto tcp
```

使い終わったら、`sudo ufw delete allow from 192.168.1.0/24 to any port 3000 proto tcp` で元に戻せます。
同じ Wi-Fi の人もログイン画面を開けるので、開発用のパスワードは「プロフィール」画面で変えておきます。公共の Wi-Fi では使わないでください。

### 本番環境とユーザー

本番環境にはサンプルデータを入れません。ユーザーがいない状態で開くと初期設定の画面になり、最初のユーザーが管理者になります。
2 人目以降は「ユーザー」画面の招待リンクから参加します。メールは送信しないので、パスワードを忘れた人には管理者が再設定リンクを発行して渡します。

ログイン済みの端末で「プロフィール」画面の QR コードを表示し、スマートフォンなどで読み取ると、パスワードなしでログインできます。10 分以内に 1 回だけ使えます。
手元の PC で試すときは、[スマートフォンからも開く](#スマートフォンからも開く)の手順で、PC でも IP アドレスで開いてから表示します。

ユーザーには管理者とメンバーがあります。登録や編集、ごみ箱からの復元は誰でもでき、ユーザーの管理とごみ箱からの完全な削除は管理者だけができます。
権限は「ユーザー」画面で管理者が変えられます。管理者自身がパスワードを忘れたときのために、管理者を 2 人以上にしておくと安心です。

## AI エージェントから操作する

自動登録や自動更新の機能はアプリにありません。代わりに、作品と表現者を画面と同じように操作できる JSON API を用意しています。

1. 「プロフィール」画面でアクセストークンを発行します（閲覧のみ／登録・更新も可／削除も可）。
2. エージェントに、アプリの URL とトークンを渡し、`https://<ホスト>/api.md` を読むように伝えます。

エージェントが更新した記録には、トークンの名前が「Claude経由」のように残ります。
トークンで操作できるのは作品と表現者だけです。ユーザー、招待、トークンの管理と、ごみ箱の操作はできません。

## データの構造

| モデル | 内容 |
| --- | --- |
| `Creator` 表現者 | 区分（個人・団体）、肩書き、メモ |
| `Creator::Name` 名義 | 名前、よみ、使用開始・終了、補足。改名や別の筆名は行の追加で表す |
| `Creator::Period` 活動時期 | 開始、終了、終了の理由（活動休止・引退・解散・逝去）、補足。復帰は行の追加で表す |
| `Creator::Membership` 所属 | 団体とメンバー、担当、加入・脱退の時期。再加入は行の追加で表す |
| `Work` 作品 | 作品名、よみ、種別、メモ |
| `Work::Release` 年月 | 発表・発売の年月、種類（発表・発売・公開など）、版・媒体。単行本と文庫、公開と配信などは行の追加で表す |
| `Credit` クレジット | 作品と表現者の関わり。役割と、作品に載った名義 |
| `Link` リンク | 表現者と作品の URL。それぞれ何件でも |

- 年月は `2024`、`2024-05`、`2024-05-12` のいずれかの文字列です。分かっている細かさで記録でき、そのまま並べ替えられます（`PartialDate`）。
- 作品の一覧は最も古い年月で並びます。`works.released_on` はそのための控えで、`Work::Release` から自動で決まります。
- クレジットに名義の指定がなければ、作品の最も古い年月の時点で使っていた名義を表示します。
- 「表現者」という呼び名を変えるときは、`config/locales/ja.yml`、ビュー、コントローラーの文言を置き換えます。

## 削除と復元

作品や表現者を削除すると「ごみ箱」に移ります。誰でも元に戻せ、クレジットや所属などのつながりもそのまま復活します。
自動で空になることはありません。完全に削除できるのは管理者だけです。
編集で上書きした内容や外した行は、ごみ箱には残りません。必要ならバックアップから探します。

## 重複した登録

同じ名前やよみの表現者、同じ題名の作品がすでにあると、登録の前に候補を表示します。同姓同名などの別のものなら、そのまま登録できます。
重複してしまったときは、詳しい画面の「似た登録」や「別の登録とまとめる」から 1 つにまとめられます。クレジットや所属は残すほうに移り、もう一方はごみ箱に入ります。

## 構成

37signals の Campfire / Writebook / Fizzy のような、ビルド不要でシンプルな構成を目指しています。

Ruby on Rails 8.1、SQLite、ERB、Hotwire、importmap。Node.js は使いません。
スタイルシートは BEM で、`app/assets/stylesheets` にブロックごと（小さなものはまとめて）置いています。

スタイル、脆弱性、テストをまとめて確認します。

```sh
bin/ci
```

ブラウザを動かすテスト（`bin/rails test:system`）には Chrome か Chromium が必要です。見つからなければ、初回に自動で取得されます。

## 動かし続ける

```sh
docker build -t sagasu .
docker run -d -p 80:80 -p 443:443 \
  -e SECRET_KEY_BASE=<bin/rails secret で作った値> \
  -e TLS_DOMAIN=sagasu.example.com \
  -v sagasu_storage:/rails/storage --name sagasu sagasu
```

閉じたネットワークで HTTP のまま使うときは、`TLS_DOMAIN` の代わりに `-e DISABLE_SSL=1` を渡します。

## バックアップと復元

データは `/rails/storage/production.sqlite3` にすべて入ります。
動作中にこのファイルをそのままコピーすると、壊れた控えになることがあります。次のコマンドなら、動かしたまま安全に控えを作れます。

```sh
docker exec sagasu bin/rails sagasu:backup   # 作った控えの場所が表示されます
docker cp sagasu:/rails/storage/backups/. ./sagasu-backups
```

控えはまず同じボリュームに作られるので、`docker cp` などで必ず別の場所にも移してください。古い控えは自動では消えません。
控えにはユーザーのメールアドレスなども含まれるので、人の目に触れない場所に置きます。毎日作るなら、上の 2 行を cron に登録します。

復元するときは、アプリを止めてからファイルを入れ替えます。今のデータは `before-restore` に残します。

```sh
docker stop sagasu
docker run --rm -v sagasu_storage:/rails/storage sagasu bash -ec '
  cd storage
  mkdir before-restore
  mv production.sqlite3* before-restore/
  cp backups/production-20270101-030000.sqlite3 production.sqlite3'   # 戻したい控えの名前に変える
docker start sagasu
```

`before-restore` がすでにあると安全のため止まります。前回の分が不要になったら、消すか名前を変えてください。

### 開発環境の場合

Docker を使わず `bin/dev` で動かしているときは、次のコマンドで控えを作ります。控えは `storage/backups` に入ります。

```sh
bin/rails sagasu:backup
```

戻すときは、`bin/dev` を `Ctrl + C` で止めてから実行します。今のデータは `storage/before-restore` に残します。
控えの名前（`development-20270101-030000.sqlite3`）は、戻したいものに変えてください。

```sh
mkdir storage/before-restore &&
  mv storage/development.sqlite3* storage/before-restore/ &&
  cp storage/backups/development-20270101-030000.sqlite3 storage/development.sqlite3 &&
  bin/rails db:prepare
```

`db:prepare` は、控えを作った後に加わったデータベースの変更を反映します。

`bin/rails db:reset` と `bin/setup --reset` は、登録したデータをすべて消してサンプルデータに戻します。

## ライセンス

[MIT License](LICENSE)
