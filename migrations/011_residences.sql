BEGIN;
CREATE TABLE IF NOT EXISTS residences (
 owner_character_id uuid PRIMARY KEY REFERENCES characters(id) ON DELETE CASCADE,
 acquired_at timestamptz NOT NULL DEFAULT now(),
 size_m integer NOT NULL DEFAULT 32 CHECK(size_m=32)
);
CREATE TABLE IF NOT EXISTS residence_access (
 owner_character_id uuid NOT NULL REFERENCES residences(owner_character_id) ON DELETE CASCADE,
 guest_character_id uuid NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
 status text NOT NULL CHECK(status IN ('requested','authorized')),
 PRIMARY KEY(owner_character_id,guest_character_id),
 CHECK(owner_character_id<>guest_character_id)
);
INSERT INTO schema_migrations(version) VALUES(11) ON CONFLICT DO NOTHING;
COMMIT;
