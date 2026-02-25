-- ONE-TIME SETUP: Run this ONCE in Supabase SQL Editor
-- This saves your Facebook token permanently!

-- Step 1: Create settings table (if it doesn't exist)
CREATE TABLE IF NOT EXISTS public.tblsettings (
    id BIGSERIAL PRIMARY KEY,
    key VARCHAR(255) UNIQUE NOT NULL,
    value TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Step 2: Create index for faster lookups
CREATE INDEX IF NOT EXISTS idx_tblsettings_key ON public.tblsettings(key);

-- Step 3: Save your Facebook token (replaces if exists)
INSERT INTO public.tblsettings (key, value, updated_at)
VALUES (
    'facebook_access_token',
    'EAA495WUZCgP8BPZBtMTrj61X7dFha0UYYyV7tC8AMiV7ifIU5ZBrcIx8277QI3bWsHgZAIG0g0zmu7hm2HFOEQifjJEw4cZBB2XGdb18XZCsQzhrU1U12OOc74cSCavOzZBVRu6h0IUuCSZBWMewMPkKmcYYHmZCj8isNUuCZAxxnfAawkZBNP3OnFXX6s9F2MnbmSXUhdMHtnB5COeuRDEc4pZAL5PKjJGvA5cV6dANJPfneZCzLZBWUZD',
    CURRENT_TIMESTAMP
)
ON CONFLICT (key) 
DO UPDATE SET 
    value = EXCLUDED.value,
    updated_at = CURRENT_TIMESTAMP;

-- Step 4: Enable Row Level Security
ALTER TABLE public.tblsettings ENABLE ROW LEVEL SECURITY;

-- Step 5: Create policies for access
DROP POLICY IF EXISTS "Allow all for service role" ON public.tblsettings;
DROP POLICY IF EXISTS "Allow authenticated users to read settings" ON public.tblsettings;
DROP POLICY IF EXISTS "Allow authenticated users to update settings" ON public.tblsettings;
DROP POLICY IF EXISTS "Allow authenticated users to insert settings" ON public.tblsettings;

CREATE POLICY "Allow all for service role"
ON public.tblsettings
FOR ALL
TO service_role
USING (true)
WITH CHECK (true);

CREATE POLICY "Allow authenticated users to read settings"
ON public.tblsettings
FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Allow authenticated users to update settings"
ON public.tblsettings
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

CREATE POLICY "Allow authenticated users to insert settings"
ON public.tblsettings
FOR INSERT
TO authenticated
WITH CHECK (true);

-- Verify the token was saved
SELECT * FROM public.tblsettings WHERE key = 'facebook_access_token';


