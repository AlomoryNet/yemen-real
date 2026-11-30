-- Property location precision: exact pin vs 100 m area radius.
-- Rerunnable: safe to apply more than once.

ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS location_type TEXT NOT NULL DEFAULT 'point';

ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS radius_meters INTEGER NOT NULL DEFAULT 0;

COMMENT ON COLUMN public.properties.location_type IS
    'Location precision mode: point (exact pin) or area (100 m radius circle).';

COMMENT ON COLUMN public.properties.radius_meters IS
    'Radius in metres for area locations; 0 for exact pins. The app uses 100.';