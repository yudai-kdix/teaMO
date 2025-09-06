// Drizzle client for Cloudflare D1
// Note: Types rely on Workers runtime. Ensure `@cloudflare/workers-types` in devDeps when setting up.
import { drizzle } from "drizzle-orm/d1";
import * as schema from "./schema";

export type EnvWithD1 = { DB: D1Database };

export const getDb = (db: D1Database) => drizzle(db, { schema });

export { schema };

