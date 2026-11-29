-- Prepared schema for the eventual PostgreSQL adapter; local vertical slice uses roster JSON.
BEGIN;
CREATE TABLE IF NOT EXISTS world_checkpoints (
    world_id text PRIMARY KEY,
    revision bigint NOT NULL DEFAULT 0 CHECK (revision >= 0),
    payload jsonb NOT NULL CHECK (jsonb_typeof(payload) = 'object'),
    updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO schema_migrations(version) VALUES(9) ON CONFLICT DO NOTHING;
COMMIT;
