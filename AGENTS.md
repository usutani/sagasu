# sagasu

表現者（俳優・作家・アーティスト・団体など）と、その作品の発表・発売年月を記録するアプリ。
機能、データの構造、起動方法は README.md を参照。

## 技術面の要件

- 37signals の Campfire / Writebook / Fizzy のような、ビルド不要でシンプルな構成
- Ruby on Rails 8.1 / SQLite
- ERB + Hotwire（Turbo / Stimulus）+ importmap
- スタイルシートは BEM で記述

## 約束事

- 画面では「表現者」「名義」、コードでは `Creator`、`Creator::Name` と呼ぶ。
- 年月は `2024`、`2024-05`、`2024-05-12` のいずれかの文字列で持つ。日付型にしない（`PartialDate`）。
- `creators.name`、`creators.reading`、`works.released_on`、`search_text` は保存時に自動で決まる控え。直接書き換えない。
- 改名、復帰、再加入、文庫化などは、既存の行を書き換えず、行の追加で表す。
- 削除はごみ箱に移すだけ（`Trashable`）。作品と表現者は `kept`、関連は `listed_credits` などを通して読み、ごみ箱のものを見せない。
- 重複の確認（`similar`）は新規登録のときだけ行い、`allow_similar` で通す。統合（`Mergeable`）は人の操作だけにし、トークンには許可しない。
- 自動登録や自動更新の機能はアプリに入れない。AI エージェントが JSON API から行う。
- 画面と API は同じコントローラーを使う。API の入出力を変えたら `public/api.md` も直す。知らない項目は無視せずエラーにする（`StrictParameters`）。
- アクセストークンで操作できるのは、`allow_access_tokens` を宣言したコントローラーだけ。ユーザーや招待の管理には宣言しない。

## 確認

変更したら `bin/ci` を実行する（スタイル、脆弱性、テスト、サンプルデータ、システムテスト）。
システムテストは、JavaScript の動きなどブラウザでしか確かめられないことだけにする。
