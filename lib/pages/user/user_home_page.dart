import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/leads_service.dart';
import '../../providers/auth_provider.dart';
import '../../models/lead.dart';
import '../../config/supabase_config.dart';
import '../../utils/app_gradients.dart';
import 'my_site_visits_page.dart';
import '../common/edit_lead_dialog.dart';
import '../../services/notification_service.dart';
import '../common/reminder_dialog.dart';

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  List<Lead> leads = [];
  List<Lead> filteredLeads = [];
  List<LeadStatus> statuses = [];
  bool isLoading = true;
  String userEmail = '';
  String userName = '';
  String searchQuery = '';
  String selectedStatus = 'All';
  String selectedDateRange = 'All Time';
  DateTime? selectedLastContactDate;
  int currentPage = 1;
  int itemsPerPage = 50;
  Employee? _currentEmployee;

  final TextEditingController _searchController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _startNotificationTimer();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    final notificationService = NotificationService();
    await notificationService.init();
    await notificationService.requestPermissions();

    // Listen for notification taps
    notificationService.onNotificationTap.listen((payload) {
      if (payload != null && mounted) {
        // payload format: "leadId|leadName|phone"
        final parts = payload.split('|');
        if (parts.length >= 3) {
          showDialog(
            context: context,
            builder: (context) => ReminderDialog(
              leadName: parts[1],
              phoneNumber: parts[2],
              note: parts.length > 3 ? parts[3] : null,
            ),
          );
        }
      }
    });
  }

  Future<void> _setAlarm(Lead lead) async {
    // Show Date Picker
    final DateTime now = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6366F1),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null) return;

    if (!mounted) return;

    // Show Time Picker
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6366F1),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime == null) return;

    final DateTime scheduledTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (scheduledTime.isBefore(now)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot set alarm in the past')),
        );
      }
      return;
    }

    // Schedule Notification
    final leadId = int.tryParse(lead.id.toString()) ?? 0;
    if (leadId == 0) return;

    final notificationService = NotificationService();
    await notificationService.scheduleNotification(
      id: leadId,
      title: 'Call Reminder: ${lead.name}',
      body: 'Time to call ${lead.name}',
      scheduledTime: scheduledTime,
      payload: '$leadId|${lead.name}|${lead.phonenumber ?? ""}|Reminder',
    );

    // Persist Alarm for Foreground Checking
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'alarm_time_$leadId',
      scheduledTime.toIso8601String(),
    );
    await prefs.setString(
      'alarm_info_$leadId',
      '${lead.name}|${lead.phonenumber ?? ""}',
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.alarm_on, color: Colors.white),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Alarm Set!'),
                  Text(
                    'Reminder set for ${_formatAlarmDate(scheduledTime)} at ${_formatAlarmTime(pickedTime)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatAlarmDate(DateTime date) {
    return '${date.day}/${date.month}';
  }

  String _formatAlarmTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Timer? _notificationTimer;

  @override
  void dispose() {
    _notificationTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _startNotificationTimer() {
    _notificationTimer?.cancel();
    _notificationTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _checkNewAssignments();
      _checkAlarms();
    });
  }

  Future<void> _checkAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final now = DateTime.now();

    for (String key in keys) {
      if (key.startsWith('alarm_time_')) {
        final timeStr = prefs.getString(key);
        if (timeStr != null) {
          final scheduledTime = DateTime.parse(timeStr);
          // Check if alarm is due (within last minute or now)
          // We use a small buffer so we don't miss it if timer is slightly off
          // But also don't want to re-trigger old alarms endlessly
          final leadIdStr = key.replaceAll('alarm_time_', '');

          if (now.isAfter(scheduledTime) &&
              now.difference(scheduledTime).inMinutes < 2) {
            final infoStr = prefs.getString('alarm_info_$leadIdStr');

            if (infoStr != null) {
              final parts = infoStr.split('|');
              if (parts.length >= 2) {
                if (mounted) {
                  showDialog(
                    context: context,
                    builder: (context) => ReminderDialog(
                      leadName: parts[0],
                      phoneNumber: parts[1],
                      note: parts.length > 2 ? parts[2] : null,
                    ),
                  );
                }
              }
            }
            // Clear alarm after firing
            await prefs.remove(key);
            await prefs.remove('alarm_info_$leadIdStr');
          } else if (now.difference(scheduledTime).inMinutes >= 2) {
            // Cleanup old alarms
            await prefs.remove(key);
            await prefs.remove('alarm_info_$leadIdStr');
          }
        }
      }
    }
  }

  Future<void> _checkNewAssignments() async {
    if (userEmail.isEmpty) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastKnownCountKey = 'lead_count_$userEmail';

      final currentCount = await LeadsService.getEmployeeLeadCount(userEmail);
      final savedCount = prefs.getInt(lastKnownCountKey);

      // If we don't have a saved count (first run), or if counts match, just save and return
      if (savedCount == null) {
        await prefs.setInt(lastKnownCountKey, currentCount);

        return;
      }

      // If we have more leads than before
      if (currentCount > savedCount) {
        final diff = currentCount - savedCount;
        print(
          '🔔 DETECTED NEW ASSIGNMENTS: $diff (Current: $currentCount, Saved: $savedCount)',
        );

        // Show System Notification
        try {
          final notificationService = NotificationService();
          await notificationService.showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000, // Unique ID
            title: 'New Lead Assigned!',
            body:
                'You have $diff new lead${diff == 1 ? '' : 's'} assigned to you.',
            payload: 'NEW_LEAD',
          );
        } catch (e) {
          print('Error showing notification: $e');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'New Lead Assignment!',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'You have $diff new lead${diff == 1 ? '' : 's'} assigned to you.',
                          style: GoogleFonts.inter(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              action: SnackBarAction(
                label: 'VIEW',
                textColor: Colors.white,
                backgroundColor: Colors.white.withOpacity(0.2),
                onPressed: () => _loadUserData(),
              ),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          );

          // Refresh the list to show new leads
          _loadUserData();
        }
      }

      // Always update the saved count to the current count
      if (currentCount != savedCount) {
        await prefs.setInt(lastKnownCountKey, currentCount);
      }
    } catch (e) {
      print('❌ Error checking for new assignments: $e');
    }
  }

  Future<void> _loadUserData() async {
    setState(() => isLoading = true);
    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (user != null) {
        userEmail = user.email ?? '';

        // Fetch user-specific leads
        leads = await LeadsService.getLeadsForUser(userEmail);
        statuses = await LeadsService.getStatuses();

        print('✅ Loaded ${leads.length} leads for user: $userEmail');
        print('✅ Loaded ${statuses.length} statuses');

        // Get user name and employee info from first lead's staff info
        if (leads.isNotEmpty) {
          if (leads.first.staffName != null) {
            userName = leads.first.staffName!;
          }
          if (leads.first.assigned != null) {
            // Fetch employee details
            try {
              final response = await SupabaseConfig.client
                  .from('tblstaff')
                  .select()
                  .eq('staffid', leads.first.assigned!)
                  .single();
              _currentEmployee = Employee.fromJson(response);
            } catch (e) {
              print('Error loading employee details: $e');
            }
          }
        }

        // Filter leads immediately after loading
        _filterLeads();
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
      print('❌ Stack trace: ${StackTrace.current}');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _filterLeads() {
    if (!mounted) return;

    final newFilteredLeads = leads.where((lead) {
      final matchesSearch =
          searchQuery.isEmpty ||
          (lead.name?.toLowerCase().contains(searchQuery.toLowerCase()) ??
              false) ||
          (lead.email?.toLowerCase().contains(searchQuery.toLowerCase()) ??
              false) ||
          (lead.phonenumber?.toLowerCase().contains(
                searchQuery.toLowerCase(),
              ) ??
              false);

      final matchesStatus =
          selectedStatus == 'All' ||
          (statuses.isNotEmpty &&
              lead.status ==
                  statuses
                      .firstWhere(
                        (s) => s.name == selectedStatus,
                        orElse: () => statuses.first,
                      )
                      .id
                      .toString());

      bool matchesDateRange = true;
      if (selectedDateRange != 'All Time') {
        if (lead.dateadded == null) {
          matchesDateRange = false;
        } else {
          try {
            final date = DateTime.parse(lead.dateadded!).toLocal();
            final now = DateTime.now();

            if (selectedDateRange == 'Today') {
              matchesDateRange =
                  date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
            } else if (selectedDateRange == 'This Week') {
              // Calculate start of the week (Monday)
              final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
              final startOfStartOfWeek = DateTime(
                startOfWeek.year,
                startOfWeek.month,
                startOfWeek.day,
              );
              matchesDateRange =
                  date.isAfter(startOfStartOfWeek) ||
                  date.isAtSameMomentAs(startOfStartOfWeek);
            } else if (selectedDateRange == 'This Month') {
              matchesDateRange =
                  date.year == now.year && date.month == now.month;
            }
          } catch (e) {
            matchesDateRange = false;
          }
        }
      }

      bool matchesLastContactDate = true;
      if (selectedLastContactDate != null) {
        if (lead.lastcontact == null) {
          matchesLastContactDate = false;
        } else {
          try {
            final contactDate = DateTime.parse(lead.lastcontact!).toLocal();
            final selectedDate = selectedLastContactDate!;

            // Check if dates are on the same day
            matchesLastContactDate =
                contactDate.year == selectedDate.year &&
                contactDate.month == selectedDate.month &&
                contactDate.day == selectedDate.day;
          } catch (e) {
            matchesLastContactDate = false;
          }
        }
      }

      return matchesSearch &&
          matchesStatus &&
          matchesDateRange &&
          matchesLastContactDate;
    }).toList();

    // Sort by newly assigned first, then by reassignment date, then by dateadded
    newFilteredLeads.sort((a, b) {
      // First, prioritize newly assigned leads
      if (a.isNewlyAssigned && !b.isNewlyAssigned) return -1;
      if (!a.isNewlyAssigned && b.isNewlyAssigned) return 1;

      // If both are newly assigned (or both are not), sort by reassignment date
      if (a.reassignedDate != null && b.reassignedDate != null) {
        try {
          final dateA = DateTime.parse(a.reassignedDate!).toLocal();
          final dateB = DateTime.parse(b.reassignedDate!).toLocal();
          final comparison = dateB.compareTo(dateA); // Latest first
          if (comparison != 0) return comparison;
        } catch (e) {
          // If parsing fails, continue to next sorting criteria
        }
      }

      // If one has reassignment date and other doesn't
      if (a.reassignedDate != null && b.reassignedDate == null) return -1;
      if (a.reassignedDate == null && b.reassignedDate != null) return 1;

      // Finally, sort by dateadded (latest first)
      if (a.dateadded == null && b.dateadded == null) return 0;
      if (a.dateadded == null) return 1;
      if (b.dateadded == null) return -1;

      try {
        final dateA = DateTime.parse(a.dateadded!).toLocal();
        final dateB = DateTime.parse(b.dateadded!).toLocal();
        return dateB.compareTo(dateA); // Descending order (latest first)
      } catch (e) {
        return 0;
      }
    });

    // Update filtered leads synchronously to ensure they show up immediately
    if (mounted) {
      setState(() {
        filteredLeads = newFilteredLeads;
      });
    }
  }

  // Update a single lead without reloading everything
  Future<void> _updateSingleLead(int leadId) async {
    try {
      // Fetch the updated lead from the database
      final response = await SupabaseConfig.client
          .from('tblleads')
          .select('''
            *,
            tblleads_status(name, color),
            tblstaff!tblleads_assigned_fkey(staffid, firstname, lastname, email)
          ''')
          .eq('id', leadId)
          .single();

      final updatedLead = Lead.fromJson(response);

      // Update the lead in the local list
      final index = leads.indexWhere((lead) => lead.id == leadId);
      if (index != -1) {
        setState(() {
          leads[index] = updatedLead;
        });
        // Re-filter to update the display
        _filterLeads();
      }
    } catch (e) {
      print('❌ Error updating single lead: $e');
    }
  }

  int _getStatusFilterCount() {
    if (selectedStatus == 'All') return 0;

    // Get the status ID from the selected status name
    final statusId = statuses
        .firstWhere(
          (s) => s.name == selectedStatus,
          orElse: () => statuses.first,
        )
        .id
        .toString();

    // Count leads matching the selected status (ignoring other filters for count)
    return leads.where((lead) => lead.status == statusId).length;
  }

  String _getStatusFilterName() {
    if (selectedStatus == 'All') return '';
    return selectedStatus;
  }

  Map<String, Color> _getStatusColorMap(String? statusName) {
    if (statusName == null) {
      return {'primary': Colors.grey, 'light': Colors.grey.shade100};
    }

    switch (statusName.toLowerCase()) {
      case 'new':
      case 'in follow-up':
        return {
          'primary': const Color(0xFF3B82F6),
          'light': const Color(0xFFDCEEFF),
        };
      case 'contacted':
      case 'in progress':
        return {
          'primary': const Color(0xFF8B5CF6),
          'light': const Color(0xFFF3E8FF),
        };
      case 'qualified':
      case 'visit done':
        return {
          'primary': const Color(0xFF10B981),
          'light': const Color(0xFFD1FAE5),
        };
      case 'nurturing':
      case 'proposal made':
        return {
          'primary': const Color(0xFFF59E0B),
          'light': const Color(0xFFFEF3C7),
        };
      case 'hot lead':
      case 'hot':
      case 'bad timing':
        return {
          'primary': const Color(0xFFEF4444),
          'light': const Color(0xFFFEE2E2),
        };
      case 'cold lead':
      case 'cold':
      case 'lost':
      case 'junk':
        return {
          'primary': const Color(0xFF6B7280),
          'light': const Color(0xFFF3F4F6),
        };
      default:
        return {
          'primary': const Color(0xFF6366F1),
          'light': const Color(0xFFE0E7FF),
        };
    }
  }

  Future<void> _showAddLeadDialog() async {
    if (_currentEmployee == null) {
      // Try to load employee info first
      final user = SupabaseConfig.client.auth.currentUser;
      if (user != null) {
        try {
          final response = await SupabaseConfig.client
              .from('tblstaff')
              .select()
              .eq('email', user.email ?? '')
              .limit(1)
              .single();
          _currentEmployee = Employee.fromJson(response);
        } catch (e) {
          print('Error loading employee: $e');
        }
      }

      if (_currentEmployee == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Unable to load employee information. Please try again.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) =>
          _AddLeadDialog(employee: _currentEmployee!, statuses: statuses),
    );

    if (result == true && mounted) {
      // Refresh leads list after adding
      await _loadUserData();
    }
  }

  // Helper method to format date for display
  String _formatNoteDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          if (difference.inMinutes == 0) {
            return 'Just now';
          }
          return '${difference.inMinutes}m ago';
        }
        return '${difference.inHours}h ago';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateStr;
    }
  }

  // Build the notes list widget - separate method for reliability
  Widget _buildNotesList(
    List<Map<String, dynamic>> displayNotes,
    List<Map<String, dynamic>> savedInitialNotes,
    BuildContext ctx,
  ) {
    // Determine which notes to actually display
    final notesToShow = displayNotes.isNotEmpty
        ? displayNotes
        : (savedInitialNotes.isNotEmpty
              ? savedInitialNotes
              : <Map<String, dynamic>>[]);

    // If no notes, show empty state
    if (notesToShow.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.note_outlined,
              size: 72,
              color: Colors.white.withOpacity(0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'No notes yet',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Add your first note above',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.white.withOpacity(0.4),
              ),
            ),
          ],
        ),
      );
    }

    // Build the list of note widgets directly
    return ListView.builder(
      key: ValueKey('notes_list_${notesToShow.length}'),
      itemCount: notesToShow.length,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        if (index >= notesToShow.length) {
          return const SizedBox.shrink();
        }

        final note = notesToShow[index];
        if (note.isEmpty || note['description'] == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildNoteItem(note, ctx),
        );
      },
    );
  }

  // Optimized note item builder with RepaintBoundary for performance
  Widget _buildNoteItem(Map<String, dynamic> note, BuildContext ctx) {
    final description = note['description']?.toString() ?? 'No description';
    final dateStr = note['dateadded']?.toString() ?? '';
    final authorName = note['author_name']?.toString() ?? 'Unknown';
    final formattedDate = _formatNoteDate(dateStr);

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    description,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: description));
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: const Row(
                              children: [
                                Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text('Copied to clipboard'),
                              ],
                            ),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: Colors.white.withOpacity(0.5),
                ),
                const SizedBox(width: 6),
                Text(
                  formattedDate,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.person_outline_rounded,
                  size: 13,
                  color: Colors.white.withOpacity(0.5),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    authorName,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNotesDialog(Lead lead) async {
    final initialNotes = await LeadsService.getLeadNotes(
      int.parse(lead.id.toString()),
    );

    if (!mounted) return;

    final noteController = TextEditingController();

    // Store initialNotes in a variable that persists across the dialog lifecycle
    final savedInitialNotes = List<Map<String, dynamic>>.from(initialNotes);

    // Use a ValueNotifier to persist notes across rebuilds on web
    final notesNotifier = ValueNotifier<List<Map<String, dynamic>>>(
      savedInitialNotes,
    );

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Use ValueListenableBuilder to ensure notes are always displayed
            // This is critical for web where rebuilds can lose state
            // First, ensure ValueNotifier has the initial notes
            if (notesNotifier.value.isEmpty && savedInitialNotes.isNotEmpty) {
              notesNotifier.value = List<Map<String, dynamic>>.from(
                savedInitialNotes,
              );
            }

            return ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: notesNotifier,
              builder: (context, notes, _) {
                // Always use savedInitialNotes as fallback - this ensures notes are always shown
                final displayNotes = notes.isNotEmpty
                    ? notes
                    : savedInitialNotes;

                // Debug: Print to verify notes are available
                print(
                  'User Notes - displayNotes: ${displayNotes.length}, savedInitialNotes: ${savedInitialNotes.length}, notesNotifier: ${notes.length}',
                );

                return Dialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    width: MediaQuery.of(context).size.width > 600
                        ? 500
                        : MediaQuery.of(context).size.width * 0.9,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.8,
                      maxWidth: MediaQuery.of(context).size.width > 600
                          ? 500
                          : MediaQuery.of(context).size.width * 0.9,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1F2937), Color(0xFF111827)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: AppGradients.prismCard,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xFF6366F1).withOpacity(0.5),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.sticky_note_2_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Notes for ${lead.name}',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Add Note Section
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF374151).withOpacity(0.5),
                                const Color(0xFF1F2937).withOpacity(0.3),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF6366F1).withOpacity(0.5),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add New Note',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: noteController,
                                maxLines: 3,
                                style: GoogleFonts.inter(color: Colors.white),
                                decoration: InputDecoration(
                                  hintText: 'Enter note...',
                                  hintStyle: GoogleFonts.inter(
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFF1F2937),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: const Color(
                                        0xFF6366F1,
                                      ).withOpacity(0.5),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: const Color(
                                        0xFF6366F1,
                                      ).withOpacity(0.3),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Color(0xFF6366F1),
                                      width: 2,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.all(12),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  if (noteController.text.isNotEmpty) {
                                    try {
                                      await LeadsService.addLeadNote(
                                        int.parse(lead.id.toString()),
                                        noteController.text,
                                      );
                                      noteController.clear();
                                      // Reload notes
                                      final updatedNotes =
                                          await LeadsService.getLeadNotes(
                                            int.parse(lead.id.toString()),
                                          );
                                      // Update the ValueNotifier - this will trigger ValueListenableBuilder rebuild
                                      notesNotifier.value =
                                          List<Map<String, dynamic>>.from(
                                            updatedNotes,
                                          );

                                      // Clear "New" indicator when note is added
                                      // Note: The indicator will be cleared when dialog is closed and list refreshes
                                      setState(() {
                                        lead.isNewlyAssigned = false;
                                      });

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Note added successfully',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Error adding note: $e',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  }
                                },
                                icon: const Icon(Icons.add, size: 18),
                                label: Text(
                                  'Add Note',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF6366F1),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Notes Header
                        Row(
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              color: Color(0xFF6366F1),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Previous Notes',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF6366F1).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${displayNotes.length}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6366F1),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Notes List - Rebuilt with direct rendering
                        Expanded(
                          child: _buildNotesList(
                            displayNotes,
                            savedInitialNotes,
                            ctx,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    ).then((_) {
      // Clean up ValueNotifier
      notesNotifier.dispose();
      // Update only this lead to refresh the "NEW" badge
      _updateSingleLead(lead.id);
    });
  }

  Future<void> _launchWhatsApp(String? phone) async {
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No phone number available')),
      );
      return;
    }

    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final url = Uri.parse('https://wa.me/$cleanPhone');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch WhatsApp')),
        );
      }
    }
  }

  Future<void> _openWhatsApp(Lead lead) async {
    final phoneNumber = lead.phonenumber?.replaceAll(RegExp(r'[^\d+]'), '');
    if (phoneNumber == null || phoneNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No phone number available')),
      );
      return;
    }

    final message = Uri.encodeComponent(
      'Hello ${lead.name ?? "there"}, I hope you are doing well.',
    );
    final whatsappUrl = 'https://wa.me/$phoneNumber?text=$message';

    try {
      final Uri url = Uri.parse(whatsappUrl);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening WhatsApp: $e')));
      }
    }
  }

  Widget _buildDateRangeFilterDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: selectedDateRange,
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF6366F1)),
        items: ['All Time', 'Today', 'This Week', 'This Month']
            .map((range) => DropdownMenuItem(value: range, child: Text(range)))
            .toList(),
        onChanged: (value) {
          setState(() {
            selectedDateRange = value!;
            _filterLeads();
          });
        },
      ),
    );
  }

  Widget _buildLastContactDatePicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selectedLastContactDate != null
              ? const Color(0xFF6366F1)
              : const Color(0xFFE5E7EB),
          width: selectedLastContactDate != null ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedLastContactDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(
                        primary: Color(0xFF6366F1),
                        onPrimary: Colors.white,
                        onSurface: Color(0xFF111827),
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() {
                  selectedLastContactDate = picked;
                  _filterLeads();
                });
              }
            },
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: Color(0xFF6366F1),
                ),
                const SizedBox(width: 8),
                Text(
                  selectedLastContactDate != null
                      ? 'Last Contact: ${selectedLastContactDate!.day}/${selectedLastContactDate!.month}/${selectedLastContactDate!.year}'
                      : 'Last Contact: All',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: selectedLastContactDate != null
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: selectedLastContactDate != null
                        ? const Color(0xFF6366F1)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          if (selectedLastContactDate != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: () {
                setState(() {
                  selectedLastContactDate = null;
                  _filterLeads();
                });
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 14,
                  color: Color(0xFFEF4444),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      drawer: _buildSidebarMenu(),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Get isMobile from constraints to avoid MediaQuery access issues
            final isMobile = constraints.maxWidth < 768;
            return Column(
              children: [
                // Header
                Container(
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 16 : 24,
                    isMobile ? 16 : 24,
                    isMobile ? 16 : 24,
                    isMobile ? 20 : 24,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppGradients.headerGradient,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x30667eea),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                        spreadRadius: -4,
                      ),
                    ],
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(28),
                      bottomRight: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Menu Button with better styling
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  _scaffoldKey.currentState?.openDrawer();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Icon(
                                    Icons.menu_rounded,
                                    color: Colors.white,
                                    size: isMobile ? 24 : 26,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Profile Avatar with better design
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.white, Color(0xFFF3F4F6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF667eea),
                                    Color(0xFF764ba2),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                Icons.person_rounded,
                                color: Colors.white,
                                size: isMobile ? 20 : 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // User Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userName.isEmpty ? 'Employee' : userName,
                                  style: GoogleFonts.inter(
                                    fontSize: isMobile ? 18 : 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.2),
                                        offset: const Offset(0, 2),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  userEmail,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.white.withOpacity(0.85),
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),

                          // Leads Count Badge
                          if (!isMobile || leads.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withOpacity(0.25),
                                    Colors.white.withOpacity(0.15),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.folder_special_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${leads.length}${isMobile ? "" : " Leads"}',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Filtered Leads Count Badge
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF6366F1,
                                  ).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.filter_list,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${filteredLeads.length} Leads',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Logout Button
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () async {
                                  final authProvider =
                                      Provider.of<AuthProvider>(
                                        context,
                                        listen: false,
                                      );
                                  await authProvider.signOut();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Icon(
                                    Icons.logout_rounded,
                                    color: Colors.white,
                                    size: isMobile ? 20 : 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isMobile ? 16 : 20),
                      // Search and Filter
                      isMobile
                          ? Column(
                              children: [
                                // Search Field with modern design
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.95),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (value) {
                                      searchQuery = value;
                                      _filterLeads();
                                    },
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF111827),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Search leads...',
                                      hintStyle: GoogleFonts.inter(
                                        color: const Color(0xFF9CA3AF),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      prefixIcon: Container(
                                        margin: const EdgeInsets.all(10),
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF6366F1),
                                              Color(0xFF8B5CF6),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.search_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide.none,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide.none,
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF6366F1),
                                          width: 2,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 16,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.95),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.08,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: DropdownButton<String>(
                                          value: selectedStatus,
                                          isExpanded: true,
                                          underline: const SizedBox(),
                                          icon: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.arrow_drop_down_rounded,
                                              color: Color(0xFF6366F1),
                                              size: 20,
                                            ),
                                          ),
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF111827),
                                          ),
                                          items: [
                                            const DropdownMenuItem(
                                              value: 'All',
                                              child: Text('All Status'),
                                            ),
                                            ...statuses.map((status) {
                                              return DropdownMenuItem(
                                                value: status.name,
                                                child: Text(
                                                  status.name ?? 'Unknown',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              );
                                            }).toList(),
                                          ],
                                          onChanged: (value) {
                                            setState(() {
                                              selectedStatus = value!;
                                              _filterLeads();
                                            });
                                          },
                                          selectedItemBuilder: (context) {
                                            return [
                                              const Text('All Status'),
                                              ...statuses.map((status) {
                                                return Text(
                                                  status.name ?? 'Unknown',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                );
                                              }).toList(),
                                            ];
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.95),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.08,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: DropdownButton<String>(
                                          value: selectedDateRange,
                                          isExpanded: true,
                                          underline: const SizedBox(),
                                          icon: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF3F4F6),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.arrow_drop_down_rounded,
                                              color: Color(0xFF6366F1),
                                              size: 20,
                                            ),
                                          ),
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF111827),
                                          ),
                                          items:
                                              [
                                                    'All Time',
                                                    'Today',
                                                    'This Week',
                                                    'This Month',
                                                  ]
                                                  .map(
                                                    (range) => DropdownMenuItem(
                                                      value: range,
                                                      child: Text(
                                                        range,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                          onChanged: (value) {
                                            setState(() {
                                              selectedDateRange = value!;
                                              _filterLeads();
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                // ADDED: Last Contact Date Picker for Mobile
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.95),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.08,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: _buildLastContactDatePicker(),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF10B981),
                                        Color(0xFF059669),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF10B981,
                                        ).withOpacity(0.4),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => _showAddLeadDialog(),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 16,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(
                                                  0.3,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Icon(
                                                Icons.add_rounded,
                                                size: 18,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Add Lead',
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: TextField(
                                      controller: _searchController,
                                      onChanged: (value) {
                                        searchQuery = value;
                                        _filterLeads();
                                      },
                                      decoration: InputDecoration(
                                        hintText: 'Search leads...',
                                        hintStyle: GoogleFonts.inter(
                                          color: const Color(0xFF9CA3AF),
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.search,
                                          color: Color(0xFF6366F1),
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 14,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: DropdownButton<String>(
                                    value: selectedStatus,
                                    underline: const SizedBox(),
                                    icon: const Icon(
                                      Icons.arrow_drop_down,
                                      color: Color(0xFF6366F1),
                                    ),
                                    items: [
                                      const DropdownMenuItem(
                                        value: 'All',
                                        child: Text('All Status'),
                                      ),
                                      ...statuses.map((status) {
                                        return DropdownMenuItem(
                                          value: status.name,
                                          child: Text(status.name ?? 'Unknown'),
                                        );
                                      }).toList(),
                                    ],
                                    onChanged: (value) {
                                      setState(() {
                                        selectedStatus = value!;
                                        _filterLeads();
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                _buildDateRangeFilterDropdown(),
                                const SizedBox(width: 12),
                                _buildLastContactDatePicker(),
                                const SizedBox(width: 12),
                                // Add Lead Button
                                ElevatedButton.icon(
                                  onPressed: () => _showAddLeadDialog(),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(
                                    'Add Lead',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF10B981),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ],
                            ),
                    ],
                  ),
                ),

                // Leads Table
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredLeads.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.assignment_outlined,
                                size: 80,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No leads assigned',
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'You don\'t have any leads assigned yet',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: const Color(0xFF9CA3AF),
                                ),
                              ),
                            ],
                          ),
                        )
                      : _buildLeadsTable(isMobile),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLeadsTable(bool isMobile) {
    return Container(
      margin: EdgeInsets.all(isMobile ? 12 : 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Table Header - Hide on mobile
          if (!isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF667eea).withOpacity(0.1),
                    const Color(0xFF764ba2).withOpacity(0.05),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Alarm',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Name',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Email',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Contact',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Project',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Typology',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Last Contact',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Notes',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Status',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Send Back',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Actions',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Table Body
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: filteredLeads.length,
              itemBuilder: (context, index) {
                final lead = filteredLeads[index];
                final colorMap = _getStatusColorMap(lead.statusName);
                // Use the isMobile parameter passed from parent
                if (isMobile) {
                  return _buildLeadCard(lead, colorMap);
                }
                return _buildTableRow(lead, colorMap, index);
              },
            ),
          ),
        ],
      ),
    );
  }

  // Mobile-friendly card layout for leads
  Widget _buildLeadCard(Lead lead, Map<String, Color> colorMap) {
    final bgColor = lead.isNewlyAssigned
        ? const Color(0xFFF0FDF4)
        : Colors.white;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border(
          left: lead.isNewlyAssigned
              ? const BorderSide(color: Color(0xFF10B981), width: 4)
              : BorderSide.none,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section with gradient background
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorMap['light']!,
                    colorMap['light']!.withOpacity(0.3),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Avatar, Name/Email, Actions
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar with first letter
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              colorMap['primary']!,
                              colorMap['primary']!.withOpacity(0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: colorMap['primary']!.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            (lead.name?.isNotEmpty ?? false)
                                ? lead.name!.substring(0, 1).toUpperCase()
                                : 'U',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Name and Email
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // NEW badge on separate line if present
                            if (lead.isNewlyAssigned) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF10B981),
                                      Color(0xFF059669),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withOpacity(0.4),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.fiber_new,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'NEW LEAD',
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              lead.name ?? 'Unknown',
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                                letterSpacing: -0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (lead.email != null &&
                                lead.email!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.email_outlined,
                                    size: 12,
                                    color: const Color(0xFF6B7280),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      lead.email!,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: const Color(0xFF6B7280),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      // More options menu
                      InkWell(
                        onTap: () => _showLeadDetailsDialog(lead),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.more_vert_rounded,
                            size: 20,
                            color: colorMap['primary'],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Status Badge - Tappable to change status
                  GestureDetector(
                    onTap: () {
                      print('Status badge tapped for lead: ${lead.name}');
                      _showMobileStatusSelector(lead);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorMap['primary']!.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colorMap['primary']!.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colorMap['primary'],
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: colorMap['primary']!.withOpacity(0.4),
                                  blurRadius: 4,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              lead.statusName ?? 'Unknown',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: colorMap['primary'],
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 20,
                            color: colorMap['primary'],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phone Number - Make it clickable
                  if (lead.phonenumber != null && lead.phonenumber!.isNotEmpty)
                    InkWell(
                      onTap: () async {
                        final Uri phoneUri = Uri(
                          scheme: 'tel',
                          path: lead.phonenumber,
                        );
                        if (await canLaunchUrl(phoneUri)) {
                          await launchUrl(phoneUri);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.phone_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                lead.phonenumber!,
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.call_rounded,
                              size: 20,
                              color: Colors.white.withOpacity(0.8),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Project and Typology Row
                  Row(
                    children: [
                      // Project Tag
                      if (lead.project != null && lead.project!.isNotEmpty)
                        Expanded(
                          child: _buildMobileEditableField(
                            'Project',
                            lead.project!,
                            Icons.apartment_rounded,
                            const Color(0xFF8B5CF6),
                            () => _editProject(lead),
                          ),
                        ),
                      if (lead.project != null &&
                          lead.project!.isNotEmpty &&
                          lead.typology != null &&
                          lead.typology!.isNotEmpty)
                        const SizedBox(width: 8),
                      // Typology Tag
                      if (lead.typology != null && lead.typology!.isNotEmpty)
                        Expanded(
                          child: _buildMobileEditableField(
                            'Type',
                            lead.typology!,
                            Icons.home_rounded,
                            const Color(0xFFF59E0B),
                            () => _editTypology(lead),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Last Contact
                  if (lead.lastcontact != null && lead.lastcontact!.isNotEmpty)
                    _buildMobileEditableField(
                      'Last Contact',
                      _formatDate(lead.lastcontact ?? lead.dateadded),
                      Icons.calendar_today_rounded,
                      const Color(0xFF06B6D4),
                      () => _updateLastContactDate(lead),
                    ),

                  const SizedBox(height: 16),

                  // Actions Row with better styling
                  Row(
                    children: [
                      // Edit Button
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final result = await showDialog(
                              context: context,
                              builder: (context) => EditLeadDialog(
                                lead: lead,
                                statuses: statuses,
                              ),
                            );
                            if (result == true) {
                              _loadUserData();
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFC7D2FE),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: Color(0xFF6366F1),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Edit',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFF6366F1),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Alarm Button
                      Expanded(
                        child: InkWell(
                          onTap: () => _setAlarm(lead),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFCD34D),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.alarm_add_rounded,
                                  size: 18,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Alarm',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFFD97706),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Notes Button
                      Expanded(
                        child: InkWell(
                          onTap: () => _showNotesDialog(lead),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF3E8FF), Color(0xFFE9D5FF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFD8B4FE),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.sticky_note_2_rounded,
                                  size: 18,
                                  color: Color(0xFF7C3AED),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Notes',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFF7C3AED),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // WhatsApp Button
                      Expanded(
                        child: InkWell(
                          onTap: () => _openWhatsApp(lead),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF86EFAC),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.chat_rounded,
                                  size: 18,
                                  color: Color(0xFF16A34A),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'WhatsApp',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFF16A34A),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileEditableField(
    String label,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    Color bgColor;
    Color borderColor;

    if (color == const Color(0xFF8B5CF6)) {
      bgColor = const Color(0xFFF3E8FF);
      borderColor = const Color(0xFFE9D5FF);
    } else if (color == const Color(0xFFF59E0B)) {
      bgColor = const Color(0xFFFEF3C7);
      borderColor = const Color(0xFFFDE68A);
    } else if (color == const Color(0xFF06B6D4)) {
      bgColor = const Color(0xFFCFFAFE);
      borderColor = const Color(0xFFA5F3FC);
    } else {
      bgColor = const Color(0xFFE0E7FF);
      borderColor = const Color(0xFFC7D2FE);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [bgColor, bgColor.withOpacity(0.5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableRow(Lead lead, Map<String, Color> colorMap, int index) {
    final bgColor = index.isEven ? Colors.white : const Color(0xFFF9FAFB);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: lead.isNewlyAssigned
            ? const Color(0xFFF0FDF4) // Light green background for new leads
            : bgColor,
        border: Border(
          left: lead.isNewlyAssigned
              ? const BorderSide(
                  color: Color(0xFF10B981), // Green accent border
                  width: 4,
                )
              : BorderSide.none,
          bottom: BorderSide(
            color: const Color(0xFFE5E7EB).withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Alarm Button
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _setAlarm(lead),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFCD34D)),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.alarm_add_rounded,
                      size: 16,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Info Button
          InkWell(
            onTap: () => _showLeadDetailsDialog(lead),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color(0xFF6366F1).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.info_outline,
                size: 14,
                color: Color(0xFF6366F1),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // NEW Badge for recently reassigned leads
          if (lead.isNewlyAssigned)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF10B981).withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.new_releases,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'NEW',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Name
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorMap['primary']!,
                          colorMap['primary']!.withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        (lead.name?.isNotEmpty ?? false)
                            ? lead.name!.substring(0, 1).toUpperCase()
                            : 'U',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      lead.name ?? 'No Name',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF111827),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Email
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                lead.email ?? 'N/A',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF6B7280),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // Contact (Phone)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.phone,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPhoneNumbers(lead.phonenumber)),
                ],
              ),
            ),
          ),
          // Project (Editable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _editProject(lead),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF8B5CF6).withOpacity(0.1),
                        const Color(0xFF6366F1).withOpacity(0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF8B5CF6).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(
                          Icons.business_center_outlined,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lead.project ?? 'N/A',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF6B7280),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Typology (Editable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _editTypology(lead),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF8B5CF6).withOpacity(0.1),
                        const Color(0xFF6366F1).withOpacity(0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF8B5CF6).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Expanded(
                        child: Text(
                          lead.typology ?? 'N/A',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF8B5CF6),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.edit,
                        size: 12,
                        color: Color(0xFF8B5CF6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Last Contact (Editable with Calendar)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _updateLastContactDate(lead),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF10B981).withOpacity(0.1),
                        const Color(0xFF059669).withOpacity(0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF10B981).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 12,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatDate(lead.lastcontact),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF10B981),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Notes (Clickable Icon)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _showNotesDialog(lead),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFF59E0B).withOpacity(0.1),
                        const Color(0xFFF59E0B).withOpacity(0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.sticky_note_2_outlined,
                        size: 14,
                        color: Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'View',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Status (Editable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: PopupMenuButton<String>(
                onSelected: (value) => _updateStatus(lead, value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorMap['light'],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colorMap['primary']!, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Expanded(
                        child: Text(
                          lead.statusName ?? 'Unknown',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorMap['primary'],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 16,
                        color: colorMap['primary'],
                      ),
                    ],
                  ),
                ),
                itemBuilder: (context) => statuses.map((status) {
                  final statusColorMap = _getStatusColorMap(status.name);
                  return PopupMenuItem<String>(
                    value: status.id.toString(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColorMap['light'],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        status.name ?? 'Unknown',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColorMap['primary'],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Send Back
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: InkWell(
                  onTap: () => _sendBackLead(lead),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEF4444).withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Actions (Edit & WhatsApp)
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () async {
                        final result = await showDialog(
                          context: context,
                          builder: (context) =>
                              EditLeadDialog(lead: lead, statuses: statuses),
                        );
                        if (result == true) {
                          _loadUserData();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: Color(0xFF6366F1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _launchWhatsApp(lead.phonenumber),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF25D366), Color(0xFF128C7E)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF25D366).withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/img/whatsapp.png',
                          width: 20,
                          height: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendBackLead(Lead lead) async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.arrow_back,
                color: Color(0xFFEF4444),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Send Back Lead',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to send back this lead?',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lead: ${lead.name}',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Email: ${lead.email ?? "N/A"}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEF4444)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFFDC2626),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This lead will be sent back to admin for reassignment.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF991B1B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text(
              'Send Back',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // Update lead to mark as sent back (unassign and add note)
        // Note: Status and dateadded are preserved to maintain lead position
        await LeadsService.updateLeadAssignment(
          int.parse(lead.id.toString()),
          'Unassigned',
        );

        // Add a note about sending back
        await LeadsService.addLeadNote(
          int.parse(lead.id.toString()),
          'Lead sent back by ${userName.isNotEmpty ? userName : userEmail} - Reason: Employee requested reassignment',
        );

        // Update only this lead
        await _updateSingleLead(lead.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lead sent back to admin successfully'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error sending back lead: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // Helper method to build phone numbers display (handles multiple numbers)
  Widget _buildPhoneNumbers(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.isEmpty) {
      return Text(
        'N/A',
        style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)),
      );
    }

    // Split phone numbers by "/" if multiple exist
    final phoneNumbers = phoneNumber
        .split('/')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    if (phoneNumbers.length == 1) {
      // Single phone number - display normally
      return Text(
        phoneNumbers[0],
        style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF6B7280)),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    } else {
      // Multiple phone numbers - display vertically
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: phoneNumbers.map((phone) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              phone,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF6B7280),
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          );
        }).toList(),
      );
    }
  }

  Future<void> _editTypology(Lead lead) async {
    final controller = TextEditingController(text: lead.typology ?? '');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Typology',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Typology',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await LeadsService.updateLeadTypology(
          int.parse(lead.id.toString()),
          result,
        );

        // Add a note to track interaction (so "NEW" badge doesn't reappear on refresh)
        try {
          await LeadsService.addLeadNote(
            int.parse(lead.id.toString()),
            'Typology updated to $result',
          );
        } catch (e) {
          // Note: If note creation fails, continue anyway
          print('Could not add typology change note: $e');
        }

        setState(() {
          lead.typology = result;
          // Clear "New" indicator when typology is changed
          lead.isNewlyAssigned = false;
        });

        // Update only this lead
        await _updateSingleLead(lead.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Typology updated successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating typology: $e')),
          );
        }
      }
    }
  }

  Future<void> _editProject(Lead lead) async {
    final controller = TextEditingController(text: lead.project ?? '');

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Project',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Project',
            hintText: 'Enter project name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await LeadsService.updateLeadProject(
          int.parse(lead.id.toString()),
          result,
        );

        // Add a note to track interaction (so "NEW" badge doesn't reappear on refresh)
        try {
          await LeadsService.addLeadNote(
            int.parse(lead.id.toString()),
            'Project updated to $result',
          );
        } catch (e) {
          // Note: If note creation fails, continue anyway
          print('Could not add project change note: $e');
        }

        setState(() {
          lead.project = result;
          // Clear "New" indicator when project is changed
          lead.isNewlyAssigned = false;
        });

        // Update only this lead
        await _updateSingleLead(lead.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Project updated successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error updating project: $e')));
        }
      }
    }
  }

  Future<void> _showLeadDetailsDialog(Lead lead) async {
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          constraints: const BoxConstraints(maxHeight: 700),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Lead Details',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Lead #${lead.id}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              // Details List
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCopyableDetailRow(
                        ctx,
                        'Full Name',
                        lead.name ?? 'N/A',
                        Icons.person_outline,
                        const Color(0xFF6366F1),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Email ID',
                        lead.email ?? 'N/A',
                        Icons.email_outlined,
                        const Color(0xFF3B82F6),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Contact Number',
                        lead.phonenumber ?? 'N/A',
                        Icons.phone_outlined,
                        const Color(0xFF10B981),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Project',
                        lead.project ?? 'N/A',
                        Icons.business_center_outlined,
                        const Color(0xFF8B5CF6),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Typology',
                        lead.typology ?? 'N/A',
                        Icons.category_outlined,
                        const Color(0xFFF59E0B),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Purpose',
                        lead.purpose ?? 'N/A',
                        Icons.flag_outlined,
                        const Color(0xFFEC4899),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Lead Status',
                        lead.statusName ?? 'N/A',
                        Icons.flag_outlined,
                        const Color(0xFFEF4444),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Date Added',
                        lead.dateadded ?? 'N/A',
                        Icons.calendar_today_outlined,
                        const Color(0xFF6B7280),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Date Assigned',
                        lead.dateassigned ?? 'N/A',
                        Icons.event_outlined,
                        const Color(0xFF6B7280),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Last Contact',
                        lead.lastcontact ?? 'N/A',
                        Icons.access_time_outlined,
                        const Color(0xFF6B7280),
                      ),
                      if (lead.company != null && lead.company!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Company',
                          lead.company ?? 'N/A',
                          Icons.business_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.title != null && lead.title!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Title',
                          lead.title ?? 'N/A',
                          Icons.work_outline,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.description != null &&
                          lead.description!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Description',
                          lead.description ?? 'N/A',
                          Icons.description_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.address != null && lead.address!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Address',
                          lead.address ?? 'N/A',
                          Icons.location_on_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.city != null && lead.city!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'City',
                          lead.city ?? 'N/A',
                          Icons.location_city_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.state != null && lead.state!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'State',
                          lead.state ?? 'N/A',
                          Icons.map_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.country != null && lead.country!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Country',
                          lead.country ?? 'N/A',
                          Icons.public_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.website != null && lead.website!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Website',
                          lead.website ?? 'N/A',
                          Icons.language_outlined,
                          const Color(0xFF6B7280),
                        ),
                      if (lead.leadValue != null)
                        _buildCopyableDetailRow(
                          ctx,
                          'Lead Value',
                          '\$${lead.leadValue!.toStringAsFixed(2)}',
                          Icons.attach_money_outlined,
                          const Color(0xFF10B981),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              // Close Button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    'Close',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCopyableDetailRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF111827),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: value));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ $label copied to clipboard!'),
                              backgroundColor: Colors.green,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFF6366F1).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.copy,
                          size: 16,
                          color: Color(0xFF6366F1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Show mobile-friendly status selector bottom sheet
  Future<void> _showMobileStatusSelector(Lead lead) async {
    if (statuses.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loading statuses... Please try again in a moment.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    final currentStatusId = lead.status ?? '';
    final currentStatusName = lead.statusName ?? 'Unknown';
    final currentColorMap = _getStatusColorMap(currentStatusName);

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) => Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.swap_horiz_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Change Status',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lead.name ?? 'Unknown Lead',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: const Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Current Status
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Status',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: currentColorMap['light'],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: currentColorMap['primary']!.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: currentColorMap['primary'],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            currentStatusName,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: currentColorMap['primary'],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Status Options List
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: statuses.length,
                  itemBuilder: (context, index) {
                    final status = statuses[index];
                    final statusId = status.id.toString();
                    final isSelected = statusId == currentStatusId;
                    final statusColorMap = _getStatusColorMap(status.name);
                    final statusColor = statusColorMap['primary']!;
                    final statusBgColor = statusColorMap['light']!;

                    return InkWell(
                      onTap: () async {
                        if (statusId != currentStatusId) {
                          Navigator.pop(context);
                          await _updateStatus(lead, statusId);
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? statusBgColor.withOpacity(0.3)
                              : Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? statusColor : Colors.grey[200]!,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                status.name ?? 'Unknown',
                                style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: const Color(0xFF111827),
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_circle,
                                color: Color(0xFF6366F1),
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateStatus(Lead lead, String newStatusId) async {
    try {
      await LeadsService.updateLeadStatus(
        int.parse(lead.id.toString()),
        newStatusId,
      );

      final newStatus = statuses.firstWhere(
        (s) => s.id.toString() == newStatusId,
        orElse: () => statuses.first,
      );

      // Add a note to track interaction (so "NEW" badge doesn't reappear on refresh)
      try {
        await LeadsService.addLeadNote(
          int.parse(lead.id.toString()),
          'Status updated to ${newStatus.name}',
        );
      } catch (e) {
        // Note: If note creation fails, continue anyway
        print('Could not add status change note: $e');
      }

      setState(() {
        lead.statusName = newStatus.name;
        // Clear "New" indicator when status is changed
        lead.isNewlyAssigned = false;
      });

      // Update only this lead
      await _updateSingleLead(lead.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating status: $e')));
      }
    }
  }

  Future<void> _updateLastContactDate(Lead lead) async {
    DateTime? initialDate;
    try {
      if (lead.lastcontact != null && lead.lastcontact!.isNotEmpty) {
        initialDate = DateTime.parse(lead.lastcontact!);
      }
    } catch (e) {
      initialDate = DateTime.now();
    }

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF10B981),
              onPrimary: Colors.white,
              onSurface: Color(0xFF111827),
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null) {
      try {
        await LeadsService.updateLeadLastContact(
          int.parse(lead.id.toString()),
          selectedDate,
        );

        // Add a note to track interaction (so "NEW" badge doesn't reappear on refresh)
        try {
          await LeadsService.addLeadNote(
            int.parse(lead.id.toString()),
            'Last contact date updated to ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
          );
        } catch (e) {
          // Note: If note creation fails, continue anyway
          print('Could not add last contact note: $e');
        }

        setState(() {
          lead.lastcontact = selectedDate.toIso8601String();
          // Clear "New" indicator when last contact date is updated
          lead.isNewlyAssigned = false;
        });

        // Update only this lead
        await _updateSingleLead(lead.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Last contact date updated successfully'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating last contact: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return 'Not set';
    }

    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return 'Invalid';
    }
  }

  // Build Sidebar Menu
  Widget _buildSidebarMenu() {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(gradient: AppGradients.darkPrism),
        child: Column(
          children: [
            // Drawer Header
            Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    userName.isEmpty ? 'Employee' : userName,
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      userEmail,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            // Menu Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  _buildMenuTile(
                    icon: Icons.dashboard_outlined,
                    title: 'My Leads',
                    subtitle: '${leads.length} assigned leads',
                    isActive: true,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                  _buildMenuTile(
                    icon: Icons.event_available,
                    title: 'My Site Visits',
                    subtitle: 'Manage client visits',
                    onTap: () {
                      Navigator.pop(context);
                      if (_currentEmployee != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                MySiteVisitsPage(employee: _currentEmployee!),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Unable to load employee info'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            // Footer
            const Divider(color: Colors.white24, height: 1),
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildMenuTile(
                    icon: Icons.logout,
                    title: 'Logout',
                    subtitle: 'Sign out of account',
                    onTap: () async {
                      final authProvider = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      );
                      await authProvider.signOut();
                      // Navigation will be handled by AuthWrapper
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'CRM v1.0',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    bool isActive = false,
    int? badge,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.white.withOpacity(0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(isActive ? 0.3 : 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
            color: Colors.white,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: GoogleFonts.inter(fontSize: 11, color: Colors.white70),
              )
            : null,
        trailing: badge != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge.toString(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              )
            : const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white54,
                size: 16,
              ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// Add Lead Dialog Widget for Employee
class _AddLeadDialog extends StatefulWidget {
  final Employee employee;
  final List<LeadStatus> statuses;

  const _AddLeadDialog({required this.employee, required this.statuses});

  @override
  State<_AddLeadDialog> createState() => _AddLeadDialogState();
}

class _AddLeadDialogState extends State<_AddLeadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _projectController = TextEditingController();
  final _typologyController = TextEditingController();
  final _purposeController = TextEditingController();

  String? _selectedStatusId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Set default status to "New" (usually ID 2)
    if (widget.statuses.isNotEmpty) {
      final newStatus = widget.statuses.firstWhere(
        (s) => (s.name?.toLowerCase().contains('new') ?? false) || s.id == 2,
        orElse: () => widget.statuses.first,
      );
      _selectedStatusId = newStatus.id.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _projectController.dispose();
    _typologyController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate that at least name or email is provided
    if (_nameController.text.trim().isEmpty &&
        _emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter at least a name or email'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await LeadsService.createLead(
        name: _nameController.text.trim().isEmpty
            ? null
            : _nameController.text.trim(),
        email: _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        phonenumber: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        assigned: widget.employee.staffid
            .toString(), // Auto-assign to current employee
        status: _selectedStatusId,
        typology: _typologyController.text.trim().isEmpty
            ? null
            : _typologyController.text.trim(),
        project: _projectController.text.trim().isEmpty
            ? null
            : _projectController.text.trim(),
        purpose: _purposeController.text.trim().isEmpty
            ? null
            : _purposeController.text.trim(),
      );

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Lead created successfully'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to create lead'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isSubmitting = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 768;
          return Container(
            width: isMobile ? null : 700,
            constraints: BoxConstraints(
              maxHeight: isMobile ? 600 : 700,
              maxWidth: isMobile ? double.infinity : 700,
            ),
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            decoration: ShapeDecoration(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
              ),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Add New Lead',
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF111827),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, size: isMobile ? 20 : 24),
                        padding: EdgeInsets.all(isMobile ? 8 : 12),
                        constraints: BoxConstraints(
                          minWidth: isMobile ? 36 : 48,
                          minHeight: isMobile ? 36 : 48,
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  SizedBox(height: isMobile ? 12 : 20),
                  const Divider(),
                  SizedBox(height: isMobile ? 12 : 16),

                  // Form Fields - Scrollable
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 0 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Lead Information Section
                          Text(
                            'Lead Information',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 14 : 16,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6366F1),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 12),
                          TextFormField(
                            controller: _nameController,
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Full Name *',
                              labelStyle: GoogleFonts.inter(
                                fontSize: isMobile ? 12 : 14,
                              ),
                              hintText: 'Enter lead full name',
                              hintStyle: GoogleFonts.inter(
                                fontSize: isMobile ? 13 : 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: Icon(
                                Icons.person_outline,
                                size: isMobile ? 18 : 20,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 16,
                                vertical: isMobile ? 12 : 16,
                              ),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 12),
                          isMobile
                              ? Column(
                                  children: [
                                    TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      style: GoogleFonts.inter(
                                        fontSize: isMobile ? 13 : 14,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Contact Number',
                                        labelStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 12 : 14,
                                        ),
                                        hintText: '+1 234 567 8900',
                                        hintStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 13 : 14,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        prefixIcon: Icon(
                                          Icons.phone_outlined,
                                          size: isMobile ? 18 : 20,
                                        ),
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 12 : 16,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isMobile ? 8 : 12),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      style: GoogleFonts.inter(
                                        fontSize: isMobile ? 13 : 14,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Email ID',
                                        labelStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 12 : 14,
                                        ),
                                        hintText: 'name@example.com',
                                        hintStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 13 : 14,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        prefixIcon: Icon(
                                          Icons.email_outlined,
                                          size: isMobile ? 18 : 20,
                                        ),
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 12 : 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        decoration: InputDecoration(
                                          labelText: 'Contact Number',
                                          hintText: '+1 234 567 8900',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.phone_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _emailController,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        decoration: InputDecoration(
                                          labelText: 'Email ID',
                                          hintText: 'name@example.com',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.email_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                          SizedBox(height: isMobile ? 8 : 12),
                          TextFormField(
                            controller: _projectController,
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Project',
                              labelStyle: GoogleFonts.inter(
                                fontSize: isMobile ? 12 : 14,
                              ),
                              hintText: 'Enter project name',
                              hintStyle: GoogleFonts.inter(
                                fontSize: isMobile ? 13 : 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: Icon(
                                Icons.business_center_outlined,
                                size: isMobile ? 18 : 20,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 16,
                                vertical: isMobile ? 12 : 16,
                              ),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 12),
                          isMobile
                              ? Column(
                                  children: [
                                    TextFormField(
                                      controller: _typologyController,
                                      style: GoogleFonts.inter(
                                        fontSize: isMobile ? 13 : 14,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Typology',
                                        labelStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 12 : 14,
                                        ),
                                        hintText: 'Enter typology type',
                                        hintStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 13 : 14,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        prefixIcon: Icon(
                                          Icons.category_outlined,
                                          size: isMobile ? 18 : 20,
                                        ),
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 12 : 16,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isMobile ? 8 : 12),
                                    TextFormField(
                                      controller: _purposeController,
                                      style: GoogleFonts.inter(
                                        fontSize: isMobile ? 13 : 14,
                                      ),
                                      decoration: InputDecoration(
                                        labelText: 'Purpose',
                                        labelStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 12 : 14,
                                        ),
                                        hintText: 'Enter purpose',
                                        hintStyle: GoogleFonts.inter(
                                          fontSize: isMobile ? 13 : 14,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        prefixIcon: Icon(
                                          Icons.description_outlined,
                                          size: isMobile ? 18 : 20,
                                        ),
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 12 : 16,
                                          vertical: isMobile ? 12 : 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _typologyController,
                                        decoration: InputDecoration(
                                          labelText: 'Typology',
                                          hintText: 'Enter typology type',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.category_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _purposeController,
                                        decoration: InputDecoration(
                                          labelText: 'Purpose',
                                          hintText: 'Enter purpose',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.description_outlined,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                          SizedBox(height: isMobile ? 16 : 24),

                          // Status Section
                          Text(
                            'Status',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 14 : 16,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6366F1),
                            ),
                          ),
                          SizedBox(height: isMobile ? 8 : 12),
                          DropdownButtonFormField<String>(
                            value: _selectedStatusId,
                            isExpanded: true,
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Lead Status',
                              labelStyle: GoogleFonts.inter(
                                fontSize: isMobile ? 12 : 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: Icon(
                                Icons.flag_outlined,
                                size: isMobile ? 18 : 20,
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 16,
                                vertical: isMobile ? 12 : 16,
                              ),
                            ),
                            items: widget.statuses.map((status) {
                              return DropdownMenuItem<String>(
                                value: status.id.toString(),
                                child: Text(
                                  status.name ?? 'Unknown',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() => _selectedStatusId = value);
                            },
                            iconSize: isMobile ? 20 : 24,
                          ),

                          // Show assigned to info (read-only)
                          SizedBox(height: isMobile ? 8 : 12),
                          Container(
                            padding: EdgeInsets.all(isMobile ? 10 : 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF10B981).withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.person,
                                  color: const Color(0xFF10B981),
                                  size: isMobile ? 18 : 20,
                                ),
                                SizedBox(width: isMobile ? 6 : 8),
                                Expanded(
                                  child: Text(
                                    'Lead will be assigned to: ${widget.employee.fullName}',
                                    style: GoogleFonts.inter(
                                      fontSize: isMobile ? 12 : 13,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF10B981),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: isMobile ? 12 : 20),
                  const Divider(),
                  SizedBox(height: isMobile ? 12 : 16),

                  // Actions
                  isMobile
                      ? Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isSubmitting ? null : _submitForm,
                                icon: _isSubmitting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.add, size: 18),
                                label: Text(
                                  _isSubmitting ? 'Creating...' : 'Add Lead',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: isMobile ? 13 : 14,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => Navigator.pop(context),
                                child: Text(
                                  'Cancel',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: isMobile ? 13 : 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _isSubmitting ? null : _submitForm,
                              icon: _isSubmitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.add, size: 18),
                              label: Text(
                                _isSubmitting ? 'Creating...' : 'Add Lead',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
