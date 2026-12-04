-- Property rooms type (room/bathroom), villa levels, area_sqm nullable.
-- Rerunnable: safe to apply more than once.

-- properties.number_of_levels
ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS number_of_levels INT;

COMMENT ON COLUMN public.properties.number_of_levels IS
    'Optional number of levels/floors for villa/house types.';

-- properties.area_sqm: keep column but make nullable (UI uses total W×L).
ALTER TABLE public.properties
    ALTER COLUMN area_sqm DROP NOT NULL;

-- Replace area_sqm check constraint to allow NULL.
DO $$
DECLARE
    constraint_row RECORD;
BEGIN
    FOR constraint_row IN
        SELECT conname
        FROM pg_constraint
        WHERE conrelid = 'public.properties'::regclass
          AND contype = 'c'
          AND pg_get_constraintdef(oid) ILIKE '%area_sqm%'
    LOOP
        EXECUTE format('ALTER TABLE public.properties DROP CONSTRAINT %I', constraint_row.conname);
    END LOOP;
END $$;

ALTER TABLE public.properties
    ADD CONSTRAINT chk_properties_area_sqm
    CHECK (area_sqm IS NULL OR area_sqm > 0);

-- property_rooms.type
ALTER TABLE public.property_rooms
    ADD COLUMN IF NOT EXISTS type TEXT NOT NULL DEFAULT 'room';

DO $$
DECLARE
    constraint_row RECORD;
BEGIN
    FOR constraint_row IN
        SELECT conname
        FROM pg_constraint
        WHERE conrelid = 'public.property_rooms'::regclass
          AND contype = 'c'
          AND pg_get_constraintdef(oid) ILIKE '%type%'
          AND pg_get_constraintdef(oid) ILIKE '%room%'
    LOOP
        EXECUTE format('ALTER TABLE public.property_rooms DROP CONSTRAINT %I', constraint_row.conname);
    END LOOP;
END $$;

ALTER TABLE public.property_rooms
    ADD CONSTRAINT chk_property_rooms_type
    CHECK (type IN ('room', 'bathroom'));

-- property_rooms dimensions: optional (bathrooms may omit W×L).
ALTER TABLE public.property_rooms
    ALTER COLUMN width_m DROP NOT NULL;

ALTER TABLE public.property_rooms
    ALTER COLUMN length_m DROP NOT NULL;

DO $$
DECLARE
    constraint_row RECORD;
BEGIN
    FOR constraint_row IN
        SELECT conname
        FROM pg_constraint
        WHERE conrelid = 'public.property_rooms'::regclass
          AND contype = 'c'
          AND (pg_get_constraintdef(oid) ILIKE '%width_m%'
               OR pg_get_constraintdef(oid) ILIKE '%length_m%')
    LOOP
        EXECUTE format('ALTER TABLE public.property_rooms DROP CONSTRAINT %I', constraint_row.conname);
    END LOOP;
END $$;

ALTER TABLE public.property_rooms
    ADD CONSTRAINT chk_property_rooms_width_m
    CHECK (width_m IS NULL OR width_m > 0);

ALTER TABLE public.property_rooms
    ADD CONSTRAINT chk_property_rooms_length_m
    CHECK (length_m IS NULL OR length_m > 0);

-- Migrate legacy has_bathroom flag into a bathroom-type room row (idempotent).
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'property_rooms' AND column_name = 'has_bathroom'
    ) THEN
        INSERT INTO public.property_rooms (property_id, name, type, width_m, length_m, sort_order)
        SELECT r.property_id, NULL, 'bathroom', NULL, NULL, r.sort_order + 1000
        FROM public.property_rooms r
        WHERE r.has_bathroom = TRUE
          AND r.type = 'room'
          AND NOT EXISTS (
              SELECT 1 FROM public.property_rooms b
              WHERE b.property_id = r.property_id AND b.type = 'bathroom' AND b.sort_order = r.sort_order + 1000
          );

        ALTER TABLE public.property_rooms DROP COLUMN has_bathroom;
    END IF;
END $$;