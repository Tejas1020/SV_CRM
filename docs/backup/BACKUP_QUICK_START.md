# 🚀 Backup Pipeline - Quick Start

## Setup (2 Minutes)

### 1. Create Storage Bucket

```
1. Go to: https://supabase.com/dashboard/project/ymzfaktdgcpoegmzclul
2. Click: Storage → New bucket
3. Name: crm-backups
4. Make it: Public ✅
5. Click: Create bucket
```

### 2. Access Backup Page

```
1. Run: flutter run -d macos
2. Login as Admin
3. Open sidebar → "Data Backup & Export"
```

## Usage (30 Seconds)

### Create & Save Backup

```
1. Click "Create Backup" (wait for green checkmark)
2. Click "Save to Storage"
3. Done! ✅
```

### Copy Backup to Clipboard

```
1. Click "Create Backup"
2. Click "Copy JSON to Clipboard"
3. Paste anywhere (Excel, text editor, etc.)
```

## What's Backed Up?

- ✅ All Leads
- ✅ All Staff/Employees
- ✅ All Lead Statuses
- ✅ All Notes

## Features

- 📊 Real-time statistics
- 💾 Save to Supabase Storage
- 📋 Copy to clipboard
- 🗑️ Delete old backups
- 📁 View all saved backups

## Service Key (Already Configured)

```
Uses your service role key for full access:
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

## Storage Location

```
Supabase Storage → crm-backups bucket
Files: backup_YYYY-MM-DDTHH-MM-SS.json
```

## Troubleshooting

- **No bucket error?** → Create `crm-backups` bucket (Step 1)
- **Permission denied?** → Make bucket public
- **No backups showing?** → Click refresh icon
- **Can't save?** → Check internet connection

---

**That's it!** Your complete backup pipeline is ready. 🎉

See `BACKUP_SETUP_GUIDE.md` for detailed documentation.

