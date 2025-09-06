# バックエンド設計（Hono + D1 + Drizzle）

本ドキュメントは、Hono を用いた簡易オニオンアーキテクチャの設計指針です。Cloudflare Workers 上で動作し、データストアは Cloudflare D1（SQLite）を使用します。

## 目的
- シンプルで見通しの良い構造（過度な抽象化を避ける）
- テスト可能性と疎結合（層ごとに責務を明確化）
- 将来的な拡張（認証、検索、タグ、共有機能）を見据えた最小限の分離

## アーキテクチャ（簡易オニオン）

- Domain 層: エンティティ、値オブジェクト、ドメインルール
- Application 層: UseCase（ユースケースの調整、トランザクション境界、入力検証の橋渡し）
- Infrastructure 層: Repository 実装（Drizzle/D1）、ID生成、時刻、外部サービス
- Interface 層: HTTP ルーティング（Hono）、DTO/Zod バリデーション、認証/認可ミドルウェア

依存方向は「外側 → 内側」のみ（Interface は Application に依存、Application は Domain に依存。Domain はどこにも依存しない）。Infrastructure は Application/Domain のインターフェースに実装を提供し、Interface 側で束ねます。

## ディレクトリ構成（提案）

```
src/
  api/
    app.ts                # Hono エントリ（ルータ登録・共通ミドルウェア）
  interfaces/http/
    routes/
      health.route.ts
      teas.route.ts       # /api/teas
      user-teas.route.ts  # /api/user-teas
      brews.route.ts      # /api/brews
      tags.route.ts       # /api/tags, /api/brew-tags
    middlewares/
      auth.ts             # 認証・ユーザー抽出
      error.ts            # 例外→HTTP応答への変換
    presenters/
      problem.ts          # エラー応答（RFC7807 風）
  application/
    usecases/             # ユースケース（業務フロー）
      teas.usecase.ts
      user-teas.usecase.ts
      brews.usecase.ts
      tags.usecase.ts
    dto/
      teas.ts             # 入出力DTO（Zod）
      brews.ts
      tags.ts
  domain/
    entities/
      tea.ts
      userTea.ts
      brew.ts
      tag.ts
    repositories/
      teas.repo.ts        # インターフェース（ポート）
      userTeas.repo.ts
      brews.repo.ts
      tags.repo.ts
  infrastructure/
    db/
      schema.ts           # Drizzle スキーマ（既存: src/db/schema.ts にあるため統合検討）
      client.ts           # Drizzle クライアント（既存: src/db/client.ts）
    repositories/
      teas.d1.ts          # D1 実装（アダプタ）
      userTeas.d1.ts
      brews.d1.ts
      tags.d1.ts
    utils/
      id.ts               # ID生成（crypto.randomUUID）
      time.ts             # 生成時刻
```

注: 既存の `src/db/schema.ts` / `src/db/client.ts` は `infrastructure/db` へ移すか、当面はそのままで構いません（移動時は import パスを調整）。

## 典型フロー

1) Interface: ルートがリクエストを受ける
- `zod` で DTO バリデーション（クエリ・ボディ）
- 認証ミドルウェアで `userId` を抽出（未認証は匿名可のエンドポイントのみ）

2) Application: UseCase 呼び出し
- DTO → ドメイン型へ変換
- 複数 Repository をまたぐ処理の編成
- エラーをユースケース例外としてスロー

3) Infrastructure: Repository 実装
- Drizzle/D1 を用いてデータ取得/保存
- ID/時刻の注入（生成は infra/utils で統一）

4) Interface: プレゼンテーション
- 成功: DTO に整形して返却
- 失敗: エラーを `Problem Details` (type/title/status/detail) 形式で返却

## エンドポイント（初期）

- GET  /api/health
- GET  /api/teas?query=&type=
- POST /api/teas           （開発者/将来はユーザーも）
- GET  /api/teas/:id
- GET  /api/user-teas
- PUT  /api/user-teas/:teaId  （ユーザー×茶葉は一意：作成 or 更新）
- DELETE /api/user-teas/:teaId
- POST /api/brews
- GET  /api/brews?tea_id=&user_tea_id=&page=
- GET  /api/public/brews
- POST /api/brews/:id/comments
- POST /api/brews/:id/favorite
- DELETE /api/brews/:id/favorite
- GET  /api/tea-tags?query=   /  POST /api/tea-tags
- GET  /api/brew-tags?query=  /  POST /api/brew-tags

## DTO/バリデーション（例）

- CreateTeaDto: { name, type?, brand?, origin?, description?, default_temp_c?, default_steep_seconds?, default_ratio_g_per_100ml? }
- UpsertUserTeaDto: { tea_id, store?, purchased_at?, notes?, visibility? } （PUTで upsert）
- CreateBrewDto: { tea_id? | user_tea_id?, grams?, water_ml?, temp_c?, steep_seconds?, sugar_grams?, milk_ml?, method?, rating?, notes?, started_at?, ended_at?, is_public? }

Zod を `application/dto` に置き、Hono ルートで `.parse()`。失敗時は 400 を返却。

## 認証/認可（最小）

- 当面はモック（ヘッダ `x-user-id` or Authorization から抽出）
- 将来: Auth.js を導入、`users` に登録・セッション/トークンから `userId` を取得
- アクセス制御: 自分の `user_teas` / `brew_logs` のみ書き込み可能。公開閲覧は匿名可。

## 依存の渡し方（DI）

- リクエスト毎にコンテキストを生成して依存を渡す（Workers の `c.env.DB` から Drizzle を生成）

```ts
// interfaces/http/context.ts
export function createContext(c: any) {
  const db = getDb(c.env.DB)
  return {
    db,
    repos: {
      teas: new TeasRepositoryD1(db),
      userTeas: new UserTeasRepositoryD1(db),
      brews: new BrewsRepositoryD1(db),
      tags: new TagsRepositoryD1(db),
    },
    ids: { newId: () => crypto.randomUUID() },
    time: { nowIso: () => new Date().toISOString() },
    userId: c.get("userId") as string | undefined,
  }
}
```

UseCase はこのコンテキスト（または必要な依存だけ）を受け取って動作させます。

## エラーハンドリング

- ドメイン/ユースケース例外を識別（NotFound, Conflict, ValidationError, Unauthorized など）
- ミドルウェアでキャッチして `Problem Details` に変換
- 例: Conflict（409）: 既に `user_teas` に同じ (user_id, tea_id) が存在

## リポジトリ I/F（例）

```ts
// domain/repositories/userTeas.repo.ts
export interface UserTeasRepo {
  findByUser(userId: string): Promise<UserTea[]>
  upsertByTea(userId: string, teaId: string, input: Partial<UserTea>): Promise<UserTea>
  removeByTea(userId: string, teaId: string): Promise<void>
}
```

実装側（infrastructure/repositories/*.d1.ts）は Drizzle を使い、UNIQUE 制約衝突は Conflict に変換します。

## ID・時刻・ページネーション

- ID: `crypto.randomUUID()`（将来的に UUIDv7 へ移行可）
- 時刻: `new Date().toISOString()` をインフラ層で注入
- ページネーション: `?page=1&limit=20` の形式。limit の上限は 100。

## ロギング/計測

- `console.log` をインターフェース層に近い所で集約
- Cloudflare の Observability（`wrangler.toml` の `[observability]`）で可視化

## 実装の進め方（初手）

1. ルートの雛形を作成（teas, user-teas, brews, tags）
2. DTO（zod）とユースケース（application/usecases）を1画面分だけ実装（例: user-teas upsert & list）
3. リポジトリ実装（D1/Drizzle）を最小で用意
4. エラーハンドリングと認証モックを導入
5. 公開ブリューの読み取りを結線（/api/public/brews）

この構成なら、層の責務を保ちつつ複雑さを抑えられます。将来的に必要になれば、層を細分化しても対応可能です。
