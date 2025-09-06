# データベース設計（D1 / SQLite）

スキーマは `migrations` ディレクトリを参照してください。ここでは最新モデルを図と表で整理します。

## ER 図（Mermaid）
```mermaid
erDiagram
  users ||--o{ brew_logs : "has"
  users ||--o{ user_teas : "owns"
  teas  ||--o{ user_teas : "referenced by"
  teas  ||--o{ tea_tag_map : "tagged by"
  tea_tags ||--o{ tea_tag_map : "maps"
  brew_logs ||--o{ brew_tag_map : "tagged by"
  brew_tags ||--o{ brew_tag_map : "maps"
  brew_logs }o--o| user_teas : "optional"
  brew_logs }o--o| teas : "optional"

  users {
    text id PK
    text name
    text avatar_url
    datetime created_at
  }

  teas {
    text id PK
    text name
    text type
    text brand
    text origin
    text description
    int  default_temp_c
    int  default_steep_seconds
    float default_ratio_g_per_100ml
    datetime created_at
  }

  user_teas {
    text id PK
    text user_id FK
    text tea_id FK
    text store
    datetime purchased_at
    text notes
    text visibility
    datetime created_at
  }

  tea_tags {
    text id PK
    text name UK
    text description
    datetime created_at
  }

  tea_tag_map {
    text tea_id PK
    text tag_id PK
  }

  brew_logs {
    text id PK
    text user_id FK
    text tea_id FK
    text user_tea_id FK
    float grams
    float water_ml
    int   temp_c
    int   steep_seconds
    float sugar_grams
    float milk_ml
    text  method
    int   rating
    text  notes
    datetime started_at
    datetime ended_at
    int   is_public
    datetime created_at
  }

  brew_tags {
    text id PK
    text name UK
    text description
    datetime created_at
  }

  brew_tag_map {
    text brew_id PK
    text tag_id  PK
  }

  comments {
    text id PK
    text user_id FK
    text brew_id FK
    text body
    datetime created_at
  }

  favorites {
    text id PK
    text user_id FK
    text brew_id FK
    datetime created_at
  }
```

## テーブルサマリ

- users: ユーザー情報。
- teas: グローバルな茶葉カタログ（ユーザー所有情報は含まない）。
- user_teas: ユーザーと茶葉の中間（所持・購入情報、公開可否など）。
  - 1ユーザーにつき同一 `tea_id` は1件のみ（UNIQUE制約）。
- tea_tags: 茶葉用タグ定義。tea_tag_map で teas に付与。
- brew_tags: 淹れた記録用タグ定義。brew_tag_map で brew_logs に付与。
- brew_logs: 記録。`tea_id`（グローバル参照）または `user_tea_id`（所持参照）を任意で保持。
- comments, favorites: コメントとお気に入り。

## 代表的なクエリ例

```sql
-- 自分の所持茶葉一覧（user_teas -> teas）
SELECT ut.*, t.name, t.brand, t.type
FROM user_teas ut
JOIN teas t ON t.id = ut.tea_id
WHERE ut.user_id = ?
ORDER BY ut.created_at DESC;

-- 茶葉カタログの検索（名称/タイプ）
SELECT * FROM teas WHERE name LIKE '%'||?||'%' OR type = ? LIMIT 50;

-- 公開記録の新着（グローバル名を解決）
SELECT b.*, COALESCE(t.name, t2.name) AS tea_name
FROM brew_logs b
LEFT JOIN user_teas ut ON ut.id = b.user_tea_id
LEFT JOIN teas t ON t.id = ut.tea_id
LEFT JOIN teas t2 ON t2.id = b.tea_id
WHERE b.is_public = 1
ORDER BY b.created_at DESC
LIMIT 20;

-- 茶葉タグ付け（teas にタグを付与）
INSERT INTO tea_tag_map(tea_id, tag_id) VALUES(?, ?);

-- 記録タグ付け（brew_logs にタグを付与）
INSERT INTO brew_tag_map(brew_id, tag_id) VALUES(?, ?);
```

## 備考

- スキーマは `teas`/`user_teas` を中心に設計しています。レガシーの `tea_items` は廃止しました。

## カラム定義（簡易表）

以下は、各テーブルの主なカラムと意味を簡潔にまとめた表です。

### users

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | 認証プロバイダなどのユーザーID |
| name | TEXT | 表示名 |
| avatar_url | TEXT | アイコン画像のURL |
| created_at | DATETIME | レコード作成日時 |

### teas（グローバル茶葉カタログ）

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | 茶葉ID（グローバル一意） |
| name | TEXT | 茶葉名（銘柄） |
| type | TEXT | 茶種（black/green/oolong/white/puerh/herbal/chai/other） |
| brand | TEXT | ブランド/メーカー名 |
| origin | TEXT | 産地・地域 |
| description | TEXT | 説明/ノート |
| default_temp_c | INTEGER | 推奨温度（℃） |
| default_steep_seconds | INTEGER | 推奨抽出時間（秒） |
| default_ratio_g_per_100ml | REAL | 推奨比率（g/100ml） |
| created_at | DATETIME | レコード作成日時 |

### user_teas（ユーザーの所持茶葉）

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | 所持エントリID |
| user_id | TEXT (FK→users.id) | 所有者ユーザーID |
| tea_id | TEXT (FK→teas.id) | 参照するグローバル茶葉ID |
| store | TEXT | 購入店 |
| purchased_at | DATETIME | 購入日/入手日 |
| notes | TEXT | メモ |
| visibility | TEXT | 公開範囲（private/public） |
| created_at | DATETIME | レコード作成日時 |
| UNIQUE(user_id, tea_id) | 制約 | 同一ユーザーが同一茶葉を複数登録できない |

### tea_tags（茶葉用タグ定義）

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | タグID |
| name | TEXT (UNIQUE) | タグ名（例: ベルガモット、スモーキー） |
| description | TEXT | 説明 |
| created_at | DATETIME | レコード作成日時 |

### tea_tag_map（茶葉タグ付与）

| カラム | 型 | 説明 |
|---|---|---|
| tea_id | TEXT (FK→teas.id) | タグ付与対象の茶葉ID |
| tag_id | TEXT (FK→tea_tags.id) | 付与するタグID |

### brew_tags（記録用タグ定義）

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | タグID |
| name | TEXT (UNIQUE) | タグ名（例: 水出し、実験、ミルク） |
| description | TEXT | 説明 |
| created_at | DATETIME | レコード作成日時 |

### brew_tag_map（記録タグ付与）

| カラム | 型 | 説明 |
|---|---|---|
| brew_id | TEXT (FK→brew_logs.id) | タグ付与対象の記録ID |
| tag_id | TEXT (FK→brew_tags.id) | 付与するタグID |

### brew_logs（淹れた記録）

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | 記録ID |
| user_id | TEXT (FK→users.id) | 作成ユーザーID |
| tea_id | TEXT (FK→teas.id) | グローバル茶葉参照（所持登録不要） |
| user_tea_id | TEXT (FK→user_teas.id) | 所持茶葉参照（自分の在庫に紐づく） |
| grams | REAL | 茶葉量（g） |
| water_ml | REAL | 湯/水量（ml） |
| temp_c | INTEGER | 湯温（℃） |
| steep_seconds | INTEGER | 抽出時間（秒） |
| sugar_grams | REAL | 砂糖の量（g）。未使用ならNULL |
| milk_ml | REAL | ミルクの量（ml）。未使用ならNULL |
| method | TEXT | 抽出方法（hot/cold/milk） |
| rating | INTEGER | 評価（1-5） |
| notes | TEXT | 感想/メモ |
| started_at | DATETIME | 抽出開始時刻 |
| ended_at | DATETIME | 抽出終了時刻 |
| is_public | INTEGER | 公開フラグ（0/1） |
| created_at | DATETIME | レコード作成日時 |

### comments

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | コメントID |
| user_id | TEXT (FK→users.id) | 投稿者ユーザーID |
| brew_id | TEXT (FK→brew_logs.id) | 対象記録ID |
| body | TEXT | コメント本文 |
| created_at | DATETIME | レコード作成日時 |

### favorites

| カラム | 型 | 説明 |
|---|---|---|
| id | TEXT (PK) | お気に入りID |
| user_id | TEXT (FK→users.id) | ユーザーID |
| brew_id | TEXT (FK→brew_logs.id) | 対象記録ID |
| created_at | DATETIME | レコード作成日時 |

 
