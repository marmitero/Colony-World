BEGIN;
ALTER TABLE residences ADD COLUMN IF NOT EXISTS next_building_id integer NOT NULL DEFAULT 0 CHECK(next_building_id>=0);
CREATE TABLE IF NOT EXISTS residence_buildings (
 owner_character_id uuid NOT NULL REFERENCES residences(owner_character_id) ON DELETE CASCADE,
 building_id integer NOT NULL CHECK(building_id>0),
 recipe text NOT NULL,
 x integer NOT NULL CHECK(x BETWEEN -15 AND 15),
 z integer NOT NULL CHECK(z BETWEEN -15 AND 15),
 rotation integer NOT NULL CHECK(rotation IN (0,90,180,270)),
 PRIMARY KEY(owner_character_id,building_id)
);
INSERT INTO schema_migrations(version) VALUES(12) ON CONFLICT DO NOTHING;
COMMIT;
