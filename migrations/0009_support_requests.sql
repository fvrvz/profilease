CREATE TABLE IF NOT EXISTS support_requests (
  id TEXT PRIMARY KEY,
  profile_id TEXT NOT NULL,
  profile_name TEXT NOT NULL,
  profile_email TEXT NOT NULL,
  profile_phone TEXT,
  topic TEXT NOT NULL,
  preferred_contact TEXT NOT NULL DEFAULT 'email',
  domain_ideas TEXT,
  message TEXT,
  status TEXT NOT NULL DEFAULT 'open',
  created_at TEXT DEFAULT CURRENT_TIMESTAMP
);
