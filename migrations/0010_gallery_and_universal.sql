-- =============================================================================
-- Profilease: Photo Gallery Showcase, Blocked Dates, and Profile View Metrics
-- =============================================================================

ALTER TABLE profiles ADD COLUMN blocked_dates_json TEXT;
ALTER TABLE profiles ADD COLUMN profile_views INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS gallery_items (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  storage_key TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  caption TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'Showcase',
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_gallery_profile_id ON gallery_items(profile_id);
