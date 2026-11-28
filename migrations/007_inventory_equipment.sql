BEGIN;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS equipment jsonb;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS potion_ready_at timestamptz;
INSERT INTO schema_migrations(version) VALUES(7) ON CONFLICT DO NOTHING;
COMMIT;
