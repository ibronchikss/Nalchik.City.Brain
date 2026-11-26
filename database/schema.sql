CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS unaccent;

CREATE TABLE IF NOT EXISTS data_sources (
  id BIGSERIAL PRIMARY KEY,
  source_name TEXT NOT NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('osm','government_open_data','survey','partner','user_report','other')),
  source_url TEXT,
  license_name TEXT NOT NULL,
  license_url TEXT,
  attribution_text TEXT,
  terms_checked_at TIMESTAMPTZ,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS map_objects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id BIGINT REFERENCES data_sources(id),
  source_ref TEXT,
  osm_type TEXT,
  osm_id BIGINT,
  category TEXT NOT NULL,
  subcategory TEXT,
  name TEXT NOT NULL,
  name_ru TEXT,
  name_local TEXT,
  alt_names TEXT[],
  address TEXT,
  city TEXT,
  region TEXT,
  phone TEXT,
  website TEXT,
  opening_hours TEXT,
  accessibility JSONB NOT NULL DEFAULT '{}'::jsonb,
  attributes JSONB NOT NULL DEFAULT '{}'::jsonb,
  geom GEOMETRY(Point, 4326) NOT NULL,
  verification_status TEXT NOT NULL DEFAULT 'unverified'
    CHECK (verification_status IN ('unverified','needs_review','verified','rejected','closed')),
  verified_at TIMESTAMPTZ,
  created_by TEXT,
  updated_by TEXT,
  evidence_note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (osm_type, osm_id)
);
CREATE INDEX IF NOT EXISTS map_objects_geom_gix ON map_objects USING GIST (geom);
CREATE INDEX IF NOT EXISTS map_objects_category_idx ON map_objects (category, subcategory);
CREATE INDEX IF NOT EXISTS map_objects_name_trgm_idx ON map_objects USING GIN (name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS map_objects_name_ru_trgm_idx ON map_objects USING GIN (name_ru gin_trgm_ops);
CREATE INDEX IF NOT EXISTS map_objects_status_idx ON map_objects (verification_status);

CREATE TABLE IF NOT EXISTS road_segments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  source_id BIGINT REFERENCES data_sources(id),
  source_ref TEXT,
  name TEXT,
  name_ru TEXT,
  road_class TEXT NOT NULL,
  surface TEXT,
  access TEXT,
  oneway BOOLEAN,
  maxspeed_kmh SMALLINT,
  toll BOOLEAN NOT NULL DEFAULT false,
  seasonal BOOLEAN NOT NULL DEFAULT false,
  restrictions JSONB NOT NULL DEFAULT '{}'::jsonb,
  geom GEOMETRY(LineString, 4326) NOT NULL,
  verified_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS road_segments_geom_gix ON road_segments USING GIST (geom);
CREATE INDEX IF NOT EXISTS road_segments_toll_idx ON road_segments (toll);

CREATE TABLE IF NOT EXISTS object_revisions (
  id BIGSERIAL PRIMARY KEY,
  object_id UUID NOT NULL REFERENCES map_objects(id) ON DELETE CASCADE,
  changed_by TEXT,
  change_type TEXT NOT NULL,
  before_data JSONB,
  after_data JSONB,
  changed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS user_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  object_id UUID REFERENCES map_objects(id),
  report_type TEXT NOT NULL,
  message TEXT,
  proposed_data JSONB,
  status TEXT NOT NULL DEFAULT 'new',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  resolved_at TIMESTAMPTZ
);
