BEGIN;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS gatherer jsonb NOT NULL DEFAULT '{"level":1,"xp":0}'::jsonb;
INSERT INTO schema_migrations(version) VALUES(8) ON CONFLICT DO NOTHING;
COMMIT;
