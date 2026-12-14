CREATE TABLE IF NOT EXISTS public.t_place_decoder (
    osm_id BIGINT PRIMARY KEY,
    lon DOUBLE PRECISION,
    lat DOUBLE PRECISION,
    name VARCHAR(255),
    name_en VARCHAR(255),
    name_zh VARCHAR(255),
    place VARCHAR(100),
    amenity VARCHAR(100),
    tourism VARCHAR(100),
    shop VARCHAR(100),
    highway VARCHAR(100),
    admin_level INTEGER
);

CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name ON public.t_place_decoder (name);
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name_en ON public.t_place_decoder (name_en);
CREATE INDEX IF NOT EXISTS idx_t_place_decoder_name_zh ON public.t_place_decoder (name_zh);
