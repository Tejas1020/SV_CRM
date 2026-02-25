# 🔧 Site Visits Database Fix Guide

## Problem

Getting error: `"new row violates row-level security policy for table 'tblsite_visits'"`

## ✅ Solution - Step by Step

### Step 1: Run the SQL Script in Supabase

1. **Open Supabase Dashboard**

   - Go to: https://supabase.com/dashboard
   - Select your project

2. **Open SQL Editor**

   - Click on **SQL Editor** in the left sidebar
   - Click **New Query** button

3. **Copy and Run the SQL**

   - Open the file: `assets/data/tblsite_visits.sql`
   - Copy ALL the contents
   - Paste into the Supabase SQL Editor
   - Click **Run** or press `Ctrl+Enter` (or `Cmd+Enter` on Mac)

4. **Verify Success**
   - You should see: "Success. No rows returned"
   - This means the table and policies were created successfully

### Step 2: Verify Table Creation

1. In Supabase Dashboard, click on **Table Editor**
2. You should see `tblsite_visits` in the list of tables
3. Click on it to view the structure

### Step 3: Verify RLS Policies

1. In Supabase Dashboard, click on **Authentication** → **Policies**
2. Find `tblsite_visits` table
3. You should see 4 policies:
   - `site_visits_select_policy` - For viewing visits
   - `site_visits_insert_policy` - For creating visits
   - `site_visits_update_policy` - For updating visits
   - `site_visits_delete_policy` - For deleting visits

### Step 4: Test the App

1. **Hot Restart your Flutter app** (not just hot reload)

   - Press `R` in the terminal where Flutter is running
   - Or restart the app completely

2. **Try to Schedule a Site Visit**

   - Go to "My Site Visits" page
   - Click "Schedule Visit" button
   - Fill in the form:
     - Client Name: Test Client
     - Client Contact: 1234567890
     - Property: Test Property
     - Date: Tomorrow
     - Time: 10:00 AM
     - Notes: Test visit
   - Click "Schedule Visit"

3. **Check Console Output**
   - Look for these logs in your terminal:
     ```
     🔵 Creating site visit with data:
        Employee ID: X
        Client: Test Client
     ...
     ✅ Site visit created successfully: [uuid]
     ```

## 🎯 What This Fix Does

### The SQL File Does 3 Things:

1. **Creates the Table** (if it doesn't exist)

   - Stores all site visit information
   - Links to employees via `employee_id`

2. **Sets Up Simple RLS Policies**

   - Allows ALL authenticated users to:
     - View visits (SELECT)
     - Create visits (INSERT)
     - Update visits (UPDATE)
     - Delete visits (DELETE)
   - No complex permission checks that could fail

3. **Creates Indexes and Triggers**
   - Makes queries faster
   - Auto-updates the `updated_at` timestamp

## 🔍 Troubleshooting

### Still Getting RLS Error?

**Option A: Disable RLS Temporarily (for testing)**

```sql
ALTER TABLE tblsite_visits DISABLE ROW LEVEL SECURITY;
```

**Option B: Check if policies exist**

```sql
SELECT * FROM pg_policies WHERE tablename = 'tblsite_visits';
```

**Option C: Recreate everything**

```sql
DROP TABLE IF EXISTS tblsite_visits CASCADE;
-- Then run the full SQL script again
```

### Error: "Could not find the table"

Run this to verify table exists:

```sql
SELECT * FROM information_schema.tables
WHERE table_schema = 'public'
AND table_name = 'tblsite_visits';
```

### Error: "Permission denied"

Make sure you're logged in with a valid account:

- Check: Supabase Dashboard → Authentication → Users
- Your email should be listed there
- Try logging out and back in to your app

## 📝 Notes

- The RLS policies are set to allow ALL authenticated users full access
- This is simplified for your use case (internal CRM)
- If you need more granular permissions later, we can add them
- The `employee_id` field references `tblstaff.staffid`

## 🆘 Need Help?

If you're still having issues:

1. Share the exact error message from the console
2. Share the output of this query:
   ```sql
   SELECT * FROM pg_policies WHERE tablename = 'tblsite_visits';
   ```
3. Check if your user is authenticated (check the auth token)

---

**Last Updated:** October 28, 2025

