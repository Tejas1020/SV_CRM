import 'dart:convert';
import '../config/supabase_config.dart';

/// Service for backing up and exporting CRM data
class DataBackupService {
  static final _adminClient = SupabaseConfig.adminClient;

  /// Export all leads data
  static Future<List<Map<String, dynamic>>> exportAllLeads() async {
    try {
      final response = await _adminClient
          .from('tblleads')
          .select('*')
          .order('dateadded', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error exporting leads: $e');
      rethrow;
    }
  }

  /// Export all staff/employees data
  static Future<List<Map<String, dynamic>>> exportAllStaff() async {
    try {
      final response = await _adminClient
          .from('tblstaff')
          .select('*')
          .order('firstname');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error exporting staff: $e');
      rethrow;
    }
  }

  /// Export all lead statuses
  static Future<List<Map<String, dynamic>>> exportLeadStatuses() async {
    try {
      final response = await _adminClient
          .from('tblleads_status')
          .select('*')
          .order('statusorder');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error exporting lead statuses: $e');
      rethrow;
    }
  }

  /// Export all notes
  static Future<List<Map<String, dynamic>>> exportAllNotes() async {
    try {
      final response = await _adminClient
          .from('tblnotes')
          .select('*')
          .order('dateadded', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error exporting notes: $e');
      rethrow;
    }
  }

  /// Export complete database backup
  static Future<Map<String, dynamic>> exportCompleteBackup() async {
    try {
      final leads = await exportAllLeads();
      final staff = await exportAllStaff();
      final statuses = await exportLeadStatuses();
      final notes = await exportAllNotes();

      final backup = {
        'backup_metadata': {
          'timestamp': DateTime.now().toIso8601String(),
          'version': '1.0',
          'total_records':
              leads.length + staff.length + statuses.length + notes.length,
        },
        'data': {
          'leads': leads,
          'staff': staff,
          'lead_statuses': statuses,
          'notes': notes,
        },
        'statistics': {
          'total_leads': leads.length,
          'total_staff': staff.length,
          'total_statuses': statuses.length,
          'total_notes': notes.length,
        },
      };

      return backup;
    } catch (e) {
      print('Error creating complete backup: $e');
      rethrow;
    }
  }

  /// Generate folder name based on timestamp
  static String _generateFolderName(DateTime timestamp) {
    final year = timestamp.year;
    final month = timestamp.month.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final second = timestamp.second.toString().padLeft(2, '0');
    return 'backup_$year-$month-$day\_$hour-$minute-$second';
  }

  /// Save backup to Supabase Storage (with folder organization)
  static Future<Map<String, dynamic>> saveBackupToStorage(
    Map<String, dynamic> backupData, {
    String? folderPath,
  }) async {
    try {
      final timestamp = DateTime.now();
      final folder = folderPath ?? _generateFolderName(timestamp);
      final fileName = 'complete_backup.json';
      final filePath = '$folder/$fileName';
      final jsonData = jsonEncode(backupData);

      // Upload to Supabase Storage
      await _adminClient.storage
          .from('crm-backups')
          .uploadBinary(filePath, utf8.encode(jsonData));

      // Get public URL
      final publicUrl = _adminClient.storage
          .from('crm-backups')
          .getPublicUrl(filePath);

      return {
        'success': true,
        'file_name': fileName,
        'file_path': filePath,
        'folder': folder,
        'url': publicUrl,
        'size_bytes': jsonData.length,
        'timestamp': timestamp.toIso8601String(),
      };
    } catch (e) {
      print('Error saving backup to storage: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Get JSON string of backup data for download
  static String getBackupAsJson(Map<String, dynamic> backupData) {
    return const JsonEncoder.withIndent('  ').convert(backupData);
  }

  /// Get CSV format for a specific table (User-Friendly)
  static String convertToCSV(
    List<Map<String, dynamic>> data,
    String tableName,
  ) {
    if (data.isEmpty) return '';

    // Get all unique keys and sort them for consistency
    final keys = <String>{};
    for (var row in data) {
      keys.addAll(row.keys);
    }

    final keysList = keys.toList()..sort();
    final csvBuffer = StringBuffer();

    // Header row with user-friendly names
    csvBuffer.writeln(
      keysList.map((k) => '"${_makeUserFriendly(k)}"').join(','),
    );

    // Data rows
    for (var row in data) {
      final values = keysList.map((key) {
        final value = row[key];
        if (value == null) return '""';
        if (value is Map || value is List) {
          return '"${jsonEncode(value).replaceAll('"', '""')}"';
        }
        return '"${value.toString().replaceAll('"', '""')}"';
      });
      csvBuffer.writeln(values.join(','));
    }

    return csvBuffer.toString();
  }

  /// Make column names user-friendly
  static String _makeUserFriendly(String key) {
    final friendly = {
      'id': 'ID',
      'name': 'Name',
      'email': 'Email',
      'phonenumber': 'Phone Number',
      'status': 'Status',
      'assigned': 'Assigned To',
      'dateadded': 'Date Added',
      'lastcontact': 'Last Contact',
      'company': 'Company',
      'title': 'Title',
      'description': 'Description/Notes',
      'city': 'City',
      'address': 'Address',
      'website': 'Website',
      'leadValue': 'Lead Value',
      'lead_value': 'Lead Value',
      'typology': 'Type',
      'firstname': 'First Name',
      'lastname': 'Last Name',
      'staffid': 'Staff ID',
      'staff_identifi': 'Staff Code',
      'statusorder': 'Order',
      'color': 'Color',
      'rel_id': 'Related To',
      'rel_type': 'Type',
      'addedfrom': 'Added By',
      'sentBackBy': 'Sent Back By',
      'reassignedDate': 'Reassigned Date',
    };
    return friendly[key] ?? key.replaceAll('_', ' ').toUpperCase();
  }

  /// Export data as CSV files (multiple files)
  static Future<Map<String, String>> exportAllAsCSV() async {
    try {
      final leads = await exportAllLeads();
      final staff = await exportAllStaff();
      final statuses = await exportLeadStatuses();
      final notes = await exportAllNotes();

      return {
        'leads': convertToCSV(leads, 'leads'),
        'staff': convertToCSV(staff, 'staff'),
        'lead_statuses': convertToCSV(statuses, 'lead_statuses'),
        'notes': convertToCSV(notes, 'notes'),
      };
    } catch (e) {
      print('Error exporting CSV: $e');
      rethrow;
    }
  }

  /// Export data as SQL format (for easy import)
  static Future<String> exportAllAsSQL() async {
    try {
      final leads = await exportAllLeads();
      final staff = await exportAllStaff();
      final statuses = await exportLeadStatuses();
      final notes = await exportAllNotes();

      final sqlBuffer = StringBuffer();
      final timestamp = DateTime.now().toIso8601String();

      // Header
      sqlBuffer.writeln('-- CRM Database Backup');
      sqlBuffer.writeln('-- Created: $timestamp');
      sqlBuffer.writeln(
        '-- Total Records: ${leads.length + staff.length + statuses.length + notes.length}',
      );
      sqlBuffer.writeln('');

      // Export Staff first (referenced by leads)
      sqlBuffer.writeln('-- ==========================================');
      sqlBuffer.writeln('-- STAFF DATA (${staff.length} records)');
      sqlBuffer.writeln('-- ==========================================');
      for (var row in staff) {
        sqlBuffer.writeln(_generateInsertSQL('tblstaff', row));
      }
      sqlBuffer.writeln('');

      // Export Lead Statuses
      sqlBuffer.writeln('-- ==========================================');
      sqlBuffer.writeln('-- LEAD STATUSES (${statuses.length} records)');
      sqlBuffer.writeln('-- ==========================================');
      for (var row in statuses) {
        sqlBuffer.writeln(_generateInsertSQL('tblleads_status', row));
      }
      sqlBuffer.writeln('');

      // Export Leads
      sqlBuffer.writeln('-- ==========================================');
      sqlBuffer.writeln('-- LEADS DATA (${leads.length} records)');
      sqlBuffer.writeln('-- ==========================================');
      for (var row in leads) {
        sqlBuffer.writeln(_generateInsertSQL('tblleads', row));
      }
      sqlBuffer.writeln('');

      // Export Notes
      sqlBuffer.writeln('-- ==========================================');
      sqlBuffer.writeln('-- NOTES DATA (${notes.length} records)');
      sqlBuffer.writeln('-- ==========================================');
      for (var row in notes) {
        sqlBuffer.writeln(_generateInsertSQL('tblnotes', row));
      }
      sqlBuffer.writeln('');

      sqlBuffer.writeln('-- Backup Complete!');

      return sqlBuffer.toString();
    } catch (e) {
      print('Error exporting SQL: $e');
      rethrow;
    }
  }

  /// Generate SQL INSERT statement for a row
  static String _generateInsertSQL(String tableName, Map<String, dynamic> row) {
    final columns = row.keys.toList();
    final values = row.values.map((v) {
      if (v == null) return 'NULL';
      if (v is String) return "'${v.replaceAll("'", "''")}'";
      if (v is bool) return v ? '1' : '0';
      return v.toString();
    }).toList();

    return 'INSERT INTO $tableName (${columns.join(', ')}) VALUES (${values.join(', ')});';
  }

  /// Save CSV backup to storage (organized in folders)
  static Future<Map<String, dynamic>> saveCSVBackupToStorage({
    String? folderPath,
  }) async {
    try {
      final csvFiles = await exportAllAsCSV();
      final timestamp = DateTime.now();
      final folder = folderPath ?? _generateFolderName(timestamp);

      // Save each CSV file separately in the folder
      final uploadedFiles = <String>[];
      for (var entry in csvFiles.entries) {
        final fileName = '${entry.key}.csv';
        final filePath = '$folder/$fileName';
        final csvData = entry.value;

        await _adminClient.storage
            .from('crm-backups')
            .uploadBinary(filePath, utf8.encode(csvData));

        uploadedFiles.add(fileName);
      }

      return {
        'success': true,
        'files': uploadedFiles,
        'folder': folder,
        'timestamp': timestamp.toIso8601String(),
        'count': uploadedFiles.length,
      };
    } catch (e) {
      print('Error saving CSV backup: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Save SQL backup to storage (organized in folders)
  static Future<Map<String, dynamic>> saveSQLBackupToStorage({
    String? folderPath,
  }) async {
    try {
      final sqlData = await exportAllAsSQL();
      final timestamp = DateTime.now();
      final folder = folderPath ?? _generateFolderName(timestamp);
      final fileName = 'database_backup.sql';
      final filePath = '$folder/$fileName';

      await _adminClient.storage
          .from('crm-backups')
          .uploadBinary(filePath, utf8.encode(sqlData));

      final publicUrl = _adminClient.storage
          .from('crm-backups')
          .getPublicUrl(filePath);

      return {
        'success': true,
        'file_name': fileName,
        'file_path': filePath,
        'folder': folder,
        'url': publicUrl,
        'size_bytes': sqlData.length,
        'timestamp': timestamp.toIso8601String(),
      };
    } catch (e) {
      print('Error saving SQL backup: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Create automatic daily backup (all formats in one folder)
  static Future<Map<String, dynamic>> createDailyBackup() async {
    try {
      final timestamp = DateTime.now();
      final folder = _generateFolderName(timestamp);
      final results = <String, dynamic>{
        'timestamp': timestamp.toIso8601String(),
        'folder': folder,
        'formats': {},
      };

      // Create JSON backup
      final jsonBackup = await exportCompleteBackup();
      final jsonResult = await saveBackupToStorage(
        jsonBackup,
        folderPath: folder,
      );
      results['formats']['json'] = jsonResult;

      // Create CSV backups
      final csvResult = await saveCSVBackupToStorage(folderPath: folder);
      results['formats']['csv'] = csvResult;

      // Create SQL backup
      final sqlResult = await saveSQLBackupToStorage(folderPath: folder);
      results['formats']['sql'] = sqlResult;

      // Summary
      results['success'] =
          jsonResult['success'] == true &&
          csvResult['success'] == true &&
          sqlResult['success'] == true;
      results['total_files'] =
          1 + (csvResult['count'] ?? 0) + 1; // JSON + CSVs + SQL

      return results;
    } catch (e) {
      print('Error creating daily backup: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// List all backups in storage
  static Future<List<Map<String, dynamic>>> listBackups() async {
    try {
      final files = await _adminClient.storage.from('crm-backups').list();

      return files
          .map(
            (file) => {
              'name': file.name,
              'created_at': file.createdAt,
              'size': file.metadata?['size'],
              'url': _adminClient.storage
                  .from('crm-backups')
                  .getPublicUrl(file.name),
            },
          )
          .toList();
    } catch (e) {
      print('Error listing backups: $e');
      return [];
    }
  }

  /// Delete a backup from storage
  static Future<bool> deleteBackup(String fileName) async {
    try {
      await _adminClient.storage.from('crm-backups').remove([fileName]);
      return true;
    } catch (e) {
      print('Error deleting backup: $e');
      return false;
    }
  }

  /// Restore data from backup
  static Future<Map<String, dynamic>> restoreFromBackup(
    Map<String, dynamic> backupData,
  ) async {
    try {
      int successCount = 0;
      int errorCount = 0;
      final errors = <String>[];

      final data = backupData['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw Exception('Invalid backup format');
      }

      // Note: This is a basic restore. In production, you'd want more sophisticated logic
      // to handle conflicts, duplicates, etc.

      // Restore staff first (as leads reference staff)
      if (data['staff'] != null) {
        try {
          final staff = data['staff'] as List;
          for (var staffMember in staff) {
            try {
              await _adminClient.from('tblstaff').upsert(staffMember);
              successCount++;
            } catch (e) {
              errorCount++;
              errors.add('Staff ${staffMember['firstname']}: $e');
            }
          }
        } catch (e) {
          errors.add('Staff restore error: $e');
        }
      }

      // Restore lead statuses
      if (data['lead_statuses'] != null) {
        try {
          final statuses = data['lead_statuses'] as List;
          for (var status in statuses) {
            try {
              await _adminClient.from('tblleads_status').upsert(status);
              successCount++;
            } catch (e) {
              errorCount++;
              errors.add('Status ${status['name']}: $e');
            }
          }
        } catch (e) {
          errors.add('Status restore error: $e');
        }
      }

      // Restore leads
      if (data['leads'] != null) {
        try {
          final leads = data['leads'] as List;
          for (var lead in leads) {
            try {
              await _adminClient.from('tblleads').upsert(lead);
              successCount++;
            } catch (e) {
              errorCount++;
              errors.add('Lead ${lead['name']}: $e');
            }
          }
        } catch (e) {
          errors.add('Leads restore error: $e');
        }
      }

      // Restore notes
      if (data['notes'] != null) {
        try {
          final notes = data['notes'] as List;
          for (var note in notes) {
            try {
              await _adminClient.from('tblnotes').upsert(note);
              successCount++;
            } catch (e) {
              errorCount++;
              errors.add('Note ${note['id']}: $e');
            }
          }
        } catch (e) {
          errors.add('Notes restore error: $e');
        }
      }

      return {
        'success': errorCount == 0,
        'restored': successCount,
        'errors': errorCount,
        'error_details': errors,
      };
    } catch (e) {
      print('Error restoring backup: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Get backup statistics
  static Future<Map<String, dynamic>> getBackupStats() async {
    try {
      final backups = await listBackups();
      final totalSize = backups.fold<int>(
        0,
        (sum, backup) => sum + ((backup['size'] as int?) ?? 0),
      );

      return {
        'total_backups': backups.length,
        'total_size_bytes': totalSize,
        'total_size_mb': (totalSize / 1024 / 1024).toStringAsFixed(2),
        'latest_backup': backups.isNotEmpty ? backups.first : null,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
