-- D1 / SQLite initial schema (finalized)
PRAGMA foreign_keys = ON;

-- Users
CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  name TEXT,
  avatar_url TEXT,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

-- Global tea catalog (no user ownership)
CREATE TABLE IF NOT EXISTS teas (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('black','green','oolong','white','puerh','herbal','chai','other')),
  brand TEXT,
  origin TEXT,
  description TEXT,
  default_temp_c INTEGER,
  default_steep_seconds INTEGER,
  default_ratio_g_per_100ml REAL,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);
CREATE INDEX IF NOT EXISTS idx_teas_name ON teas(name);
CREATE INDEX IF NOT EXISTS idx_teas_type ON teas(type);

-- User <-> Tea junction (user inventory)
CREATE TABLE IF NOT EXISTS user_teas (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  tea_id TEXT NOT NULL,
  store TEXT,
  purchased_at DATETIME,
  notes TEXT,
  visibility TEXT NOT NULL DEFAULT 'private' CHECK (visibility IN ('private','public')),
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (tea_id) REFERENCES teas(id) ON DELETE CASCADE,
  UNIQUE (user_id, tea_id)
);
CREATE INDEX IF NOT EXISTS idx_user_teas_user ON user_teas(user_id);
CREATE INDEX IF NOT EXISTS idx_user_teas_tea ON user_teas(tea_id);
CREATE INDEX IF NOT EXISTS idx_user_teas_visibility ON user_teas(visibility);

-- Brew logs (link to either global tea or user-owned tea)
CREATE TABLE IF NOT EXISTS brew_logs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  tea_id TEXT,
  user_tea_id TEXT,
  grams REAL,
  water_ml REAL,
  temp_c INTEGER,
  steep_seconds INTEGER,
  sugar_grams REAL, -- NULL means not used
  milk_ml REAL,     -- NULL means not used
  method TEXT CHECK (method IN ('hot','cold','milk')),
  rating INTEGER CHECK (rating BETWEEN 1 AND 5),
  notes TEXT,
  started_at DATETIME,
  ended_at DATETIME,
  is_public INTEGER NOT NULL DEFAULT 0 CHECK (is_public IN (0,1)),
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (tea_id) REFERENCES teas(id) ON DELETE SET NULL,
  FOREIGN KEY (user_tea_id) REFERENCES user_teas(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS idx_brew_logs_user ON brew_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_brew_logs_public ON brew_logs(is_public);
CREATE INDEX IF NOT EXISTS idx_brew_logs_tea_global ON brew_logs(tea_id);
CREATE INDEX IF NOT EXISTS idx_brew_logs_tea_user ON brew_logs(user_tea_id);

-- Comments on public brews
CREATE TABLE IF NOT EXISTS comments (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  brew_id TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (brew_id) REFERENCES brew_logs(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_comments_brew ON comments(brew_id);

-- Favorites (likes) for brews
CREATE TABLE IF NOT EXISTS favorites (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  brew_id TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP),
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (brew_id) REFERENCES brew_logs(id) ON DELETE CASCADE,
  UNIQUE (user_id, brew_id)
);
CREATE INDEX IF NOT EXISTS idx_favorites_brew ON favorites(brew_id);

-- Tea tags
CREATE TABLE IF NOT EXISTS tea_tags (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE IF NOT EXISTS tea_tag_map (
  tea_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  PRIMARY KEY (tea_id, tag_id),
  FOREIGN KEY (tea_id) REFERENCES teas(id) ON DELETE CASCADE,
  FOREIGN KEY (tag_id) REFERENCES tea_tags(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_tea_tag_map_tag ON tea_tag_map(tag_id);

-- Brew tags
CREATE TABLE IF NOT EXISTS brew_tags (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at DATETIME NOT NULL DEFAULT (CURRENT_TIMESTAMP)
);

CREATE TABLE IF NOT EXISTS brew_tag_map (
  brew_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  PRIMARY KEY (brew_id, tag_id),
  FOREIGN KEY (brew_id) REFERENCES brew_logs(id) ON DELETE CASCADE,
  FOREIGN KEY (tag_id) REFERENCES brew_tags(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_brew_tag_map_tag ON brew_tag_map(tag_id);
