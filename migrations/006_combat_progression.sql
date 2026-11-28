BEGIN;
ALTER TABLE characters ADD COLUMN IF NOT EXISTS progression jsonb NOT NULL DEFAULT '{"xp":0,"points":0,"attributes":{"strength":10,"agility":10,"intelligence":10,"vitality":10,"spirit":10}}'::jsonb;
INSERT INTO schema_migrations(version) VALUES(6) ON CONFLICT DO NOTHING;
COMMIT;
