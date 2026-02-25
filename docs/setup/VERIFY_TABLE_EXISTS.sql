-- ═══════════════════════════════════════════════════════════
-- STEP 1: VERIFY TABLE EXISTS
-- Run this in Supabase SQL Editor to check if table was created
-- ═══════════════════════════════════════════════════════════

-- Check if tblsite_visits table exists
SELECT EXISTS (
   SELECT FROM information_schema.tables 
   WHERE table_schema = 'public'
   AND table_name = 'tblsite_visits'
);

-- If the result is 'true' ✅ - Table exists
-- If the result is 'false' ❌ - Table does NOT exist, run MINIMAL_SETUP.sql

-- ═══════════════════════════════════════════════════════════
-- STEP 2: CHECK TABLE STRUCTURE
-- ═══════════════════════════════════════════════════════════

SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'tblsite_visits'
ORDER BY ordinal_position;

-- You should see columns:
-- id, employee_id, client_name, client_contact, property_interested, 
-- visit_date, visit_time, notes, status, created_at, updated_at

-- ═══════════════════════════════════════════════════════════
-- STEP 3: CHECK IF ANY DATA EXISTS
-- ═══════════════════════════════════════════════════════════

SELECT COUNT(*) as total_visits FROM tblsite_visits;

-- If you see a number > 0, data exists!
-- If you see 0, no visits have been saved yet

-- ═══════════════════════════════════════════════════════════
-- STEP 4: VIEW ALL VISITS (if any exist)
-- ═══════════════════════════════════════════════════════════

SELECT 
  id,
  employee_id,
  client_name,
  client_contact,
  property_interested,
  visit_date,
  visit_time,
  status,
  created_at
FROM tblsite_visits
ORDER BY created_at DESC
LIMIT 10;

-- This shows the last 10 visits created

-- ═══════════════════════════════════════════════════════════
-- STEP 5: CHECK RLS POLICIES (if needed)
-- ═══════════════════════════════════════════════════════════

SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd
FROM pg_policies
WHERE tablename = 'tblsite_visits';

-- Should show policies for SELECT, INSERT, UPDATE, DELETE

-- ═══════════════════════════════════════════════════════════
-- TROUBLESHOOTING: If table doesn't exist
-- ═══════════════════════════════════════════════════════════

-- Run this to create the table:
-- Copy and paste the entire contents of MINIMAL_SETUP.sql file

-- ═══════════════════════════════════════════════════════════


