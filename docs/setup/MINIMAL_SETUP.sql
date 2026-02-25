-- ⚡ MINIMAL SETUP FOR SITE VISITS
-- This creates JUST the table, no RLS needed (using admin client)
-- Run this in Supabase SQL Editor

-- Create the table
CREATE TABLE IF NOT EXISTS tblsite_visits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id INTEGER NOT NULL,
    client_name TEXT NOT NULL,
    client_contact TEXT NOT NULL,
    property_interested TEXT NOT NULL,
    visit_date TIMESTAMP NOT NULL,
    visit_time TEXT,
    notes TEXT,
    status TEXT DEFAULT 'scheduled',
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_site_visits_employee ON tblsite_visits(employee_id);
CREATE INDEX IF NOT EXISTS idx_site_visits_date ON tblsite_visits(visit_date);
CREATE INDEX IF NOT EXISTS idx_site_visits_status ON tblsite_visits(status);

-- Auto-update timestamp trigger
CREATE OR REPLACE FUNCTION update_site_visits_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS site_visits_updated_at ON tblsite_visits;
CREATE TRIGGER site_visits_updated_at
    BEFORE UPDATE ON tblsite_visits
    FOR EACH ROW
    EXECUTE FUNCTION update_site_visits_updated_at();

-- That's it! No RLS needed since we're using service role key


