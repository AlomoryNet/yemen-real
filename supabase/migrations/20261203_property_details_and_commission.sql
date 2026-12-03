-- Property type-specific details and public commission rate.
-- Rerunnable: safe to apply more than once.

ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS total_width NUMERIC(10, 2);

ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS total_length NUMERIC(10, 2);

ALTER TABLE public.properties
    ADD COLUMN IF NOT EXISTS commission_rate NUMERIC(5, 2);

COMMENT ON COLUMN public.properties.total_width IS
    'Total property width in metres; used for land/villa/house/shop and hybrid types.';

COMMENT ON COLUMN public.properties.total_length IS
    'Total property length in metres; used for land/villa/house/shop and hybrid types.';

COMMENT ON COLUMN public.properties.commission_rate IS
    'Public commission percentage configured by the lister; sale 0-10, rent 0-50.';

-- Replace any prior commission CHECK so the rule stays current and idempotent.
DO $$
DECLARE
    constraint_row RECORD;
BEGIN
    FOR constraint_row IN
        SELECT conname
        FROM pg_constraint
        WHERE conrelid = 'public.properties'::regclass
          AND contype = 'c'
          AND pg_get_constraintdef(oid) ILIKE '%commission_rate%'
    LOOP
        EXECUTE format('ALTER TABLE public.properties DROP CONSTRAINT %I', constraint_row.conname);
    END LOOP;
END $$;

ALTER TABLE public.properties
    ADD CONSTRAINT chk_properties_commission_rate
    CHECK (
        commission_rate IS NULL
        OR (
            commission_rate >= 0
            AND (
                (deal_type = 'sale' AND commission_rate <= 10)
                OR (deal_type = 'rent' AND commission_rate <= 50)
            )
        )
    );

CREATE TABLE IF NOT EXISTS public.property_rooms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    property_id UUID NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
    name TEXT,
    width_m NUMERIC(10, 2) NOT NULL CHECK (width_m > 0),
    length_m NUMERIC(10, 2) NOT NULL CHECK (length_m > 0),
    has_bathroom BOOLEAN NOT NULL DEFAULT FALSE,
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_property_rooms_property_id
    ON public.property_rooms(property_id);

ALTER TABLE public.property_rooms ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Property rooms viewable by everyone" ON public.property_rooms;
CREATE POLICY "Property rooms viewable by everyone"
ON public.property_rooms FOR SELECT
USING (true);

DROP POLICY IF EXISTS "Owners and admins can insert property rooms" ON public.property_rooms;
CREATE POLICY "Owners and admins can insert property rooms"
ON public.property_rooms FOR INSERT
TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1 FROM public.properties p
        WHERE p.id = property_id
          AND (p.owner_id = auth.uid() OR public.is_admin(auth.uid()))
    )
);

DROP POLICY IF EXISTS "Owners and admins can update property rooms" ON public.property_rooms;
CREATE POLICY "Owners and admins can update property rooms"
ON public.property_rooms FOR UPDATE
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.properties p
        WHERE p.id = property_id
          AND (p.owner_id = auth.uid() OR public.is_admin(auth.uid()))
    )
);

DROP POLICY IF EXISTS "Owners and admins can delete property rooms" ON public.property_rooms;
CREATE POLICY "Owners and admins can delete property rooms"
ON public.property_rooms FOR DELETE
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.properties p
        WHERE p.id = property_id
          AND (p.owner_id = auth.uid() OR public.is_admin(auth.uid()))
    )
);

GRANT SELECT ON public.property_rooms TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.property_rooms TO authenticated, service_role;

INSERT INTO public.platform_settings (key, value, description)
VALUES (
    'commission_rules',
    '{"max_sale_percent": 10, "max_rent_percent": 50}'::jsonb,
    'Public commission limits configurable by platform policy; sale 0-10%, rent 0-50%.'
)
ON CONFLICT (key) DO UPDATE
SET value = EXCLUDED.value,
    description = EXCLUDED.description;
