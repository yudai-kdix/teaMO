# D1 初期セットアップ手順

以下は Cloudflare D1 を用いた初期セットアップ手順です。ローカル/本番の両方に対応します。

## 前提
- Node.js と npm/pnpm/yarn がインストール済み
- Cloudflare アカウントおよび Wrangler CLI が利用可能

## 1. D1 データベースの作成

```bash
wrangler d1 create tealog
```

出力された `database_id` を `wrangler.toml` の `[[d1_databases]]` セクションの `database_id` に貼り付けてください。

```toml
[[d1_databases]]
binding = "DB"
database_name = "tealog"
database_id = "<ここにID>"
```

## 2. 初回マイグレーションの適用

ローカルでの適用例:

```bash
# 単発適用
wrangler d1 execute tealog --local --file ./migrations/000_initial.sql

# マイグレーション管理を使う場合（任意）
wrangler d1 migrations apply tealog --local
```

本番（リモート）への適用例:

```bash
wrangler d1 execute tealog --file ./migrations/000_initial.sql
```

## 3. 開発サーバの起動（Workers）

Hono/Workers の開発起動例:

```bash
wrangler dev
```

動作確認:

```bash
curl http://localhost:8787/api/health
```

## 4. よくある操作

- データの確認:
  ```bash
  wrangler d1 execute tealog --local --command "SELECT name FROM sqlite_master WHERE type='table'"
  ```
- 手動実行:
  ```bash
  wrangler d1 execute tealog --local --command "SELECT * FROM brew_logs LIMIT 5"
  ```

## 備考
- D1 は SQLite ベースです。外部キー制約は `PRAGMA foreign_keys=ON` が必要ですが、初期SQLに含めています。
- Drizzle ORM を使う場合は `drizzle-orm` と `drizzle-orm/d1` を導入し、`src/db` のスキーマ/クライアントを使用してください。

