# 開発計画（ロードマップ要約）

## 目的とMVP
- 目的: 紅茶の淹れ方・茶葉特徴・レシピを「記録・共有」できるアプリ。
- MVP:
  - タイマー（抽出時間アラーム）
  - 淹れた記録（茶葉・グラム・湯量・温度・時間・砂糖/ミルク・感想）
  - 所持茶葉の記録（タグ/購入店）
  - 茶葉に紐づく自分の履歴閲覧
- 後続:
  - 共有（検索・閲覧）
  - コメント・お気に入り
  - 推奨レシピの集約/ランキング、検索強化

## 技術スタック
- フロント: Next.js + TypeScript + Tailwind CSS (+ shadcn/ui)
- バック: Hono (Cloudflare Workers/Pages Functions) + TypeScript
- DB: Cloudflare D1 (+ Drizzle ORM)
- デプロイ: Cloudflare Pages/Workers
- バリデーション: zod
- 認証: Auth.js（D1アダプタ or JWT）

## データモデル（初期）
- users: id, name, avatar, created_at
- teas: id, name, type, brand, origin, description, default_params, created_at
- user_teas: id, user_id, tea_id, store, purchased_at, notes, visibility, created_at
- brew_logs: id, user_id, tea_id, user_tea_id, grams, water_ml, temp_c, steep_seconds, sugar_grams, milk_ml, method, rating, notes, started_at, ended_at, is_public, created_at
- comments: id, user_id, brew_id, body, created_at
- favorites: id, user_id, brew_id, created_at

## API（抜粋）
- GET /api/health
- 茶葉: POST/GET/PATCH /api/teas, /api/teas/:id
- 記録: POST/GET /api/brews, /api/brews/:id
- 共有: GET /api/public/teas?query=, GET /api/public/brews
- 反応: POST /api/brews/:id/comments, POST/DELETE /api/brews/:id/favorite

## 主要画面
- タイマー: 推奨値の自動入力、開始/停止、残り時間表示
- 記録入力: ワンタップ＋スライダー（温度/時間）、差分編集
- 茶葉一覧/詳細: タグ・店・並び替え、推奨/履歴タブ
- 共有閲覧: 検索・人気/新着、詳細でコメント/お気に入り

## スプリント計画
- S0: 設計/基盤（本ドキュメント、D1、Drizzle、Wrangler）
- S1: タイマー＋記録MVP
- S2: 茶葉管理
- S3: 共有閲覧（読み取り）
- S4: コメント・お気に入り
- S5: 仕上げ・デプロイ

## 受け入れ条件（抜粋）
- タイマーが指定時間で鳴る
- 記録が1分以内で作成できる
- 茶葉に紐づく履歴が閲覧できる
- 公開記録が検索/一覧に現れる
- コメント・お気に入りが正常動作（重複/権限不備なし）

## リスクと対応
- モバイル背景通知: 前景前提＋PWA通知検討
- 認証コスト: Auth.jsテンプレ活用
- 検索: 初期LIKE→FTS5導入

## 次アクション
- D1の `database_id` を wrangler.toml に設定
- 初回マイグレーションを適用
- APIのエンドポイントスケルトン拡張（/api/teas, /api/brews）
- フロントのワイヤーフレーム作成
