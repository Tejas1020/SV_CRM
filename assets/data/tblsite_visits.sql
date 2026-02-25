-- Site Visits Table for CRM
-- This matches the structure of other tables in your system
-- Run this in Supabase SQL Editor

-- Drop existing table if you need to recreate it
-- DROP TABLE IF EXISTS tblsite_visits CASCADE;

-- Create the site visits table
CREATE TABLE IF NOT EXISTS tblsite_visits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id INTEGER NOT NULL,
    client_name TEXT NOT NULL,
    client_contact TEXT NOT NULL,
    property_interested TEXT NOT NULL,
    visit_date TIMESTAMP NOT NULL,
    visit_time TEXT,
    notes TEXT,
    status TEXT DEFAULT 'scheduled' CHECK (status IN ('scheduled', 'completed', 'cancelled', 'rescheduled')),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Add foreign key constraint (optional, remove if causes issues)
-- ALTER TABLE tblsite_visits 
-- ADD CONSTRAINT fk_employee 
-- FOREIGN KEY (employee_id) REFERENCES tblstaff(staffid) ON DELETE CASCADE;

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_site_visits_employee ON tblsite_visits(employee_id);
CREATE INDEX IF NOT EXISTS idx_site_visits_date ON tblsite_visits(visit_date);
CREATE INDEX IF NOT EXISTS idx_site_visits_status ON tblsite_visits(status);

-- Enable Row Level Security
ALTER TABLE tblsite_visits ENABLE ROW LEVEL SECURITY;

-- Drop all existing policies first to avoid conflicts
DROP POLICY IF EXISTS "Employees can manage their own visits" ON tblsite_visits;
DROP POLICY IF EXISTS "Authenticated users can view all visits" ON tblsite_visits;
DROP POLICY IF EXISTS "Allow authenticated users to view visits" ON tblsite_visits;
DROP POLICY IF EXISTS "Allow authenticated users to create visits" ON tblsite_visits;
DROP POLICY IF EXISTS "Allow users to update their own visits" ON tblsite_visits;
DROP POLICY IF EXISTS "Allow users to delete their own visits" ON tblsite_visits;

-- SIMPLIFIED RLS POLICIES THAT ACTUALLY WORK

-- Policy 1: Allow ALL authenticated users to SELECT (view) any visit
CREATE POLICY "site_visits_select_policy"
ON tblsite_visits
FOR SELECT
TO authenticated
USING (true);

-- Policy 2: Allow ALL authenticated users to INSERT (create) visits
CREATE POLICY "site_visits_insert_policy"
ON tblsite_visits
FOR INSERT
TO authenticated
WITH CHECK (true);

-- Policy 3: Allow ALL authenticated users to UPDATE any visit
CREATE POLICY "site_visits_update_policy"
ON tblsite_visits
FOR UPDATE
TO authenticated
USING (true)
WITH CHECK (true);

-- Policy 4: Allow ALL authenticated users to DELETE any visit
CREATE POLICY "site_visits_delete_policy"
ON tblsite_visits
FOR DELETE
TO authenticated
USING (true);

-- Create trigger function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_site_visits_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Drop trigger if exists and create new one
DROP TRIGGER IF EXISTS site_visits_updated_at ON tblsite_visits;
CREATE TRIGGER site_visits_updated_at
    BEFORE UPDATE ON tblsite_visits
    FOR EACH ROW
    EXECUTE FUNCTION update_site_visits_updated_at();

-- Add comments for documentation
COMMENT ON TABLE tblsite_visits IS 'Stores site visit schedules for clients';
COMMENT ON COLUMN tblsite_visits.employee_id IS 'Reference to staff member (staffid from tblstaff)';
COMMENT ON COLUMN tblsite_visits.client_name IS 'Name of the client visiting';
COMMENT ON COLUMN tblsite_visits.client_contact IS 'Phone number or email of client';
COMMENT ON COLUMN tblsite_visits.property_interested IS 'Property the client is interested in';
COMMENT ON COLUMN tblsite_visits.visit_date IS 'Date and time of scheduled visit';
COMMENT ON COLUMN tblsite_visits.status IS 'Visit status: scheduled, completed, cancelled, rescheduled';

-- Insert sample data for testing (optional - remove after testing)
-- INSERT INTO tblsite_visits (employee_id, client_name, client_contact, property_interested, visit_date, visit_time, notes, status)
-- VALUES 
-- (1, 'Test Client', '1234567890', 'Test Property', NOW() + INTERVAL '1 day', '10:00 AM', 'Test visit', 'scheduled');


