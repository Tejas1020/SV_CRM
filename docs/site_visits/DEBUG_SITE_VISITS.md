# 🐛 Debug Site Visits - Data Not Persisting Issue

## Problem

Site visits are not saving. After refresh, they disappear.

---

## ✅ STEP 1: Verify Table Exists in Supabase

### Option A: Using SQL Query

1. Open: https://supabase.com/dashboard
2. Go to: **SQL Editor** → **New Query**
3. Copy and paste from: `VERIFY_TABLE_EXISTS.sql` (STEP 1)
4. Click **RUN**
5. Result should be: `true`
   - ✅ If `true` → Table exists, go to Step 2
   - ❌ If `false` → **Table MISSING!** Run `MINIMAL_SETUP.sql` first!

### Option B: Using Table Editor

1. Open: https://supabase.com/dashboard
2. Click: **Table Editor** (left sidebar)
3. Look for: `tblsite_visits` in the list
   - ✅ If you see it → Go to Step 2
   - ❌ If missing → **Run `MINIMAL_SETUP.sql` first!**

---

## ✅ STEP 2: Check Console Logs (Most Important!)

After you try to create a site visit, look at your Flutter console/terminal.

### What to Look For:

#### ✅ **GOOD - Data is Saving:**

```
🔵 Creating site visit with data:
   Employee ID: 3
   Client: tejas
   Contact: 73353553
   Property: lodha
   Date: 2025-10-29T06:56:00.000Z
🔵 Insert data: {employee_id: 3, client_name: tejas, ...}
✅ Site visit created successfully: a1b2c3d4-e5f6-7890-abcd-ef1234567890
```

Then when page loads:

```
🔄 Loading visits for employee 3...
🔄 Filter: upcoming
🔍 Fetching upcoming visits for employee ID: 3
📦 Upcoming visits response: [{id: a1b2c3d4..., client_name: tejas, ...}]
📦 Found 1 upcoming visits
✅ Loaded 1 visits
📋 First visit: tejas - 2025-10-29 06:56:00.000Z
```

#### ❌ **BAD - Table Doesn't Exist:**

```
❌ Error creating visit: PostgrestException(message: relation "public.tblsite_visits" does not exist)
```

**FIX:** Run `MINIMAL_SETUP.sql` in Supabase!

#### ❌ **BAD - RLS Policy Error:**

```
❌ Error creating visit: PostgrestException(message: new row violates row-level security policy)
```

**FIX:** Service should be using `adminClient`. Check `site_visits_service.dart` line 6

#### ❌ **BAD - Data Saves But Doesn't Load:**

```
✅ Site visit created successfully: a1b2c3d4...
...
🔄 Loading visits...
📦 Found 0 upcoming visits  ← This is the problem!
```

**Possible causes:**

1. Visit date is in the past (filter is "upcoming")
2. Status is not "scheduled"
3. Employee ID mismatch

---

## ✅ STEP 3: Test with "All" Filter

1. After creating a visit, change filter to **"All"** (not just "Upcoming")
2. Check if visit appears
3. If it appears in "All" but not "Upcoming":
   - The visit date might be in the past
   - Or the status might not be "scheduled"

---

## ✅ STEP 4: Manually Check Supabase Database

1. Open: https://supabase.com/dashboard
2. Go to: **Table Editor** → `tblsite_visits`
3. Check if any rows exist
4. Look at the data:
   - `employee_id` - Should match your user's staffid
   - `visit_date` - Should be in the future
   - `status` - Should be "scheduled"
   - `created_at` - Should be recent

---

## ✅ STEP 5: Common Issues & Fixes

### Issue 1: Table Doesn't Exist

**Symptoms:** Error mentions "relation does not exist"  
**Fix:** Run `MINIMAL_SETUP.sql` in Supabase SQL Editor

### Issue 2: RLS Policy Blocking

**Symptoms:** "row-level security policy" error  
**Fix:** Service should use `adminClient` (already done)

### Issue 3: Data Saves But Doesn't Show

**Symptoms:** Success message but list is empty  
**Possible Causes:**

- Visit date is in the past (use "All" filter to check)
- Wrong employee_id
- Status is not "scheduled"

### Issue 4: Service Role Key Not Working

**Symptoms:** Still getting permission errors with adminClient  
**Fix:** Check `lib/config/supabase_config.dart`:

```dart
static const String supabaseServiceRoleKey = 'your-service-role-key';
```

Make sure this key is correct from Supabase Dashboard → Settings → API

---

## 🧪 STEP 6: Quick Test

1. **Create a test visit**

   - Client: Test
   - Contact: 1234567890
   - Property: Test Property
   - Date: Tomorrow
   - Time: 10:00 AM
   - Notes: Test

2. **Watch console output** - Save all the logs

3. **Check database directly:**

   - Go to Supabase → Table Editor → tblsite_visits
   - See if the row exists

4. **Try "All" filter** - Does it show up there?

---

## 📋 STEP 7: Share Debug Info

If still not working, share these from console:

1. The CREATE logs (🔵 lines)
2. The LOAD logs (🔄 and 📦 lines)
3. Any error messages (❌ lines)
4. Screenshot of Supabase Table Editor showing the table

---

## 🚀 Quick Fix Checklist

- [ ] Run `VERIFY_TABLE_EXISTS.sql` - Result is `true`
- [ ] Service uses `adminClient` (check line 6 of `site_visits_service.dart`)
- [ ] Try creating a visit and watch console
- [ ] Look for "✅ Site visit created successfully"
- [ ] Change filter to "All" and check if visit shows
- [ ] Check Supabase Table Editor for the actual data
- [ ] Visit date is in the FUTURE (not past)
- [ ] Status is "scheduled"

---

## 💡 Most Likely Issue

**99% of the time, it's one of these:**

1. ❌ Table was never created → Run `MINIMAL_SETUP.sql`
2. ❌ Visit date is in the past → Use "All" filter to see it
3. ❌ Employee ID doesn't match → Check console logs

---

**Run the app now, try to create a visit, and copy ALL the console output here!**

