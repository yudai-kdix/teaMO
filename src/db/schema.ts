// Drizzle ORM schema for Cloudflare D1 (SQLite)
import { sqliteTable, text, integer, real, primaryKey, uniqueIndex } from "drizzle-orm/sqlite-core";
import { sql } from "drizzle-orm";

export const users = sqliteTable("users", {
  id: text("id").primaryKey(),
  name: text("name"),
  avatarUrl: text("avatar_url"),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});


export const brewLogs = sqliteTable("brew_logs", {
  id: text("id").primaryKey(),
  userId: text("user_id").notNull(),
  teaId: text("tea_id"), // global teas.id
  userTeaId: text("user_tea_id"), // user_teas.id
  grams: real("grams"),
  waterMl: real("water_ml"),
  tempC: integer("temp_c"),
  steepSeconds: integer("steep_seconds"),
  sugarGrams: real("sugar_grams"), // NULL means not used
  milkMl: real("milk_ml"), // NULL means not used
  method: text("method"), // 'hot' | 'cold' | 'milk'
  rating: integer("rating"), // 1-5
  notes: text("notes"),
  startedAt: text("started_at"),
  endedAt: text("ended_at"),
  isPublic: integer("is_public").notNull().default(0), // 0/1
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

export const comments = sqliteTable("comments", {
  id: text("id").primaryKey(),
  userId: text("user_id").notNull(),
  brewId: text("brew_id").notNull(),
  body: text("body").notNull(),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

export const favorites = sqliteTable("favorites", {
  id: text("id").primaryKey(),
  userId: text("user_id").notNull(),
  brewId: text("brew_id").notNull(),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

// New: Global teas (catalog without user ownership)
export const teas = sqliteTable("teas", {
  id: text("id").primaryKey(),
  name: text("name").notNull(),
  type: text("type"),
  brand: text("brand"),
  origin: text("origin"),
  description: text("description"),
  defaultTempC: integer("default_temp_c"),
  defaultSteepSeconds: integer("default_steep_seconds"),
  defaultRatioGPer100ml: real("default_ratio_g_per_100ml"),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

// New: User <-> Tea junction (inventory)
export const userTeas = sqliteTable(
  "user_teas",
  {
    id: text("id").primaryKey(),
    userId: text("user_id").notNull(),
    teaId: text("tea_id").notNull(),
    store: text("store"),
    purchasedAt: text("purchased_at"),
    notes: text("notes"),
    visibility: text("visibility").notNull().default("private"),
    createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
  },
  (t) => ({
    userTeaUnique: uniqueIndex("user_teas_user_tea_unique").on(t.userId, t.teaId),
  })
);

// New: Tea tags and mapping
export const teaTags = sqliteTable("tea_tags", {
  id: text("id").primaryKey(),
  name: text("name").notNull(),
  description: text("description"),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

export const teaTagMap = sqliteTable(
  "tea_tag_map",
  {
    teaId: text("tea_id").notNull(),
    tagId: text("tag_id").notNull(),
  },
  (t) => ({
    pk: primaryKey({ columns: [t.teaId, t.tagId] }),
  })
);

// New: Brew tags and mapping
export const brewTags = sqliteTable("brew_tags", {
  id: text("id").primaryKey(),
  name: text("name").notNull(),
  description: text("description"),
  createdAt: text("created_at").notNull().default(sql`CURRENT_TIMESTAMP`),
});

export const brewTagMap = sqliteTable(
  "brew_tag_map",
  {
    brewId: text("brew_id").notNull(),
    tagId: text("tag_id").notNull(),
  },
  (t) => ({
    pk: primaryKey({ columns: [t.brewId, t.tagId] }),
  })
);

export type User = typeof users.$inferSelect;
export type BrewLog = typeof brewLogs.$inferSelect;
export type Comment = typeof comments.$inferSelect;
export type Favorite = typeof favorites.$inferSelect;
export type Tea = typeof teas.$inferSelect;
export type UserTea = typeof userTeas.$inferSelect;
export type TeaTag = typeof teaTags.$inferSelect;
export type BrewTag = typeof brewTags.$inferSelect;
