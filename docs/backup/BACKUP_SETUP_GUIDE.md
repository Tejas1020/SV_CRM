# 🗄️ Data Backup Pipeline Setup Guide

## Overview

This guide will help you set up the complete data backup system that uses your Supabase service role key to export and store all CRM data.

---

## 🚀 Quick Setup (5 Minutes)

### Step 1: Create Supabase Storage Bucket

1. **Go to Supabase Dashboard**

   - Open your project: https://supabase.com/dashboard/project/ymzfaktdgcpoegmzclul

2. **Navigate to Storage**

   - Click on "Storage" in the left sidebar

3. **Create New Bucket**

   - Click "New bucket"
   - Bucket name: `crm-backups`
   - Make it **Public** (so you can download backups easily)
   - Click "Create bucket"

4. **Set Bucket Policies (Optional but Recommended)**

   - Go to "Policies" tab
   - Add policy for authenticated users:

   ```sql
   CREATE POLICY "Allow authenticated users to upload"
   ON storage.objects FOR INSERT
   WITH CHECK (bucket_id = 'crm-backups' AND auth.role() = 'authenticated');

   CREATE POLICY "Allow authenticated users to read"
   ON storage.objects FOR SELECT
   USING (bucket_id = 'crm-backups' AND auth.role() = 'authenticated');

   CREATE POLICY "Allow authenticated users to delete"
   ON storage.objects FOR DELETE
   USING (bucket_id = 'crm-backups' AND auth.role() = 'authenticated');
   ```

### Step 2: Verify Service Role Key

Your service role key is already configured in the app:

```
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InltemZha3RkZ2Nwb2VnbXpjbHVsIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MDU1NTU3NywiZXhwIjoyMDc2MTMxNTc3fQ.HIEuRjN8ZrI1qLcxzzhLhvfBb7-d76n7Co1KScCNDcM
```

This key is already in `lib/config/supabase_config.dart` and has full admin access.

### Step 3: Access the Backup Page

1. **Run your app**

   ```bash
   flutter run -d macos
   ```

2. **Login as Admin**

3. **Open Sidebar** and click on:
   - **"Data Backup & Export"** (new menu item at the bottom)

---

## 🎯 Features

### 1. **Create Backup**

- Exports all data from:
  - ✅ Leads (tblleads)
  - ✅ Staff (tblstaff)
  - ✅ Lead Statuses (tblleads_status)
  - ✅ Notes (tblnotes)
- Shows statistics (total records, leads, staff, etc.)

### 2. **Save to Supabase Storage**

- Uploads backup as JSON file to `crm-backups` bucket
- Generates timestamped filename: `backup_2025-10-24T14-30-00.json`
- Creates publicly accessible download link

### 3. **Copy to Clipboard**

- Copy entire backup as formatted JSON
- Can paste into any text editor or tool

### 4. **View All Backups**

- List all saved backups with:
  - Filename
  - Creation date/time
  - Size
- Delete old backups directly from UI

### 5. **Backup Statistics**

- Total number of backups
- Total storage used (MB)
- Latest backup info

---

## 📊 What Gets Backed Up?

### Complete Data Snapshot

```json
{
  "backup_metadata": {
    "timestamp": "2025-10-24T14:30:00.000Z",
    "version": "1.0",
    "total_records": 1250
  },
  "data": {
    "leads": [...],        // All lead records with full details
    "staff": [...],        // All staff/employee records
    "lead_statuses": [...], // All status definitions
    "notes": [...]         // All notes and interactions
  },
  "statistics": {
    "total_leads": 1000,
    "total_staff": 25,
    "total_statuses": 12,
    "total_notes": 213
  }
}
```

---

## 🔒 Security Features

1. **Service Role Key**

   - Uses admin-level access
   - Bypasses RLS policies
   - Full read/write access to all tables

2. **Authenticated Access Only**

   - Only admins can access backup page
   - Backup operations require authentication

3. **Audit Trail**
   - All backups are timestamped
   - Can track who created which backup

---

## 💾 Usage Scenarios

### 1. **Daily Backups**

```
1. Open backup page
2. Click "Create Backup"
3. Click "Save to Storage"
4. Done! Your data is safely backed up
```

### 2. **Export for Analysis**

```
1. Create backup
2. Click "Copy JSON to Clipboard"
3. Paste into Excel, Power BI, or data analysis tool
```

### 3. **Migration/Transfer**

```
1. Create backup from old system
2. Download JSON file
3. Import into new system
```

### 4. **Disaster Recovery**

```
1. Go to Supabase Storage
2. Download latest backup file
3. Use restore function (coming soon)
```

---

## 📁 Storage Structure

```
Supabase Storage
└── crm-backups/
    ├── backup_2025-10-24T08-00-00.json
    ├── backup_2025-10-23T20-30-15.json
    └── backup_2025-10-22T14-15-45.json
```

---

## 🛠️ Troubleshooting

### Error: "Bucket does not exist"

**Solution:** Create the `crm-backups` bucket in Supabase Storage (Step 1 above)

### Error: "Permission denied"

**Solution:**

- Make sure bucket is public, OR
- Add storage policies for authenticated users

### Error: "No data exported"

**Solution:**

- Check your service role key is correct
- Verify tables exist in database
- Check network connection

### Backups not showing in list

**Solution:**

- Refresh the page (click refresh icon)
- Check Supabase Storage directly
- Verify bucket name is `crm-backups`

---

## 🎨 UI Features

### Beautiful Design

- Modern gradient backgrounds
- Real-time statistics
- Progress indicators
- Success/error notifications

### User-Friendly

- One-click backup creation
- Visual feedback for all actions
- Clear error messages
- Backup preview before saving

---

## 📈 Best Practices

1. **Regular Backups**

   - Create daily backups (at least)
   - Keep last 7-30 days of backups
   - Delete old backups to save storage

2. **Verify Backups**

   - Occasionally download and check backup files
   - Verify data completeness

3. **Storage Management**

   - Monitor storage usage
   - Set up automatic cleanup policies
   - Archive old backups to external storage

4. **Testing**
   - Test restore process periodically
   - Verify backup integrity

---

## 🔮 Future Enhancements

- ✅ Export as CSV format
- ✅ Schedule automatic backups
- ✅ Email notifications for backups
- ✅ Restore from backup (one-click)
- ✅ Incremental backups (only changes)
- ✅ Backup compression
- ✅ Backup encryption

---

## 📞 Support

If you encounter any issues:

1. Check this guide thoroughly
2. Verify Supabase Storage setup
3. Check service role key permissions
4. Look at browser console for errors

---

## ✅ Checklist

- [ ] Created `crm-backups` bucket in Supabase Storage
- [ ] Made bucket public or added policies
- [ ] Verified service role key is correct
- [ ] Accessed backup page from admin sidebar
- [ ] Created first test backup
- [ ] Saved backup to storage
- [ ] Verified backup appears in storage
- [ ] Tested copy to clipboard function

---

**Congratulations!** 🎉 Your backup pipeline is now ready to use!

The system will automatically use your service role key to securely backup all your CRM data to Supabase Storage.

