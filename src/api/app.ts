import { Hono } from "hono";

type Env = {
  Bindings: {
    DB: D1Database;
  };
};

const app = new Hono<Env>();

app.get("/api/health", (c) => c.json({ ok: true, service: "tealog-api", time: new Date().toISOString() }));

// Example public feed: latest 20 public brews
app.get("/api/public/brews", async (c) => {
  const stmt = c.env.DB.prepare(
    `SELECT b.id,
            b.rating,
            b.notes,
            b.created_at,
            COALESCE(t.name, t2.name) AS tea_name
     FROM brew_logs b
     LEFT JOIN user_teas ut ON ut.id = b.user_tea_id
     LEFT JOIN teas t ON t.id = ut.tea_id
     LEFT JOIN teas t2 ON t2.id = b.tea_id
     WHERE b.is_public = 1
     ORDER BY b.created_at DESC
     LIMIT 20`
  );
  const { results } = await stmt.all();
  return c.json({ items: results ?? [] });
});

export default app;
