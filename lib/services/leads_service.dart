import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/lead.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'sms_service.dart';
import 'notification_service.dart';

class LeadsService {
  static final SupabaseClient _client = SupabaseConfig.client;

  /// Fetch leads with enriched data from staff and status tables
  static Future<List<Lead>> getLeads({
    int limit = 10000, // Increased to load all leads
    String? search,
    String? status,
    String? assignedTo,
  }) async {
    try {
      print('Fetching leads from database...');

      // Fetch leads from Supabase
      final supabaseLeadsData = await _client
          .from('tblleads')
          .select('*')
          .order('dateadded', ascending: false)
          .limit(limit);

      print('Fetched ${supabaseLeadsData.length} leads from Supabase');

      final leadsData = supabaseLeadsData;

      // Fetch all staff
      final staffData = await _client.from('tblstaff').select('*');
      print('Fetched ${staffData.length} staff members');

      // Fetch all status
      final statusData = await _client.from('tblleads_status').select('*');
      print('Fetched ${statusData.length} status records');

      // Create maps for quick lookup
      final staffMap = <String, Employee>{};
      for (var staff in staffData) {
        final employee = Employee.fromJson(staff);
        staffMap[employee.staffid.toString()] = employee;
      }

      final statusMap = <String, LeadStatus>{};
      for (var status in statusData) {
        final leadStatus = LeadStatus.fromJson(status);
        statusMap[leadStatus.id.toString()] = leadStatus;
      }

      // Enrich leads with staff and status data and apply filters
      final leads = <Lead>[];
      for (var leadJson in leadsData) {
        try {
          final lead = Lead.fromJson(leadJson);

          // Enrich with staff data
          if (lead.assigned != null && lead.assigned!.isNotEmpty) {
            final staff = staffMap[lead.assigned];
            if (staff != null) {
              lead.staffName = staff.fullName;
              lead.staffEmail = staff.email;
              lead.staffCode = staff.staffIdentifi;
            }
          }

          // Enrich with status data
          if (lead.status != null && lead.status!.isNotEmpty) {
            final statusObj = statusMap[lead.status];
            if (statusObj != null) {
              lead.statusName = statusObj.name;
              lead.statusColor = statusObj.color;
            }
          }

          // Apply client-side filters
          bool matchesSearch =
              search == null ||
              search.isEmpty ||
              (lead.name?.toLowerCase().contains(search.toLowerCase()) ??
                  false) ||
              (lead.email?.toLowerCase().contains(search.toLowerCase()) ??
                  false) ||
              (lead.phonenumber?.toLowerCase().contains(search.toLowerCase()) ??
                  false);

          bool matchesStatus =
              status == null ||
              status.isEmpty ||
              status == 'All' ||
              lead.status == status;

          bool matchesAssigned =
              assignedTo == null ||
              assignedTo.isEmpty ||
              assignedTo == 'All' ||
              (assignedTo == 'Unassigned' &&
                  (lead.assigned == null || lead.assigned!.isEmpty)) ||
              lead.assigned == assignedTo;

          if (matchesSearch && matchesStatus && matchesAssigned) {
            leads.add(lead);
          }
        } catch (e) {
          print('Error parsing lead from JSON: $e, lead data: $leadJson');
          // Skip this lead and continue with others
        }
      }

      print('Enriched and filtered ${leads.length} leads');
      return leads;
    } catch (e, stackTrace) {
      print('Error fetching leads: $e');
      print('Stack trace: $stackTrace');
      return [];
    }
  }

  /// Get all employees/staff
  static Future<List<Employee>> getEmployees() async {
    try {
      final response = await _client.from('tblstaff').select('*');
      return response.map<Employee>((json) => Employee.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching employees: $e');
      return [];
    }
  }

  /// Get all lead statuses
  static Future<List<LeadStatus>> getStatuses() async {
    try {
      final response = await _client
          .from('tblleads_status')
          .select('*')
          .order('statusorder');
      return response
          .map<LeadStatus>((json) => LeadStatus.fromJson(json))
          .where(
            (s) =>
                s.name?.toLowerCase() != 'customer' &&
                s.name?.toLowerCase() != 'customers',
          )
          .toList();
    } catch (e) {
      print('Error fetching statuses: $e');
      return [];
    }
  }

  /// Get notes for a specific lead with author information
  static Future<List<Map<String, dynamic>>> getLeadNotes(int leadId) async {
    try {
      print('Fetching notes for lead ID: $leadId');
      // Fetch notes from Supabase
      final response = await _client
          .from('tblnotes')
          .select('*')
          .eq('rel_id', leadId)
          .order('dateadded', ascending: false);

      // Ensure response is a List - Supabase always returns a List
      final notesList = (response as List)
          .map((item) => item as Map<String, dynamic>)
          .toList();
      print('Found ${notesList.length} notes for lead $leadId');

      // Get all unique staff IDs from notes
      final staffIds = <String>{};
      for (var note in notesList) {
        final addedFrom = note['addedfrom']?.toString();
        if (addedFrom != null && addedFrom.isNotEmpty) {
          staffIds.add(addedFrom);
        }
      }

      print('Found ${staffIds.length} unique staff IDs in notes');

      // Fetch all staff members at once
      final staffMap = <String, Map<String, dynamic>>{};

      try {
        // Fetch all staff info directly
        final allStaffResponse = await _client
            .from('tblstaff')
            .select('staffid, firstname, lastname, email');

        print(
          'Fetched ${allStaffResponse.length} staff members for note authorship',
        );

        for (var staff in (allStaffResponse as List)) {
          final staffId = staff['staffid']?.toString();
          if (staffId != null) {
            staffMap[staffId] = staff as Map<String, dynamic>;
          }
        }
      } catch (e) {
        print('Error fetching staff for notes: $e');
        print('Stack trace: ${StackTrace.current}');
      }

      // Transform response to include author name
      final notes = <Map<String, dynamic>>[];
      for (var note in notesList) {
        final noteMap = Map<String, dynamic>.from(note);
        final addedFrom = note['addedfrom']?.toString();

        if (addedFrom != null &&
            addedFrom.isNotEmpty &&
            staffMap.containsKey(addedFrom)) {
          final staff = staffMap[addedFrom]!;
          final firstName = staff['firstname']?.toString() ?? '';
          final lastName = staff['lastname']?.toString() ?? '';
          noteMap['author_name'] = '$firstName $lastName'.trim();
          noteMap['author_email'] = staff['email']?.toString();
          noteMap['author_id'] = staff['staffid']?.toString();
        } else if (addedFrom != null && addedFrom.isNotEmpty) {
          noteMap['author_name'] = 'Unknown';
          noteMap['author_email'] = null;
          noteMap['author_id'] = addedFrom;
        } else {
          noteMap['author_name'] = 'System';
          noteMap['author_email'] = null;
          noteMap['author_id'] = null;
        }

        notes.add(noteMap);
      }

      print('Returning ${notes.length} notes with author information');
      return notes;
    } catch (e, stackTrace) {
      print('Error fetching notes: $e');
      print('Stack trace: $stackTrace');
      return [];
    }
  }

  /// Update lead status
  static Future<void> updateLeadStatus(int leadId, String statusId) async {
    try {
      await _client
          .from('tblleads')
          .update({'status': statusId})
          .eq('id', leadId);
      print('Updated lead $leadId status to $statusId');
    } catch (e) {
      print('Error updating lead status: $e');
      rethrow;
    }
  }

  /// Update lead assignment
  static Future<void> updateLeadAssignment(int leadId, String staffId) async {
    try {
      final now = DateTime.now();

      // When unassigning (sending back), preserve the original dateassigned
      // to maintain the lead's position in the list
      Map<String, dynamic> updateData = {
        'assigned': staffId == 'Unassigned' ? null : staffId,
      };

      if (staffId != 'Unassigned') {
        // Only update dateassigned when assigning to someone
        updateData['dateassigned'] = now.toIso8601String();
        // Set status to 'New' (ID: 2) when reassigning
        updateData['status'] = 2;
      }
      // When unassigning, we don't set dateassigned to null
      // This preserves the lead's original position based on dateadded

      await _client.from('tblleads').update(updateData).eq('id', leadId);
      print('Updated lead $leadId assignment to $staffId');

      // Send SMS Notification
      if (staffId != 'Unassigned') {
        try {
          // Fetch staff phone number
          final staffResponse = await _client
              .from('tblstaff')
              .select('phonenumber, firstname')
              .eq('staffid', staffId)
              .maybeSingle();

          if (staffResponse != null) {
            final phone = staffResponse['phonenumber']?.toString();
            final name = staffResponse['firstname']?.toString() ?? 'Agent';

            if (phone != null && phone.isNotEmpty) {
              await SmsService.sendSms(
                phoneNumber: phone,
                message:
                    'Hello $name, a new lead (ID: $leadId) has been assigned to you. Please check your dashboard.',
              );
            }
          }
        } catch (e) {
          print('Error sending assignment SMS: $e');
        }

        // Send Local Notification
        try {
          await NotificationService().showLeadAssignmentNotification(
            leadId: leadId,
            leadCount: 1,
          );
        } catch (e) {
          print('Error sending assignment notification: $e');
        }
      }
    } catch (e) {
      print('Error updating lead assignment: $e');
      rethrow;
    }
  }

  /// Migrate all leads from one staff member to another
  static Future<Map<String, dynamic>> migrateLeads({
    required String oldStaffId,
    required String newStaffId,
  }) async {
    try {
      final now = DateTime.now();

      // Update all leads assigned to oldStaffId
      await _client
          .from('tblleads')
          .update({
            'assigned': newStaffId,
            'dateassigned': now.toIso8601String(),
            'last_status_change': now.toIso8601String(),
          })
          .eq('assigned', oldStaffId);

      print('Migrated leads from staff $oldStaffId to $newStaffId');

      return {'success': true, 'message': 'Leads migrated successfully'};
    } catch (e) {
      print('Error migrating leads: $e');
      return {'success': false, 'message': 'Failed to migrate leads: $e'};
    }
  }

  /// Update lead last contact date
  static Future<void> updateLeadLastContact(
    int leadId,
    DateTime lastContact,
  ) async {
    try {
      await _client
          .from('tblleads')
          .update({'lastcontact': lastContact.toIso8601String()})
          .eq('id', leadId);
      print('Updated lead $leadId last contact to $lastContact');
    } catch (e) {
      print('Error updating lead last contact: $e');
      rethrow;
    }
  }

  /// Update lead typology
  static Future<void> updateLeadTypology(int leadId, String typology) async {
    try {
      await _client
          .from('tblleads')
          .update({'typology': typology})
          .eq('id', leadId);
      print('Updated lead $leadId typology to $typology');
    } catch (e) {
      print('Error updating lead typology: $e');
      rethrow;
    }
  }

  /// Update lead project
  static Future<void> updateLeadProject(int leadId, String project) async {
    try {
      await _client
          .from('tblleads')
          .update({'project': project})
          .eq('id', leadId);
      print('Updated lead $leadId project to $project');
    } catch (e) {
      print('Error updating lead project: $e');
      rethrow;
    }
  }

  /// Update lead email
  static Future<void> updateLeadEmail(int leadId, String email) async {
    try {
      await _client.from('tblleads').update({'email': email}).eq('id', leadId);
      print('Updated lead $leadId email to $email');
    } catch (e) {
      print('Error updating lead email: $e');
      rethrow;
    }
  }

  /// Update lead phone number
  static Future<void> updateLeadPhone(int leadId, String phone) async {
    try {
      await _client
          .from('tblleads')
          .update({'phonenumber': phone})
          .eq('id', leadId);
      print('Updated lead $leadId phone to $phone');
    } catch (e) {
      print('Error updating lead phone: $e');
      rethrow;
    }
  }

  /// Update multiple lead fields at once
  static Future<Map<String, dynamic>> updateLead({
    required int leadId,
    String? name,
    String? email,
    String? phonenumber,
    String? company,
    String? title,
    String? description,
    String? country,
    String? city,
    String? state,
    String? address,
    String? website,
    double? leadValue,
    String? typology,
    String? project,
    String? purpose,
    String? source,
  }) async {
    try {
      final Map<String, dynamic> updateData = {};
      if (name != null) updateData['name'] = name;
      if (email != null) updateData['email'] = email;
      if (phonenumber != null) updateData['phonenumber'] = phonenumber;
      if (company != null) updateData['company'] = company;
      if (title != null) updateData['title'] = title;
      if (description != null) updateData['description'] = description;
      if (country != null) updateData['country'] = int.tryParse(country) ?? 0;
      if (city != null) updateData['city'] = city;
      if (state != null) updateData['state'] = state;
      if (address != null) updateData['address'] = address;
      if (website != null) updateData['website'] = website;
      if (leadValue != null) updateData['lead_value'] = leadValue;
      if (typology != null) updateData['typology'] = typology;
      if (project != null) updateData['project'] = project;
      if (purpose != null) updateData['purpose'] = purpose;
      if (source != null) updateData['source'] = source;

      if (updateData.isEmpty) {
        return {'success': true, 'message': 'No changes to update'};
      }

      await _client.from('tblleads').update(updateData).eq('id', leadId);
      print('Updated lead $leadId with data: $updateData');

      return {'success': true, 'message': 'Lead updated successfully'};
    } catch (e) {
      print('Error updating lead: $e');
      return {'success': false, 'message': 'Failed to update lead: $e'};
    }
  }

  /// Delete a lead by ID
  static Future<Map<String, dynamic>> deleteLead(int leadId) async {
    try {
      await _client.from('tblleads').delete().eq('id', leadId);
      print('Deleted lead with ID $leadId');
      return {'success': true, 'message': 'Lead deleted successfully'};
    } catch (e) {
      print('Error deleting lead: $e');
      return {'success': false, 'message': 'Failed to delete lead: $e'};
    }
  }

  /// Bulk update lead status
  static Future<Map<String, dynamic>> bulkUpdateLeadStatus(
    List<int> leadIds,
    String statusId,
  ) async {
    try {
      // Update each lead individually to avoid filter issues
      for (final id in leadIds) {
        await _client
            .from('tblleads')
            .update({'status': statusId})
            .eq('id', id);
      }
      print('Bulk updated status for leads $leadIds to $statusId');
      return {'success': true, 'message': 'Leads status updated successfully'};
    } catch (e) {
      print('Error bulk updating lead status: $e');
      return {'success': false, 'message': 'Failed to update leads status: $e'};
    }
  }

  /// Bulk update lead assignment
  static Future<Map<String, dynamic>> bulkUpdateLeadAssignment(
    List<int> leadIds,
    String staffId,
  ) async {
    try {
      final now = DateTime.now();
      Map<String, dynamic> updateData = {
        'assigned': staffId == 'Unassigned' ? null : staffId,
      };

      if (staffId != 'Unassigned') {
        updateData['dateassigned'] = now.toIso8601String();
        updateData['status'] = 2; // Set to 'New' when reassigning
      }

      // Update each lead individually to avoid filter issues
      for (final id in leadIds) {
        await _client.from('tblleads').update(updateData).eq('id', id);
      }
      print('Bulk updated assignment for leads $leadIds to $staffId');

      // Send SMS Notification (Single notification for bulk action)
      if (staffId != 'Unassigned') {
        try {
          // Fetch staff phone number
          final staffResponse = await _client
              .from('tblstaff')
              .select('phonenumber, firstname')
              .eq('staffid', staffId)
              .maybeSingle();

          if (staffResponse != null) {
            final phone = staffResponse['phonenumber']?.toString();
            final name = staffResponse['firstname']?.toString() ?? 'Agent';

            if (phone != null && phone.isNotEmpty) {
              await SmsService.sendSms(
                phoneNumber: phone,
                message:
                    'Hello $name, ${leadIds.length} new leads have been assigned to you. Please check your dashboard.',
              );
            }
          }
        } catch (e) {
          print('Error sending bulk assignment SMS: $e');
        }

        // Send Local Notification
        try {
          await NotificationService().showLeadAssignmentNotification(
            leadId: leadIds.first, // Use first lead ID as notification ID
            leadCount: leadIds.length,
          );
        } catch (e) {
          print('Error sending bulk assignment notification: $e');
        }
      }

      return {
        'success': true,
        'message': 'Leads assignment updated successfully',
      };
    } catch (e) {
      print('Error bulk updating lead assignment: $e');
      return {
        'success': false,
        'message': 'Failed to update leads assignment: $e',
      };
    }
  }

  /// Bulk delete leads
  static Future<Map<String, dynamic>> bulkDeleteLeads(List<int> leadIds) async {
    try {
      // Delete each lead individually to avoid filter issues
      for (final id in leadIds) {
        await _client.from('tblleads').delete().eq('id', id);
      }
      print('Bulk deleted leads $leadIds');
      return {'success': true, 'message': 'Leads deleted successfully'};
    } catch (e) {
      print('Error bulk deleting leads: $e');
      return {'success': false, 'message': 'Failed to delete leads: $e'};
    }
  }

  /// Create a new lead (stored in local SQLite database instead of Supabase)
  static Future<Map<String, dynamic>> createLead({
    required String? name,
    String? email,
    String? phonenumber,
    String? company,
    String? title,
    String? description,
    String? assigned, // staff ID or empty string for unassigned
    String? status, // status ID, defaults to '2' (New)
    String? country,
    String? city,
    String? state,
    String? address,
    String? website,
    double? leadValue,
    String? typology,
    String? project,
    String? purpose,
    String? source,
  }) async {
    try {
      // Validate that at least name or email is provided
      if ((name == null || name.isEmpty) && (email == null || email.isEmpty)) {
        throw Exception('Name or email is required');
      }

      // Get max lead ID from Supabase
      final maxIdResponse = await _client
          .from('tblleads')
          .select('id')
          .order('id', ascending: false)
          .limit(1);

      int supabaseMaxId = 0;
      if (maxIdResponse.isNotEmpty) {
        final supabaseId = maxIdResponse[0]['id'];
        supabaseMaxId = (supabaseId is int
            ? supabaseId
            : int.tryParse(supabaseId.toString()) ?? 0);
      }

      int newId = supabaseMaxId + 1;

      // Generate hash (similar to the SQL file format)
      final hashInput =
          '${name ?? email ?? ''}${DateTime.now().millisecondsSinceEpoch}';
      final hash = sha256.convert(utf8.encode(hashInput)).toString();
      final hashString = '${hash.substring(0, 32)}-${hash.substring(32)}';

      final now = DateTime.now();

      // Prepare lead data for Supabase
      final leadData = {
        'id': newId,
        'hash': hashString,
        'name': name?.isEmpty ?? true ? (email ?? 'No Name') : name!,
        'title': title ?? '',
        'company': company ?? '',
        'description': description ?? 'Added manually',
        'country': country != null && country.isNotEmpty
            ? int.tryParse(country) ?? 0
            : 0,
        'zip': '',
        'city': city ?? '',
        'state': state ?? '',
        'address': address ?? '',
        'assigned': assigned?.isNotEmpty == true ? assigned : null,
        'dateadded': now.toIso8601String(),
        'from_form_id': 0,
        'status': status ?? '2', // Default to "New" status
        'source': source ?? '2', // Default source
        'lastcontact': now.toIso8601String(),
        'dateassigned': assigned?.isNotEmpty == true
            ? now.toIso8601String()
            : null,
        'last_status_change': now.toIso8601String(),
        'addedfrom': 1, // Admin user ID
        'phonenumber': phonenumber ?? '',
        'email': email ?? '',
        'website': website ?? '',
        'lead_value': leadValue,
        'typology': typology ?? '',
        'project': project ?? '',
        'purpose': purpose ?? '',
      };

      // Insert into Supabase
      await _client.from('tblleads').insert(leadData);

      print('Created new lead with ID $newId in Supabase');

      return {
        'success': true,
        'leadId': newId,
        'message': 'Lead created successfully',
      };
    } catch (e) {
      return {'success': false, 'message': 'Failed to create lead: $e'};
    }
  }

  /// Check if email already exists in leads
  static Future<bool> checkEmailExists(String email) async {
    try {
      final response = await _client
          .from('tblleads')
          .select('email')
          .eq('email', email)
          .limit(1);

      return response.isNotEmpty;
    } catch (e) {
      print('Error checking email existence: $e');
      return false; // Fail safe to allow creation if check fails, or could throw
    }
  }

  /// Add a note to a lead
  /// [staffId] is optional - if not provided, will try to get from current user's email
  static Future<void> addLeadNote(
    int leadId,
    String description, {
    String? staffId,
  }) async {
    try {
      String? finalStaffId = staffId;

      // If staffId not provided, try to get from current user
      if (finalStaffId == null || finalStaffId.isEmpty) {
        final currentUser = _client.auth.currentUser;
        if (currentUser != null && currentUser.email != null) {
          try {
            final staffResponse = await _client
                .from('tblstaff')
                .select('staffid')
                .ilike('email', currentUser.email!)
                .limit(1)
                .maybeSingle();

            if (staffResponse != null) {
              finalStaffId = staffResponse['staffid']?.toString() ?? '1';
            } else {
              finalStaffId = '1'; // Default fallback
            }
          } catch (e) {
            print('Could not find staff ID for current user: $e');
            finalStaffId = '1'; // Default fallback
          }
        } else {
          finalStaffId = '1'; // Default fallback
        }
      }

      // Get the max ID from tblnotes and increment it
      final maxIdResponse = await _client
          .from('tblnotes')
          .select('id')
          .order('id', ascending: false)
          .limit(1);

      int newId = 1;
      if (maxIdResponse.isNotEmpty) {
        final maxId = maxIdResponse[0]['id'];
        newId =
            (maxId is int ? maxId : int.tryParse(maxId.toString()) ?? 0) + 1;
      }

      await _client.from('tblnotes').insert({
        'id': newId,
        'rel_id': leadId,
        'rel_type': 'lead',
        'description': description,
        'dateadded': DateTime.now().toIso8601String(),
        'addedfrom': finalStaffId,
      });
      print('Added note to lead $leadId with id $newId by staff $finalStaffId');
    } catch (e) {
      print('Error adding note: $e');
      rethrow;
    }
  }

  /// Create a new staff member with Supabase auth account
  static Future<Map<String, dynamic>> createStaffMember({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String code,
  }) async {
    try {
      // Generate random password (6 characters with first name)
      final password = _generateRandomPassword(6, firstName: firstName);

      // Get max staff ID
      final maxIdResponse = await _client
          .from('tblstaff')
          .select('staffid')
          .order('staffid', ascending: false)
          .limit(1);

      int newStaffId = 1;
      if (maxIdResponse.isNotEmpty) {
        final maxId = maxIdResponse[0]['staffid'];
        newStaffId =
            (maxId is int ? maxId : int.tryParse(maxId.toString()) ?? 0) + 1;
      }

      // Create Supabase auth user (using admin client would be better, but we'll use sign up)
      // Note: In production, this should be done server-side with admin privileges
      final authResponse = await _client.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        throw Exception('Failed to create auth account');
      }

      // Insert into tblstaff (including password for admin reference)
      await _client.from('tblstaff').insert({
        'staffid': newStaffId,
        'firstname': firstName,
        'lastname': lastName,
        'email': email,
        'phonenumber': phone,
        'staff_identifi': code,
        'password': password, // Store for admin viewing
        'datecreated': DateTime.now().toIso8601String(),
        'active': 1,
        'role': 2, // Regular staff role
      });

      print('Created staff member $newStaffId with email $email');

      return {
        'success': true,
        'staffId': newStaffId,
        'email': email,
        'password': password,
        'message': 'Staff member created successfully',
      };
    } catch (e) {
      print('Error creating staff member: $e');
      return {'success': false, 'message': 'Failed to create staff member: $e'};
    }
  }

  /// Generate random password with first name
  static String _generateRandomPassword(int length, {String? firstName}) {
    const numbers = '0123456789';
    const special = '@#!';

    final now = DateTime.now();
    final seed = now.microsecondsSinceEpoch;

    var password = '';

    // Use first name if provided (capitalize first letter)
    if (firstName != null && firstName.isNotEmpty) {
      // Take first 3 characters of first name, capitalize first letter
      final nameChars = firstName.length >= 3
          ? firstName.substring(0, 3)
          : firstName.padRight(3, 'x');
      password =
          nameChars[0].toUpperCase() + nameChars.substring(1).toLowerCase();
    } else {
      // Fallback if no name provided
      const uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
      const lowercase = 'abcdefghijklmnopqrstuvwxyz';
      password += uppercase[(seed % uppercase.length)];
      password += lowercase[((seed ~/ 10) % lowercase.length)];
      password += lowercase[((seed ~/ 20) % lowercase.length)];
    }

    // Add random numbers and special char to fill remaining length
    // For 6 chars: 3 from name + 2 numbers + 1 special = 6
    final remaining = length - password.length;

    for (var i = 0; i < remaining - 1; i++) {
      password += numbers[((seed + i * 13) % numbers.length)];
    }

    // Add one special character at the end
    if (remaining > 0) {
      password += special[((seed ~/ 1000) % special.length)];
    }

    return password;
  }

  /// Reset password for a staff member and create/update Supabase auth
  static Future<Map<String, dynamic>> resetStaffPassword({
    required int staffId,
    required String firstName,
    required String email,
  }) async {
    try {
      // Generate new password
      final newPassword = _generateRandomPassword(6, firstName: firstName);

      // Try to create Supabase auth account (will fail if already exists, which is fine)
      try {
        await _client.auth.signUp(email: email, password: newPassword);
        print('Created Supabase auth account for $email');
      } catch (authError) {
        // If user already exists, that's okay - we'll just update the password in tblstaff
        print('Auth account may already exist for $email: $authError');
      }

      // Update password in tblstaff and ensure account is active
      await _client
          .from('tblstaff')
          .update({
            'password': newPassword,
            'active': 1, // Ensure account is active when password is reset
          })
          .eq('staffid', staffId);

      print('Reset password for staff $staffId and ensured account is active');

      return {
        'success': true,
        'password': newPassword,
        'message': 'Password reset and auth account created successfully',
      };
    } catch (e) {
      print('Error resetting password: $e');
      return {'success': false, 'message': 'Failed to reset password: $e'};
    }
  }

  /// Update account status (active/inactive) for a staff member
  static Future<Map<String, dynamic>> updateStaffAccountStatus({
    required int staffId,
    required bool isActive,
  }) async {
    try {
      await _client
          .from('tblstaff')
          .update({'active': isActive ? 1 : 0})
          .eq('staffid', staffId);

      print(
        'Updated account status for staff $staffId to ${isActive ? "active" : "inactive"}',
      );

      return {
        'success': true,
        'message': 'Account status updated successfully',
      };
    } catch (e) {
      print('Error updating account status: $e');
      return {
        'success': false,
        'message': 'Failed to update account status: $e',
      };
    }
  }

  /// Activate all staff accounts (set active to 1 for all)
  static Future<Map<String, dynamic>> activateAllStaffAccounts() async {
    try {
      await _client.from('tblstaff').update({'active': 1});

      print('Activated all staff accounts');

      return {
        'success': true,
        'message': 'All staff accounts have been activated',
      };
    } catch (e) {
      print('Error activating all accounts: $e');
      return {
        'success': false,
        'message': 'Failed to activate all accounts: $e',
      };
    }
  }

  /// Delete a staff member (soft delete by setting active to 0 and removing from auth)
  static Future<Map<String, dynamic>> deleteStaffMember({
    required int staffId,
    required String email,
  }) async {
    try {
      // First, set account to inactive
      await _client
          .from('tblstaff')
          .update({'active': 0})
          .eq('staffid', staffId);

      // Try to delete from Supabase Auth if user exists
      try {
        final adminClient = SupabaseConfig.adminClient;
        final users = await adminClient.auth.admin.listUsers();
        final user = users
            .where((u) => u.email?.toLowerCase() == email.toLowerCase())
            .firstOrNull;

        if (user != null) {
          await adminClient.auth.admin.deleteUser(user.id);
          print('Deleted user from Supabase Auth: $email');
        }
      } catch (authError) {
        print('Error deleting from auth (may not exist): $authError');
        // Continue even if auth deletion fails
      }

      print('Deleted staff member $staffId');

      return {'success': true, 'message': 'Staff member deleted successfully'};
    } catch (e) {
      print('Error deleting staff member: $e');
      return {'success': false, 'message': 'Failed to delete staff member: $e'};
    }
  }

  /// Get count of sent-back (unassigned) leads
  static Future<int> getSentBackLeadsCount() async {
    try {
      // Improved query to handle both null and empty string safely
      // We fetch minimal data to filter client-side if needed, but using OR filter
      // with standard PostgREST syntax for empty string might be tricky across versions.
      // Safest approach: check for null or empty string manually if needed,
      // but 'assigned.is.null' covers the main case.
      // For empty string, we use filter.

      // Try fetching just IDs with proper OR filter
      // 'assigned.is.null' and 'assigned.eq.' (empty string)
      // Note: 'assigned.eq.' might be interpreted as literal empty check
      try {
        final response = await _client
            .from('tblleads')
            .select('id')
            .or('assigned.is.null,assigned.eq.');
        return response.length;
      } catch (e) {
        // Fallback: Fetch all leads with empty/null assigned check via separate filters if OR fails
        // Or simpler: Fetch all where assigned is null
        final nullAssigned = await _client
            .from('tblleads')
            .select('id')
            .filter('assigned', 'is', null);

        final emptyAssigned = await _client
            .from('tblleads')
            .select('id')
            .eq('assigned', '');

        // Combine unique IDs
        final ids = <dynamic>{};
        for (var l in nullAssigned) ids.add(l['id']);
        for (var l in emptyAssigned) ids.add(l['id']);

        return ids.length;
      }
    } catch (e) {
      print('Error fetching sent-back leads count: $e');
      return 0;
    }
  }

  /// Get list of authenticated users from Supabase Auth
  /// Returns a Set of authenticated email addresses
  static Future<Set<String>> getAuthenticatedUserEmails() async {
    try {
      // Use admin client to list all users from auth
      final response = await SupabaseConfig.adminClient.auth.admin.listUsers();

      // Extract email addresses from authenticated users
      final authenticatedEmails = <String>{};
      for (var user in response) {
        if (user.email != null && user.email!.isNotEmpty) {
          authenticatedEmails.add(user.email!.toLowerCase());
        }
      }

      print(
        'Found ${authenticatedEmails.length} authenticated users in Supabase Auth',
      );
      return authenticatedEmails;
    } catch (e) {
      print('Error fetching authenticated users: $e');
      print(
        'Make sure you have set the service role key in supabase_config.dart',
      );
      return {};
    }
  }

  /// Get the staff member who sent back a lead (last person who had it assigned)
  static Future<String?> getLeadSentBackBy(int leadId) async {
    try {
      // Get notes for this lead to find who sent it back
      final notes = await getLeadNotes(leadId);

      // Look for notes about sending back or unassigning
      for (var note in notes) {
        final description = note['description']?.toString().toLowerCase() ?? '';
        if (description.contains('sent back') ||
            description.contains('unassigned') ||
            description.contains('returned')) {
          // Try to extract staff name from note
          final noteText = note['description']?.toString() ?? '';
          // Pattern: "Lead sent back by [Name]" or similar
          if (noteText.contains('by ')) {
            final parts = noteText.split('by ');
            if (parts.length > 1) {
              return parts[1].trim();
            }
          }
        }
      }

      // Fallback: Check addedfrom field in latest note
      if (notes.isNotEmpty) {
        final addedFrom = notes.first['addedfrom']?.toString();
        if (addedFrom != null && addedFrom != '1') {
          // Get staff by ID
          final staffData = await _client
              .from('tblstaff')
              .select('firstname, lastname')
              .eq('staffid', addedFrom)
              .limit(1);

          if (staffData.isNotEmpty) {
            final firstName = staffData[0]['firstname'] ?? '';
            final lastName = staffData[0]['lastname'] ?? '';
            return '$firstName $lastName'.trim();
          }
        }
      }

      return null;
    } catch (e) {
      print('Error getting sent back by info: $e');
      return null;
    }
  }

  /// Get the reassignment date for a lead (when it was last assigned to someone)
  static Future<String?> getLeadReassignmentDate(int leadId) async {
    try {
      // Get notes for this lead to find when it was reassigned
      final notes = await getLeadNotes(leadId);

      // Look for notes about assignment/reassignment
      for (var note in notes) {
        final description = note['description']?.toString().toLowerCase() ?? '';
        if (description.contains('assigned to') ||
            description.contains('reassigned to')) {
          // Return the date of this note
          return note['dateadded']?.toString();
        }
      }

      return null;
    } catch (e) {
      print('Error getting reassignment date: $e');
      return null;
    }
  }

  /// Create or update auth user using admin client with specific password
  static Future<bool> createOrUpdateAuthUser({
    required String email,
    required String password,
  }) async {
    try {
      // Use admin client to create/update user
      final adminClient = SupabaseConfig.adminClient;

      // Try to create the user
      try {
        await adminClient.auth.admin.createUser(
          AdminUserAttributes(
            email: email,
            password: password,
            emailConfirm: true, // Auto-confirm email
          ),
        );
        print('Created Supabase Auth user for $email');
        return true;
      } catch (createError) {
        print('User might exist, trying to update: $createError');

        // If user exists, update the password
        try {
          // Get user by email
          final users = await adminClient.auth.admin.listUsers();
          final user = users.firstWhere(
            (u) => u.email?.toLowerCase() == email.toLowerCase(),
          );

          // Update password
          await adminClient.auth.admin.updateUserById(
            user.id,
            attributes: AdminUserAttributes(password: password),
          );
          print('Updated password for existing user $email');
          return true;
        } catch (updateError) {
          print('Error updating user: $updateError');
          return false;
        }
      }
    } catch (e) {
      print('Error in createOrUpdateAuthUser: $e');
      return false;
    }
  }

  /// Store credentials in tblauth_credentials table
  static Future<bool> storeCredentials({
    required int staffId,
    required String email,
    required String password,
    String? notes,
  }) async {
    try {
      // Check if credentials already exist
      final existing = await _client
          .from('tblauth_credentials')
          .select('id')
          .eq('email', email)
          .limit(1);

      if (existing.isNotEmpty) {
        // Update existing
        await _client
            .from('tblauth_credentials')
            .update({
              'password': password,
              'staff_id': staffId,
              'updated_at': DateTime.now().toIso8601String(),
              if (notes != null) 'notes': notes,
            })
            .eq('email', email);
        print('Updated credentials for $email');
      } else {
        // Insert new
        await _client.from('tblauth_credentials').insert({
          'staff_id': staffId,
          'email': email,
          'password': password,
          'is_active': true,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
          if (notes != null) 'notes': notes,
        });
        print('Stored new credentials for $email');
      }
      return true;
    } catch (e) {
      print('Error storing credentials: $e');
      return false;
    }
  }

  /// Get all credentials from tblauth_credentials
  static Future<List<Map<String, dynamic>>> getAllCredentials() async {
    try {
      final response = await _client
          .from('tblauth_credentials')
          .select('*')
          .order('email');
      return response.cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching credentials: $e');
      return [];
    }
  }

  /// Sync all staff with Supabase Auth and credentials table
  static Future<Map<String, dynamic>> syncAllStaffCredentials() async {
    try {
      final staff = await getEmployees();
      int successCount = 0;
      int failCount = 0;
      final List<Map<String, String>> results = [];

      for (var employee in staff) {
        if (employee.email == null || employee.email!.isEmpty) {
          failCount++;
          results.add({
            'email': 'N/A',
            'name': employee.fullName,
            'status': 'FAILED - No email',
            'password': 'N/A',
          });
          continue;
        }

        // Generate a new password
        final password = _generateSimplePassword(employee.firstname ?? 'User');

        // Create/update in Supabase Auth
        final authSuccess = await createOrUpdateAuthUser(
          email: employee.email!,
          password: password,
        );

        // Store in credentials table
        final credSuccess = await storeCredentials(
          staffId: employee.staffid,
          email: employee.email!,
          password: password,
          notes: 'Synced on ${DateTime.now()}',
        );

        // Update tblstaff
        await _client
            .from('tblstaff')
            .update({'password': password})
            .eq('staffid', employee.staffid);

        if (authSuccess && credSuccess) {
          successCount++;
          results.add({
            'email': employee.email!,
            'name': employee.fullName,
            'status': 'SUCCESS',
            'password': password,
          });
        } else {
          failCount++;
          results.add({
            'email': employee.email!,
            'name': employee.fullName,
            'status': 'FAILED - Auth or DB error',
            'password': password,
          });
        }
      }

      return {
        'success': true,
        'total': staff.length,
        'successCount': successCount,
        'failCount': failCount,
        'results': results,
      };
    } catch (e) {
      print('Error syncing staff credentials: $e');
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Generate a simple, memorable password
  static String _generateSimplePassword(String firstName) {
    // Format: FirstnameXXX (e.g., "John123" or "Sarah456")
    final name = firstName.isNotEmpty ? firstName : 'User';
    final namePart = name[0].toUpperCase() + name.substring(1).toLowerCase();
    final now = DateTime.now();
    final numberPart = (now.second * 10 + now.millisecond % 100)
        .toString()
        .padLeft(3, '0');
    return '$namePart$numberPart';
  }

  /// Get leads for a specific staff member (by email)
  static Future<List<Lead>> getLeadsForUser(String userEmail) async {
    try {
      print('Fetching leads for user: $userEmail');

      // First, get the staff member by email (case-insensitive)
      // Try exact match first
      var staffData = await _client
          .from('tblstaff')
          .select('*')
          .eq('email', userEmail)
          .limit(1);

      // If no exact match, try case-insensitive search
      if (staffData.isEmpty) {
        print(
          'No exact email match, trying case-insensitive search for: $userEmail',
        );
        try {
          final allStaff = await _client.from('tblstaff').select('*');

          for (var staff in allStaff) {
            final staffEmail = staff['email']?.toString().toLowerCase().trim();
            if (staffEmail == userEmail.toLowerCase().trim()) {
              staffData = [staff];
              print('Found staff with case-insensitive match');
              break;
            }
          }
        } catch (e) {
          print('Error searching for staff: $e');
        }
      }

      if (staffData.isEmpty) {
        print('No staff member found with email: $userEmail');
        print('Please verify the email in tblstaff table matches: $userEmail');
        return [];
      }

      final staff = Employee.fromJson(staffData[0]);
      final staffIdInt = staff.staffid;
      final staffIdString = staffIdInt.toString();

      print('Found staff member with ID: $staffIdString (int: $staffIdInt)');

      // Fetch leads from Supabase - handle both string and integer assigned values
      // Use OR query to match both formats efficiently
      final allLeadsMap = <int, dynamic>{};
      List<dynamic> supabaseLeadsData = [];

      try {
        // Use OR query to efficiently match both string and integer formats
        final orCondition =
            'assigned.eq.$staffIdString,assigned.eq.$staffIdInt';
        supabaseLeadsData = await _client
            .from('tblleads')
            .select('*')
            .or(orCondition)
            .order('dateadded', ascending: false);

        for (var lead in supabaseLeadsData) {
          final id = int.tryParse(lead['id'].toString()) ?? 0;
          if (id > 0) {
            allLeadsMap[id] = lead;
          }
        }

        print(
          'Found ${supabaseLeadsData.length} leads using OR query for staff $staffIdString',
        );
      } catch (e) {
        print('Error with OR query, trying separate queries: $e');

        // Fallback: try separate queries
        try {
          // Try string query
          final stringMatches = await _client
              .from('tblleads')
              .select('*')
              .eq('assigned', staffIdString)
              .order('dateadded', ascending: false);

          for (var lead in stringMatches) {
            final id = int.tryParse(lead['id'].toString()) ?? 0;
            if (id > 0) allLeadsMap[id] = lead;
          }
          print(
            'Found ${stringMatches.length} leads with assigned=$staffIdString',
          );
        } catch (e2) {
          print('Error with string query: $e2');
        }

        try {
          // Try integer query
          final intMatches = await _client
              .from('tblleads')
              .select('*')
              .eq('assigned', staffIdInt)
              .order('dateadded', ascending: false);

          for (var lead in intMatches) {
            final id = int.tryParse(lead['id'].toString()) ?? 0;
            if (id > 0) allLeadsMap[id] = lead;
          }
          print('Found ${intMatches.length} leads with assigned=$staffIdInt');
        } catch (e3) {
          print('Error with integer query: $e3');
        }
      }

      final allLeadsData = allLeadsMap.values.toList();

      print(
        'Total unique leads found: ${allLeadsData.length} for staff $staffIdString (${staff.fullName})',
      );

      // Debug: Print a sample of assigned values if no leads found
      if (allLeadsData.isEmpty) {
        print('WARNING: No leads found for staff $staffIdString');
        print('Checking sample leads to understand assigned field format...');
        try {
          final sampleLeads = await _client
              .from('tblleads')
              .select('id, assigned, name')
              .limit(10);

          print('Sample leads assigned values:');
          for (var lead in sampleLeads) {
            final assigned = lead['assigned'];
            final assignedType = assigned.runtimeType;
            print(
              '  Lead ${lead['id']}: assigned=$assigned (type: $assignedType)',
            );
          }
        } catch (e) {
          print('Error checking sample leads: $e');
        }
      }

      // Fetch all status for enrichment
      final statusData = await _client.from('tblleads_status').select('*');

      final statusMap = <String, LeadStatus>{};
      for (var status in statusData) {
        final leadStatus = LeadStatus.fromJson(status);
        statusMap[leadStatus.id.toString()] = leadStatus;
      }

      // Batch check for notes existence (count only, not full notes - much faster)
      final leadIds = allLeadsData
          .map((l) => int.tryParse(l['id'].toString()) ?? 0)
          .where((id) => id > 0)
          .toList();
      final leadsWithNotes = <int>{};

      if (leadIds.isNotEmpty) {
        try {
          // Query to get only rel_id (much faster than loading all notes)
          // Build OR filter for multiple lead IDs
          var query = _client
              .from('tblnotes')
              .select('rel_id')
              .eq('rel_type', 'lead');

          if (leadIds.length == 1) {
            query = query.eq('rel_id', leadIds.first);
          } else {
            // For multiple IDs, build OR conditions
            final orConditions = leadIds.map((id) => 'rel_id.eq.$id').join(',');
            query = query.or(orConditions);
          }

          final notesCount = await query;

          for (var note in notesCount) {
            final relId = int.tryParse(note['rel_id'].toString()) ?? 0;
            if (relId > 0) {
              leadsWithNotes.add(relId);
            }
          }
        } catch (e) {
          print('Error checking notes existence: $e');
        }
      }

      // Enrich leads with status data
      final leads = <Lead>[];
      for (var leadJson in allLeadsData) {
        try {
          final lead = Lead.fromJson(leadJson);

          // Enrich with staff data (current user)
          lead.staffName = staff.fullName;
          lead.staffEmail = staff.email;
          lead.staffCode = staff.staffIdentifi;

          // Enrich with status data
          if (lead.status != null && lead.status!.isNotEmpty) {
            final statusObj = statusMap[lead.status];
            if (statusObj != null) {
              lead.statusName = statusObj.name;
              lead.statusColor = statusObj.color;
            }
          }

          // Use dateassigned field directly (much faster than searching notes)
          final leadId = int.tryParse(lead.id.toString()) ?? 0;
          final hasNotes = leadsWithNotes.contains(leadId);

          // Set reassigned date from lead's dateassigned field
          lead.reassignedDate = lead.dateassigned;

          // Determine if lead is newly assigned
          // NEW if: dateassigned within 48 hours AND (no notes AND lastcontact is null/empty or same as dateassigned)
          try {
            final assignmentDateStr = lead.dateassigned ?? lead.dateadded;
            if (assignmentDateStr != null) {
              final assignedDate = DateTime.parse(assignmentDateStr);
              final now = DateTime.now();
              final difference = now.difference(assignedDate);

              if (difference.inHours <= 48) {
                // Check if user has interacted (has notes or updated lastcontact)
                final hasLastContact =
                    lead.lastcontact != null &&
                    lead.lastcontact!.isNotEmpty &&
                    lead.lastcontact != assignmentDateStr &&
                    lead.lastcontact != lead.dateadded;

                // Lead is NEW if assigned recently AND no interaction yet
                lead.isNewlyAssigned = !hasNotes && !hasLastContact;
              } else {
                lead.isNewlyAssigned = false;
              }
            } else {
              lead.isNewlyAssigned = false;
            }
          } catch (e) {
            lead.isNewlyAssigned = false;
          }

          leads.add(lead);
        } catch (e) {
          print('Error parsing lead from JSON: $e, lead data: $leadJson');
          // Skip this lead and continue with others
        }
      }

      // Sort all leads by dateadded descending
      leads.sort((a, b) {
        final dateA = a.dateadded ?? '';
        final dateB = b.dateadded ?? '';
        return dateB.compareTo(dateA);
      });

      print('Enriched ${leads.length} leads for user');
      return leads;
    } catch (e, stackTrace) {
      print('Error fetching user leads: $e');
      print('Stack trace: $stackTrace');
      return [];
    }
  }

  /// Get total lead count for an employee by email
  static Future<int> getEmployeeLeadCount(String email) async {
    try {
      // First get staff ID (use ilike for case-insensitive matching)
      final staffResponse = await _client
          .from('tblstaff')
          .select('staffid')
          .ilike('email', email)
          .limit(1)
          .maybeSingle();

      if (staffResponse == null) {
        print('Warning: No staff found for email $email (count check)');
        return 0;
      }

      final staffId = staffResponse['staffid'];
      final staffIdString = staffId.toString();

      // Robust counting: Fetch IDs and count unique
      // This matches the logic in getLeadsForUser which needed fallbacks
      final Set<int> uniqueLeadIds = {};

      try {
        // Try the optimal OR query first
        final response = await _client
            .from('tblleads')
            .select('id')
            .or('assigned.eq.$staffId,assigned.eq.$staffIdString');

        for (var item in response) {
          final id = int.tryParse(item['id'].toString()) ?? 0;
          if (id > 0) uniqueLeadIds.add(id);
        }
      } catch (e) {
        print('Error with OR query count, trying separate queries: $e');

        // Fallback 1: Match by String ID
        try {
          final stringMatches = await _client
              .from('tblleads')
              .select('id')
              .eq('assigned', staffIdString);

          for (var item in stringMatches) {
            final id = int.tryParse(item['id'].toString()) ?? 0;
            if (id > 0) uniqueLeadIds.add(id);
          }
        } catch (_) {}

        // Fallback 2: Match by Int ID (if different)
        if (staffId is int) {
          try {
            final intMatches = await _client
                .from('tblleads')
                .select('id')
                .eq('assigned', staffId);

            for (var item in intMatches) {
              final id = int.tryParse(item['id'].toString()) ?? 0;
              if (id > 0) uniqueLeadIds.add(id);
            }
          } catch (_) {}
        }
      }

      return uniqueLeadIds.length;
    } catch (e) {
      print('Error getting employee lead count: $e');
      return 0;
    }
  }
}
