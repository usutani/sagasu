# sagasu API（AI エージェント向け）

表現者（俳優・作家・アーティスト・団体など）と、その作品の発表・発売年月を記録するアプリです。

- リクエストには `Authorization: Bearer <アクセストークン>` を付けます。応答は常に JSON です。
- 本文は `Content-Type: application/json` で送ります。
- トークンには「閲覧のみ」「登録・更新も可」「削除も可」の 3 段階があります。発行はアプリのプロフィール画面で人が行います。

| メソッドとパス | 内容 |
| --- | --- |
| `GET /creators` | 表現者の一覧。`q`（名前・よみ・肩書き。旧名義も対象）、`kind`、`page` |
| `GET /creators/:id` | 表現者の詳細と作品一覧 |
| `POST /creators`、`PATCH /creators/:id`、`DELETE /creators/:id` | 登録、更新、削除 |
| `GET /works` | 作品の一覧。`q`（作品名・よみ・表現者名）、`kind`、`year`（どれかの年月が当てはまる作品）、`order=oldest`、`page` |
| `GET /works/:id` | 作品の詳細 |
| `POST /works`、`PATCH /works/:id`、`DELETE /works/:id` | 登録、更新、削除 |

`q` を空白で区切ると、すべての言葉を含むものに絞ります（`水瀬 冬`）。作品では、言葉ごとに作品名・よみ・表現者名のどれに当てはまってもよく、2 語以上なら `映画` などの種別名も使えます。空白の有無、全角と半角、カタカナとひらがなの違いは無視します。

一覧は 50 件ずつです。`next_page` が `null` でなければ、その値を `page` に渡して続きを取得します。

## 進め方

1. **登録の前に必ず `q` で検索し、既存のものがあれば更新します。** 同じ名前やよみの登録があると 409 が返り、候補が `similar` に入ります（後述）。
2. 表現者を登録してから、その `id` を使って作品のクレジットを登録します。
3. 年月は確かめられた細かさまでにします。月が分からなければ年だけにし、推測で埋めません。
4. 根拠にしたページは `links` に、判断に迷った点は `note` に残します。
5. 削除は、人から指示があったときだけ行います。削除したものはごみ箱に移り、API からは見えなくなります。元に戻すのは人がアプリの画面で行います。
6. 更新で上書きした内容や `_destroy` で外した行は元に戻せません。更新の前に現在の内容を確認します。

## 年月

`"2024"`、`"2024-05"`、`"2024-05-12"` のいずれかの文字列です。開始や終了が不明なら `null` にします。

## 表現者

```json
{
  "creator": {
    "kind": "person",
    "occupation": "俳優",
    "note": "",
    "names_attributes": [
      { "name": "山田 花", "reading": "やまだ はな", "started_on": "2008", "ended_on": "2015-03" },
      { "name": "山田 華子", "reading": "やまだ はなこ", "started_on": "2015-04" }
    ],
    "periods_attributes": [
      { "started_on": "2008-04", "ended_on": "2018-12", "ending": "hiatus" },
      { "started_on": "2021-06" }
    ],
    "links_attributes": [ { "url": "https://example.com/", "label": "公式サイト" } ]
  }
}
```

- `kind`: `person`（個人）、`group`（団体）
- `names_attributes`: 名義。1 つ以上必要です。`ended_on` のない名義が現在の名前になります。改名は、前の名義に `ended_on` を入れ、新しい名義を追加して表します。
- `periods_attributes`: 活動時期。`started_on` が必要です。活動中なら `ended_on` を省きます。復帰は新しい活動時期の追加で表します。
- `memberships_attributes`: 団体のメンバー。`kind` が `group` のときだけ使えます。`{ "member_id": 2, "role": "ボーカル", "started_on": "2011", "ended_on": "2016-03" }` の形で、在籍中の人と解散までいた人は `ended_on` を省きます。再加入は行の追加で表します。先にメンバーを表現者として登録してください。
- 応答の `memberships` はその団体のメンバー、`affiliations` はその表現者が所属する団体です。所属の登録や変更は、団体のほうを更新して行います。
- `ending`（`ended_on` があるときだけ）: `hiatus`（活動休止）、`retirement`（引退）、`disbandment`（解散）、`death`（逝去）

## 作品

```json
{
  "work": {
    "title": "夜明けの駅",
    "reading": "よあけのえき",
    "kind": "film",
    "releases_attributes": [
      { "released_on": "2024-05", "release_type": "opened" },
      { "released_on": "2024-11", "release_type": "released", "label": "Blu-ray" }
    ],
    "credits_attributes": [ { "creator_id": 1, "role": "主演" } ],
    "links_attributes": [ { "url": "https://example.com/film", "label": "公式サイト" } ]
  }
}
```

- `kind`: `film` 映画、`tv` テレビ、`video` 配信・映像、`stage` 舞台、`music` 音楽、`book` 書籍、`comic` 漫画、`art` 美術、`game` ゲーム、`other` その他
- `releases_attributes`: 発表・発売の年月。何件でも付けられます。文庫化や配信開始などは、別の作品にせず行を追加します。年月が不明なら省きます。
- `label`（任意）: 版や媒体の名前。
- 応答の `released_on` は最も古い年月で、`releases` から自動で決まります。直接は書き込めません。
- `release_type`（任意）: `announced` 発表、`released` 発売、`opened` 公開、`broadcast` 放送、`streamed` 配信、`staged` 上演
- `name_id`（クレジット、任意）: 作品に載っている名義の `id`。省くと最も古い年月の時点の名義が `credited_name` になります。

## 入れ子の更新

`PATCH` では、変えたい項目だけを送ります。`names`、`periods`、`memberships`、`releases`、`links`、`credits` の各行は次のように扱います。

- `id` を付けた行は更新、`id` のない行は**追加**です。既存の行を `id` なしで送ると重複します。
- 外すには `{ "id": 3, "_destroy": true }` を送ります。
- 送らなかった行はそのまま残ります。

```sh
curl -X PATCH "$SAGASU_URL/creators/1" \
  -H "Authorization: Bearer $SAGASU_TOKEN" -H "Content-Type: application/json" \
  -d '{"creator":{"names_attributes":[{"id":1,"ended_on":"2024-03"},{"name":"新しい名前","started_on":"2024-04"}]}}'
```

## 似た登録があるとき

`POST` で、同じ区分で同じ名前やよみの表現者、または同じ種別で同じ題名やよみの作品がすでにあると、登録せずに 409 を返します。

```json
{ "errors": ["…"], "similar": [ { "id": 1, "name": "山田 華子", … } ] }
```

- `similar` の内容を見比べ、同じものなら、その `id` を `PATCH` で更新します。
- 同姓同名の別人など、別のものだと確かめられたら、`"allow_similar": true` を `creator` や `work` と同じ階層に加えて送り直します。
- 判断できなければ登録せず、人に確認します。確かめずに `allow_similar` を付けないでください。
- すでに重複している登録を 1 つにまとめる操作は、人がアプリの画面で行います。

## エラー

この説明書にない項目や絞り込み条件を送ると、無視せずエラーにします。`知らない項目があります: work.released_on` のように場所を示すので、直して送り直してください。応答の JSON をそのまま送り返すこともできません。

`{ "errors": ["…"] }` を返します。

| 状態 | 意味 |
| --- | --- |
| 400 | 本文の形が正しくない、または知らない項目がある。何も保存されません |
| 401 | トークンがない、または無効 |
| 403 | トークンの権限が足りない、またはトークンでは行えない操作 |
| 404 | 見つからない |
| 409 | 似た登録がある |
| 422 | 入力内容に誤りがある |
