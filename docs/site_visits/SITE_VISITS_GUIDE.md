# 📅 Site Visit Management System

## Overview

The Site Visit Management System allows employees to schedule and track upcoming client site visits, while admins can view all visits across the entire team.

---

## 🎯 Features

### For Employees:

- ✅ Schedule new client site visits
- 📋 View upcoming visits
- 🔍 Filter visits (Today, Upcoming, All)
- ✏️ Update visit details
- ✓ Mark visits as completed
- ❌ Cancel visits
- 🗑️ Delete visits

### For Admins:

- 👥 View all employee site visits
- 🔍 Search by client, employee, or property
- 📊 See visits grouped by employee
- 📈 Filter by date range (Upcoming, All)
- 📱 Access through dedicated sidebar menu

---

## 📚 Database Setup

### Step 1: Create the Site Visits Table

Run the following SQL in your **Supabase SQL Editor**:

```sql
-- Run this script: supabase_site_visits_table.sql
```

This creates:

- `tblsite_visits` table
- Indexes for performance
- Row Level Security (RLS) policies
- Automatic timestamp updates

### Step 2: Verify Table Creation

In Supabase Dashboard:

1. Go to **Database** → **Tables**
2. Look for `tblsite_visits`
3. Verify columns:
   - `id` (UUID, Primary Key)
   - `employee_id` (Integer, FK to tblstaff)
   - `client_name` (Text)
   - `client_contact` (Text)
   - `property_interested` (Text)
   - `visit_date` (Timestamp)
   - `visit_time` (Text)
   - `notes` (Text, Optional)
   - `status` (Text: scheduled, completed, cancelled, rescheduled)
   - `created_at` (Timestamp)
   - `updated_at` (Timestamp)

---

## 👤 Employee Usage Guide

### Accessing Site Visits

1. **Login** to your employee account
2. Tap the **☰ Menu** icon in the top-left corner
3. Select **"My Site Visits"** from the sidebar

### Scheduling a New Visit

1. On the Site Visits page, tap the **"+ Schedule Visit"** button
2. Fill in the required details:
   - **Client Name**: Full name of the client
   - **Client Contact**: Phone number or email
   - **Property Interested In**: Property name or address
   - **Visit Date**: Select from calendar
   - **Visit Time**: Select time
   - **Notes** (Optional): Any additional information
3. Tap **"Schedule Visit"** to save

### Managing Visits

**Filter Visits:**

- **Today**: Shows only today's scheduled visits
- **Upcoming**: Shows all future scheduled visits
- **All**: Shows all visits (past and future)

**Update Visit Status:**

- **Complete**: Mark a visit as completed
- **Cancel**: Cancel a scheduled visit
- **Delete**: Remove a visit permanently

---

## 👨‍💼 Admin Usage Guide

### Accessing All Site Visits

1. **Login** to your admin account
2. Tap the **☰ Menu** icon in the top-left corner
3. Select **"All Site Visits"** from the sidebar

### Viewing Employee Visits

The All Site Visits page displays:

- **Grouped by Employee**: Visits organized by staff member
- **Employee Avatar**: First letter of employee name
- **Visit Count**: Number of visits per employee
- **Search Bar**: Search by client, employee, or property

### Search & Filter

**Search Options:**

- Type client name
- Type employee name
- Type property name
- Results update in real-time

**Filter Options:**

- **Upcoming**: Only future scheduled visits
- **All**: All visits (past and future)

---

## 🎨 UI Features

### Employee Side

- **Beautiful Gradient Background**: Prism-style purple gradient
- **Filter Chips**: Quick access to Today/Upcoming/All
- **Status Badges**: Color-coded visit status indicators
- **Floating Action Button**: Easy access to schedule new visits
- **Interactive Cards**: Tap to view details, manage actions

### Admin Side

- **Employee Sections**: Visits organized by team member
- **Real-time Search**: Instant filtering as you type
- **Status Overview**: See all visits at a glance
- **Clean Layout**: Modern Material Design

---

## 📊 Visit Status Types

| Status          | Color     | Meaning                      |
| --------------- | --------- | ---------------------------- |
| **Scheduled**   | 🟢 Green  | Visit is planned             |
| **Completed**   | 🔵 Blue   | Visit successfully completed |
| **Cancelled**   | 🔴 Red    | Visit was cancelled          |
| **Rescheduled** | 🟠 Orange | Visit date changed           |

---

## 🔒 Security & Permissions

### Row Level Security (RLS)

- **Employees**: Can only see and manage their own visits
- **Admins**: Can view all visits (read-only on this page)

### Data Privacy

- All visits are tied to authenticated users
- Foreign key constraints ensure data integrity
- Automatic cleanup when staff member is deleted

---

## 🚀 Technical Architecture

### Models

- **`SiteVisit`** (`lib/models/site_visit.dart`)
  - Complete visit data model
  - Helper methods (isUpcoming, isPast, isToday)
  - Status color mapping
  - Formatted date strings

### Services

- **`SiteVisitsService`** (`lib/services/site_visits_service.dart`)
  - `getEmployeeVisits()` - Get all visits for an employee
  - `getUpcomingVisits()` - Get future visits
  - `getAllVisits()` - Admin: Get all visits with employee details
  - `createVisit()` - Schedule new visit
  - `updateVisit()` - Modify visit details
  - `deleteVisit()` - Remove visit
  - `markAsCompleted()` - Update status to completed
  - `markAsCancelled()` - Update status to cancelled

### Pages

- **`MySiteVisitsPage`** (`lib/pages/my_site_visits_page.dart`)
  - Employee view and management
  - Schedule new visits
  - Filter and search
- **`AllSiteVisitsPage`** (`lib/pages/all_site_visits_page.dart`)
  - Admin overview
  - Group by employee
  - Search functionality

---

## 🛠️ Troubleshooting

### "Unable to load employee info" Error

**Cause**: Employee data not found in database
**Solution**:

1. Ensure employee is properly registered in `tblstaff`
2. Check that leads are assigned to the employee
3. Verify employee has proper authentication

### "Bucket not found" Error

**Cause**: Trying to store data before Supabase Storage is set up
**Solution**: This shouldn't affect site visits (no storage used)

### Visits Not Showing

**Cause**: RLS policies may be blocking access
**Solution**:

1. Verify RLS policies are created (check SQL script)
2. Ensure user is authenticated
3. Check employee_id matches logged-in user

### Date/Time Format Issues

**Cause**: Timezone or locale differences
**Solution**:

- App uses UTC for storage
- Display converts to local time
- Ensure device date/time is correct

---

## 📈 Best Practices

### For Employees:

1. **Schedule visits in advance** - Don't wait until the last minute
2. **Add detailed notes** - Include property details, client preferences
3. **Update status promptly** - Mark visits as completed/cancelled immediately
4. **Use contact info** - Store accurate phone/email for follow-ups

### For Admins:

1. **Regular monitoring** - Check daily for team schedule overview
2. **Filter strategically** - Use "Upcoming" to focus on what matters
3. **Search efficiently** - Use property or client name for quick lookup
4. **Team coordination** - Share insights with team members

---

## 🔄 Integration with Other Features

### Linked to Lead Management:

- Site visits complement lead tracking
- Can reference lead properties in visit details
- Client contact info matches lead database

### Staff Management:

- Visits tied to staff members from `tblstaff`
- Admin can see productivity through visit counts
- Foreign key ensures data consistency

---

## 📞 Support

For issues or questions:

1. Check this documentation first
2. Verify Supabase table setup
3. Review console logs for errors
4. Contact your system administrator

---

## 🎉 Quick Start Checklist

- [ ] Run `supabase_site_visits_table.sql` in Supabase
- [ ] Verify table creation in Supabase Dashboard
- [ ] Test employee login
- [ ] Schedule a test visit
- [ ] Verify admin can see all visits
- [ ] Test filtering and search
- [ ] Mark a visit as completed
- [ ] Delete a test visit

**🎊 You're all set! Happy scheduling!**

---

_Last Updated: October 24, 2025_
_Version: 1.0_



