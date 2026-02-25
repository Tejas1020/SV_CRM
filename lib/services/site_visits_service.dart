import '../config/supabase_config.dart';
import '../models/site_visit.dart';

class SiteVisitsService {
  // Use admin client to bypass RLS for internal CRM operations
  static final _client = SupabaseConfig.adminClient;

  /// Get all site visits for a specific employee
  static Future<List<SiteVisit>> getEmployeeVisits(int employeeId) async {
    try {
      print('🔍 Fetching visits for employee ID: $employeeId');

      final response = await _client
          .from('tblsite_visits')
          .select()
          .eq('employee_id', employeeId)
          .order('visit_date', ascending: true);

      print('📦 Raw response: $response');
      print('📦 Response length: ${(response as List).length}');

      final visits = (response as List)
          .map((json) => SiteVisit.fromJson(json))
          .toList();

      print('✅ Converted to ${visits.length} SiteVisit objects');

      return visits;
    } catch (e) {
      print('❌ Error fetching employee visits: $e');
      print('❌ Error details: ${e.toString()}');
      rethrow;
    }
  }

  /// Get all upcoming visits for a specific employee
  static Future<List<SiteVisit>> getUpcomingVisits(int employeeId) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      print('🔍 Fetching upcoming visits for employee ID: $employeeId');
      print('🔍 Current time (UTC): $now');

      final response = await _client
          .from('tblsite_visits')
          .select()
          .eq('employee_id', employeeId)
          .gte('visit_date', now)
          .eq('status', 'scheduled')
          .order('visit_date', ascending: true);

      print('📦 Upcoming visits response: $response');
      print('📦 Found ${(response as List).length} upcoming visits');

      return (response as List)
          .map((json) => SiteVisit.fromJson(json))
          .toList();
    } catch (e) {
      print('❌ Error fetching upcoming visits: $e');
      rethrow;
    }
  }

  /// Get all site visits (Admin view) with employee details
  static Future<List<SiteVisit>> getAllVisits() async {
    try {
      final response = await _client
          .from('tblsite_visits')
          .select('''
            *,
            tblstaff!inner(
              firstname,
              lastname,
              email
            )
          ''')
          .order('visit_date', ascending: true);

      return (response as List).map((json) {
        final staff = json['tblstaff'];
        return SiteVisit.fromJson({
          ...json,
          'employee_name': '${staff['firstname']} ${staff['lastname']}',
          'employee_email': staff['email'],
        });
      }).toList();
    } catch (e) {
      print('Error fetching all visits: $e');
      rethrow;
    }
  }

  /// Get all upcoming visits across all employees (Admin view)
  static Future<List<SiteVisit>> getAllUpcomingVisits() async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final response = await _client
          .from('tblsite_visits')
          .select('''
            *,
            tblstaff!inner(
              firstname,
              lastname,
              email
            )
          ''')
          .gte('visit_date', now)
          .eq('status', 'scheduled')
          .order('visit_date', ascending: true);

      return (response as List).map((json) {
        final staff = json['tblstaff'];
        return SiteVisit.fromJson({
          ...json,
          'employee_name': '${staff['firstname']} ${staff['lastname']}',
          'employee_email': staff['email'],
        });
      }).toList();
    } catch (e) {
      print('Error fetching all upcoming visits: $e');
      rethrow;
    }
  }

  /// Get all completed visits across all employees (Admin view)
  static Future<List<SiteVisit>> getAllCompletedVisits() async {
    try {
      final response = await _client
          .from('tblsite_visits')
          .select('''
            *,
            tblstaff!inner(
              firstname,
              lastname,
              email
            )
          ''')
          .eq('status', 'completed')
          .order('visit_date', ascending: false);

      return (response as List).map((json) {
        final staff = json['tblstaff'];
        return SiteVisit.fromJson({
          ...json,
          'employee_name': '${staff['firstname']} ${staff['lastname']}',
          'employee_email': staff['email'],
        });
      }).toList();
    } catch (e) {
      print('Error fetching all completed visits: $e');
      rethrow;
    }
  }

  /// Get today's visits for an employee
  static Future<List<SiteVisit>> getTodayVisits(int employeeId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toUtc();
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final response = await _client
          .from('tblsite_visits')
          .select()
          .eq('employee_id', employeeId)
          .gte('visit_date', startOfDay.toIso8601String())
          .lt('visit_date', endOfDay.toIso8601String())
          .order('visit_date', ascending: true);

      return (response as List)
          .map((json) => SiteVisit.fromJson(json))
          .toList();
    } catch (e) {
      print('Error fetching today\'s visits: $e');
      rethrow;
    }
  }

  /// Create a new site visit
  static Future<SiteVisit> createVisit({
    required int employeeId,
    required String clientName,
    required String clientContact,
    required String propertyInterested,
    required DateTime visitDate,
    String? visitTime,
    String? notes,
  }) async {
    try {
      print('🔵 Creating site visit with data:');
      print('   Employee ID: $employeeId');
      print('   Client: $clientName');
      print('   Contact: $clientContact');
      print('   Property: $propertyInterested');
      print('   Date: ${visitDate.toUtc().toIso8601String()}');

      final insertData = {
        'employee_id': employeeId,
        'client_name': clientName,
        'client_contact': clientContact,
        'property_interested': propertyInterested,
        'visit_date': visitDate.toUtc().toIso8601String(),
        'visit_time': visitTime,
        'notes': notes,
        'status': 'scheduled',
      };

      print('🔵 Insert data: $insertData');

      final response = await _client
          .from('tblsite_visits')
          .insert(insertData)
          .select()
          .single();

      print('✅ Site visit created successfully: ${response['id']}');
      return SiteVisit.fromJson(response);
    } catch (e) {
      print('❌ Error creating visit: $e');
      print('❌ Error type: ${e.runtimeType}');

      if (e.toString().contains('relation') &&
          e.toString().contains('does not exist')) {
        throw Exception(
          '❌ Table "tblsite_visits" does not exist!\n\n'
          '📋 SOLUTION:\n'
          '1. Open: https://supabase.com/dashboard\n'
          '2. Click: SQL Editor → New Query\n'
          '3. Copy file: assets/data/tblsite_visits.sql\n'
          '4. Paste and click RUN\n'
          '5. Restart this app\n\n'
          'See SITE_VISITS_FIX_GUIDE.md for details.',
        );
      }

      if (e.toString().contains('row-level security')) {
        throw Exception(
          '❌ Database permission error (RLS)\n\n'
          'NOTE: Using admin client, this should not happen.\n'
          'Please run: assets/data/tblsite_visits.sql in Supabase SQL Editor.',
        );
      }

      throw Exception('Failed to create site visit: ${e.toString()}');
    }
  }

  /// Update a site visit
  static Future<SiteVisit> updateVisit({
    required String visitId,
    String? clientName,
    String? clientContact,
    String? propertyInterested,
    DateTime? visitDate,
    String? visitTime,
    String? notes,
    String? status,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      if (clientName != null) updateData['client_name'] = clientName;
      if (clientContact != null) updateData['client_contact'] = clientContact;
      if (propertyInterested != null) {
        updateData['property_interested'] = propertyInterested;
      }
      if (visitDate != null) {
        updateData['visit_date'] = visitDate.toUtc().toIso8601String();
      }
      if (visitTime != null) updateData['visit_time'] = visitTime;
      if (notes != null) updateData['notes'] = notes;
      if (status != null) updateData['status'] = status;

      final response = await _client
          .from('tblsite_visits')
          .update(updateData)
          .eq('id', visitId)
          .select()
          .single();

      return SiteVisit.fromJson(response);
    } catch (e) {
      print('Error updating visit: $e');
      rethrow;
    }
  }

  /// Delete a site visit
  static Future<void> deleteVisit(String visitId) async {
    try {
      await _client.from('tblsite_visits').delete().eq('id', visitId);
    } catch (e) {
      print('Error deleting visit: $e');
      rethrow;
    }
  }

  /// Mark visit as completed
  static Future<SiteVisit> markAsCompleted(String visitId) async {
    return updateVisit(visitId: visitId, status: 'completed');
  }

  /// Mark visit as cancelled
  static Future<SiteVisit> markAsCancelled(String visitId) async {
    return updateVisit(visitId: visitId, status: 'cancelled');
  }

  /// Get visit count by status for an employee
  static Future<Map<String, int>> getVisitStats(int employeeId) async {
    try {
      final visits = await getEmployeeVisits(employeeId);

      return {
        'total': visits.length,
        'scheduled': visits.where((v) => v.status == 'scheduled').length,
        'completed': visits.where((v) => v.status == 'completed').length,
        'cancelled': visits.where((v) => v.status == 'cancelled').length,
        'upcoming': visits.where((v) => v.isUpcoming).length,
      };
    } catch (e) {
      print('Error fetching visit stats: $e');
      return {};
    }
  }
}
