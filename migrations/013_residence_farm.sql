BEGIN;
CREATE TABLE IF NOT EXISTS residence_farm (
 owner_character_id uuid NOT NULL,
 building_id integer NOT NULL,
 kind text NOT NULL CHECK(kind IN ('crop','animal')),
 product text NOT NULL CHECK(product IN ('wheat','pumpkin','pig')),
 status text NOT NULL CHECK(status IN ('planted','growing','hungry','fed')),
 started_at timestamptz,
 ready_at timestamptz,
 fertilized boolean NOT NULL DEFAULT false,
 creative boolean NOT NULL DEFAULT false,
 PRIMARY KEY(owner_character_id,building_id),
 FOREIGN KEY(owner_character_id,building_id) REFERENCES residence_buildings(owner_character_id,building_id) ON DELETE CASCADE
);
INSERT INTO schema_migrations(version) VALUES(13) ON CONFLICT DO NOTHING;
COMMIT;
