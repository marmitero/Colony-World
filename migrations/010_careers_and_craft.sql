BEGIN;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS careers jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS craft_ready_at timestamptz;
INSERT INTO schema_migrations(version) VALUES(10) ON CONFLICT DO NOTHING;
COMMIT;
