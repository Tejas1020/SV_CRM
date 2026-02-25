import 'dart:async';
import 'dart:io'; // Add this
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb; // Add this
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:excel/excel.dart' hide Border; // Add this
import 'package:path_provider/path_provider.dart'; // Add this
import 'package:open_file/open_file.dart'; // Add this
import '../../config/supabase_config.dart';

import '../../services/leads_service.dart';
import '../../providers/auth_provider.dart';
import '../../models/lead.dart';
import '../../utils/app_gradients.dart';
import 'performance_analytics_page.dart';
import 'staff_management_page.dart';
import 'data_backup_page.dart';
import 'all_site_visits_page.dart';
import 'sent_back_leads_page.dart';
import 'admin_home_page_add_lead_dialog.dart';
import '../common/edit_lead_dialog.dart';
import '../common/searchable_selection_dialog.dart';
import '../../services/notification_service.dart';

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  List<Lead> leads = [];
  List<Lead> filteredLeads = [];
  List<Lead> paginatedLeads = [];
  List<Employee> employees = [];
  List<LeadStatus> statuses = [];
  bool isLoading = true;
  String? errorMessage;
  String searchQuery = '';
  String selectedStatus = 'All';
  String selectedAssigned = 'All';
  String selectedDateRange = 'All Time';
  DateTime? selectedLastContactDate;
  String userEmail = 'Loading...';

  // Pagination
  int currentPage = 1;
  int itemsPerPage = 20;
  int totalPages = 1;
  final TextEditingController _pageController = TextEditingController();

  // Notification system
  int sentBackLeadsCount = 0;
  int _lastNotifiedCount = 0; // Track last count we notified about
  Timer? _notificationTimer;
  bool _showNotification = false;
  Timer? _hideNotificationTimer;

  // Bulk Selection State
  final Set<int> _selectedLeadIds = {};
  bool get _allSelected =>
      paginatedLeads.isNotEmpty &&
      paginatedLeads.every((l) => _selectedLeadIds.contains(l.id));

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _toggleSelection(int leadId) {
    setState(() {
      if (_selectedLeadIds.contains(leadId)) {
        _selectedLeadIds.remove(leadId);
      } else {
        _selectedLeadIds.add(leadId);
      }
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_allSelected) {
        for (var lead in paginatedLeads) {
          _selectedLeadIds.remove(lead.id);
        }
      } else {
        for (var lead in paginatedLeads) {
          _selectedLeadIds.add(lead.id);
        }
      }
    });
  }

  void _selectAllFiltered() {
    setState(() {
      _selectedLeadIds.addAll(filteredLeads.map((l) => l.id));
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedLeadIds.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    print('🚀 AdminHomePage initState called');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    _hideNotificationTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    print('📦 Starting app initialization...');
    try {
      await _loadUserEmail();
      await _loadData();
      await _loadSentBackLeadsCount();
      _startNotificationTimer();
      print('🎉 Initialization complete!');
    } catch (e, stackTrace) {
      print('❌ Error during initialization: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          errorMessage = 'Failed to initialize: $e';
          isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUserEmail() async {
    try {
      final user = SupabaseConfig.client.auth.currentUser;
      if (mounted) {
        setState(() {
          userEmail = user?.email ?? 'User';
        });
      }
    } catch (e) {
      print('Error loading user email: $e');
      if (mounted) {
        setState(() {
          userEmail = 'User';
        });
      }
    }
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      print('Loading leads...');
      final loadedLeads = await LeadsService.getLeads();
      print('Loaded ${loadedLeads.length} leads');

      print('Loading employees...');
      final loadedEmployees = await LeadsService.getEmployees();
      print('Loaded ${loadedEmployees.length} employees');

      print('Loading statuses...');
      final loadedStatuses = await LeadsService.getStatuses();
      print('Loaded ${loadedStatuses.length} statuses');

      if (!mounted) return;

      setState(() {
        leads = loadedLeads;
        filteredLeads = loadedLeads;
        // Filter out inactive employees for assignment dropdowns
        employees = loadedEmployees.where((e) => e.active == 1).toList();
        statuses = loadedStatuses;
        isLoading = false;
        errorMessage = null;
      });

      _updatePagination();
      _pageController.text = currentPage.toString();

      print('✅ Data loaded successfully');
    } catch (e, stackTrace) {
      print('❌ Error loading data: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          isLoading = false;
          errorMessage = 'Failed to load data: $e';
        });
      }
    }
  }

  void _updateLeadLocally(Lead updatedLead) {
    setState(() {
      final index = leads.indexWhere((l) => l.id == updatedLead.id);
      if (index != -1) {
        leads[index] = updatedLead;
      }
      _filterLeads(resetPage: false); // Re-apply filters but keep current page
    });
  }

  void _filterLeads({bool resetPage = true}) {
    setState(() {
      filteredLeads = leads.where((lead) {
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
            selectedStatus == 'All' || lead.status == selectedStatus;

        final matchesAssigned =
            selectedAssigned == 'All' ||
            (selectedAssigned == 'Unassigned' &&
                (lead.assigned == null || lead.assigned!.isEmpty)) ||
            lead.assigned == selectedAssigned;

        bool matchesDateRange = true;
        if (selectedDateRange != 'All Time') {
          if (lead.dateadded == null) {
            matchesDateRange = false;
          } else {
            try {
              final date = DateTime.parse(lead.dateadded!);
              final now = DateTime.now();

              if (selectedDateRange == 'Today') {
                matchesDateRange =
                    date.year == now.year &&
                    date.month == now.month &&
                    date.day == now.day;
              } else if (selectedDateRange == 'This Week') {
                // Calculate start of the week (Monday)
                final startOfWeek = now.subtract(
                  Duration(days: now.weekday - 1),
                );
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
              final contactDate = DateTime.parse(lead.lastcontact!);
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
            matchesAssigned &&
            matchesDateRange &&
            matchesLastContactDate;
      }).toList();

      if (resetPage) {
        currentPage = 1;
        _clearSelection(); // Only clear selection when filters/search change
      } else {
        // Ensure currentPage is valid for new filtered data size
        final newTotalPages = (filteredLeads.length / itemsPerPage).ceil();
        if (newTotalPages > 0 && currentPage > newTotalPages) {
          currentPage = newTotalPages;
        } else if (newTotalPages == 0) {
          currentPage = 1;
        }
      }

      _updatePagination();
    });
  }

  void _updatePagination() {
    setState(() {
      totalPages = (filteredLeads.length / itemsPerPage).ceil();
      if (totalPages == 0) totalPages = 1;

      // Ensure currentPage is within bounds (defensive)
      if (currentPage < 1) currentPage = 1;
      if (currentPage > totalPages) currentPage = totalPages;

      final startIndex = (currentPage - 1) * itemsPerPage;
      // Defensive check for startIndex
      if (startIndex >= filteredLeads.length && filteredLeads.isNotEmpty) {
        currentPage = 1;
        // Recalculate start index
        // Don't recurse, just fix local var for this run if needed or let re-render handle it
        // But better to just let the next paint use correct values or return empty
      }

      final safeStartIndex = (currentPage - 1) * itemsPerPage;
      if (safeStartIndex < 0) {
        paginatedLeads = [];
      } else {
        final endIndex = (safeStartIndex + itemsPerPage).clamp(
          0,
          filteredLeads.length,
        );
        if (safeStartIndex < filteredLeads.length) {
          paginatedLeads = filteredLeads.sublist(safeStartIndex, endIndex);
        } else {
          paginatedLeads = [];
        }
      }

      _pageController.text = currentPage.toString();
    });
  }

  void _goToPage(int page) {
    setState(() {
      currentPage = page.clamp(1, totalPages);
      _updatePagination();
    });
  }

  Future<void> _loadSentBackLeadsCount() async {
    try {
      final count = await LeadsService.getSentBackLeadsCount();
      if (mounted) {
        // Check if there are new sent back leads (count increased)
        if (count > 0 && count > sentBackLeadsCount) {
          _showCustomNotification();

          // Show local notification if count increased from last notification
          if (count > _lastNotifiedCount) {
            final newLeadsCount = count - _lastNotifiedCount;
            try {
              // Get a sent back lead ID for the notification
              final sentBackLeads = leads
                  .where(
                    (lead) =>
                        lead.assigned == null ||
                        lead.assigned == '' ||
                        lead.assigned == 'Unassigned',
                  )
                  .toList();

              if (sentBackLeads.isNotEmpty) {
                await NotificationService().showLeadSentBackNotification(
                  leadId: sentBackLeads.first.id,
                  leadCount: newLeadsCount,
                );
                _lastNotifiedCount = count;
              }
            } catch (e) {
              print('Error showing local notification: $e');
            }
          }
        }

        setState(() {
          sentBackLeadsCount = count;
        });
      }
    } catch (e) {
      print('Error loading sent-back leads count: $e');
    }
  }

  void _showCustomNotification() {
    setState(() {
      _showNotification = true;
    });

    _hideNotificationTimer?.cancel();
    _hideNotificationTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) {
        setState(() {
          _showNotification = false;
        });
      }
    });
  }

  void _startNotificationTimer() {
    _notificationTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadSentBackLeadsCount(),
    );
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error opening WhatsApp: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null && !isLoading) {
      return _buildErrorScreen();
    }

    final isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      drawer: _buildDrawer(),
      body: isMobile
          ? _buildMobileLayout()
          : Stack(
              children: [
                Column(
                  children: [
                    _buildHeader(),
                    Expanded(child: _buildTable()),
                  ],
                ),
                if (_showNotification)
                  Positioned(
                    top: 90,
                    right: 20,
                    child: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.transparent,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '$sentBackLeadsCount Sent Back Lead${sentBackLeadsCount == 1 ? '' : 's'} Waiting',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 16),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _showNotification = false;
                                });
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SentBackLeadsPage(),
                                  ),
                                ).then((_) => _loadData());
                              },
                              style: TextButton.styleFrom(
                                backgroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                'VIEW',
                                style: GoogleFonts.inter(
                                  color: const Color(0xFFEF4444),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  _showNotification = false;
                                });
                              },
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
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

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              Text(
                'Error Loading Data',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Text(
                  errorMessage!,
                  style: GoogleFonts.inter(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    errorMessage = null;
                    isLoading = true;
                  });
                  _initializeApp();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      decoration: const BoxDecoration(
        gradient: AppGradients.headerGradient,
        boxShadow: [
          BoxShadow(
            color: Color(0x20667eea),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Menu Button
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  tooltip: 'Menu',
                ),
              ),
              const SizedBox(width: 16),

              // User Avatar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),

              // User Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      userEmail,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Leads Count Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.assignment, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${leads.length} Leads',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // Status Filter Badge (if active)
              if (selectedStatus != 'All') ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.flag, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '${_getStatusFilterName()}: ${_getStatusFilterCount()}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(width: 12),

              // Notification Icon
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    if (sentBackLeadsCount > 0) {
                      _showCustomNotification();
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),

              // Filtered Leads Count Badge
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
                      color: const Color(0xFF6366F1).withOpacity(0.3),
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
              const SizedBox(width: 12),

              // Logout Button
              IconButton(
                onPressed: () async {
                  final authProvider = Provider.of<AuthProvider>(
                    context,
                    listen: false,
                  );
                  await authProvider.signOut();
                  // Navigation will be handled by AuthWrapper
                },
                icon: const Icon(Icons.logout, color: Colors.white),
                tooltip: 'Logout',
              ),
            ],
          ),
          SizedBox(height: isMobile ? 12 : 20),

          // Search and Filter
          isMobile
              ? Column(
                  children: [
                    TextField(
                      onChanged: (value) {
                        searchQuery = value;
                        _filterLeads();
                      },
                      decoration: InputDecoration(
                        hintText: 'Search leads...',
                        hintStyle: GoogleFonts.inter(
                          color: const Color(0xFF9CA3AF),
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF6366F1),
                          size: 18,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _buildStatusFilterDropdown()),
                        const SizedBox(width: 8),
                        Expanded(child: _buildAssignedFilterDropdown()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildDateRangeFilterDropdown()),
                        const SizedBox(width: 8),
                        Expanded(child: _buildLastContactDatePicker()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AddLeadDialog(
                            employees: employees,
                            statuses: statuses,
                          ),
                        );
                        if (result == true && mounted) {
                          _loadData();
                        }
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        'Add Lead',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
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
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildStatusFilterDropdown(),
                    const SizedBox(width: 12),
                    _buildAssignedFilterDropdown(),
                    const SizedBox(width: 12),
                    _buildDateRangeFilterDropdown(),
                    const SizedBox(width: 12),
                    _buildLastContactDatePicker(),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AddLeadDialog(
                            employees: employees,
                            statuses: statuses,
                          ),
                        );
                        if (result == true && mounted) {
                          _loadData();
                        }
                      },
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
    );
  }

  int _getStatusFilterCount() {
    if (selectedStatus == 'All') return 0;
    return filteredLeads.length;
  }

  String _getStatusFilterName() {
    if (selectedStatus == 'All') return '';
    try {
      return statuses
              .firstWhere((s) => s.id.toString() == selectedStatus)
              .name ??
          '';
    } catch (e) {
      return '';
    }
  }

  Widget _buildStatusFilterDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: selectedStatus,
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF6366F1)),
        items: [
          const DropdownMenuItem(value: 'All', child: Text('All Status')),
          ...statuses.map((status) {
            return DropdownMenuItem(
              value: status.id.toString(),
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
    );
  }

  Widget _buildAssignedFilterDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: selectedAssigned,
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF6366F1)),
        items: [
          const DropdownMenuItem(value: 'All', child: Text('All Assigned')),
          const DropdownMenuItem(
            value: 'Unassigned',
            child: Text('Unassigned'),
          ),
          ...employees.map((employee) {
            return DropdownMenuItem(
              value: employee.staffid.toString(),
              child: Text(employee.fullName),
            );
          }).toList(),
        ],
        onChanged: (value) {
          setState(() {
            selectedAssigned = value!;
            _filterLeads();
          });
        },
      ),
    );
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

  Widget _buildTable() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (paginatedLeads.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No leads found',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          // Bulk Action Bar
          if (_selectedLeadIds.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Text(
                    '${_selectedLeadIds.length} Selected',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_selectedLeadIds.length < filteredLeads.length) ...[
                    const SizedBox(width: 16),
                    Container(
                      width: 1,
                      height: 20,
                      color: Colors.white.withOpacity(0.3),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: _selectAllFiltered,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Select all ${filteredLeads.length} leads',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: _performBulkExtract,
                    icon: const Icon(
                      Icons.download,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: Text(
                      'Extract',
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: _performBulkAssign,
                    icon: const Icon(
                      Icons.person_add,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: Text(
                      'Assign',
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: _performBulkStatusChange,
                    icon: const Icon(Icons.flag, color: Colors.white, size: 20),
                    label: Text(
                      'Status',
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  TextButton.icon(
                    onPressed: _performBulkDelete,
                    icon: const Icon(
                      Icons.delete,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: Text(
                      'Delete',
                      style: GoogleFonts.inter(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    onPressed: _clearSelection,
                    icon: const Icon(Icons.close, color: Colors.white),
                    tooltip: 'Clear Selection',
                  ),
                ],
              ),
            ),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                // Checkbox
                SizedBox(
                  width: 40,
                  child: Checkbox(
                    value: _allSelected,
                    onChanged: (_) => _toggleSelectAll(),
                    activeColor: const Color(0xFF7C3AED),
                  ),
                ),
                // Fixed-width spacer to align with info button
                const SizedBox(width: 40),
                const SizedBox(width: 12),
                _buildHeaderCell('NAME', flex: 2),
                _buildHeaderCell('STATUS', flex: 2),
                _buildHeaderCell('CONTACT DETAILS', flex: 2),
                _buildHeaderCell('PROJECT', flex: 2),
                _buildHeaderCell('TYPOLOGY', flex: 1),
                _buildHeaderCell('LAST CONTACT', flex: 2),
                _buildHeaderCell('ASSIGNED', flex: 2),
                _buildHeaderCell('NOTES', flex: 1),
                _buildHeaderCell('ACTIONS', flex: 1),
              ],
            ),
          ),

          // Table Body
          Expanded(
            child: ListView.builder(
              itemCount: paginatedLeads.length,
              itemBuilder: (context, index) {
                final lead = paginatedLeads[index];
                return _buildLeadRow(lead, index);
              },
            ),
          ),

          // Pagination
          _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String title, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF111827),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Future<void> _showLeadDetailsDialog(Lead lead) async {
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          constraints: const BoxConstraints(maxHeight: 700),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.info_outline,
                      color: Color(0xFF7C3AED),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lead Details',
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        Text(
                          'Lead #${lead.id}',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(color: Color(0xFFE5E7EB)),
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
                        const Color(0xFF7C3AED),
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
                        'Status',
                        lead.statusName ?? 'Unknown',
                        Icons.flag_outlined,
                        const Color(0xFFEF4444),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Assigned To',
                        lead.staffName ?? 'Unassigned',
                        Icons.person_outline,
                        const Color(0xFF8B5CF6),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Last Contact',
                        _formatDate(lead.lastcontact ?? lead.dateadded),
                        Icons.calendar_today_outlined,
                        const Color(0xFF6366F1),
                      ),
                      _buildCopyableDetailRow(
                        ctx,
                        'Date Added',
                        _formatDate(lead.dateadded),
                        Icons.event_outlined,
                        const Color(0xFF6B7280),
                      ),
                      if (lead.company != null && lead.company!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Company',
                          lead.company!,
                          Icons.business_outlined,
                          const Color(0xFF059669),
                        ),
                      if (lead.address != null && lead.address!.isNotEmpty)
                        _buildCopyableDetailRow(
                          ctx,
                          'Address',
                          lead.address!,
                          Icons.location_on_outlined,
                          const Color(0xFFDC2626),
                        ),
                      if (lead.leadValue != null)
                        _buildCopyableDetailRow(
                          ctx,
                          'Lead Value',
                          lead.leadValue.toString(),
                          Icons.attach_money_outlined,
                          const Color(0xFF10B981),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(color: Color(0xFFE5E7EB)),
              const SizedBox(height: 16),
              // Copy All Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      final details = StringBuffer();
                      details.writeln('Lead Details');
                      details.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
                      details.writeln('ID: #${lead.id}');
                      details.writeln('Name: ${lead.name ?? 'N/A'}');
                      details.writeln('Email: ${lead.email ?? 'N/A'}');
                      details.writeln('Phone: ${lead.phonenumber ?? 'N/A'}');
                      details.writeln(
                        'Status: ${lead.statusName ?? 'Unknown'}',
                      );
                      details.writeln('Project: ${lead.project ?? 'N/A'}');
                      details.writeln('Typology: ${lead.typology ?? 'N/A'}');
                      details.writeln(
                        'Assigned: ${lead.staffName ?? 'Unassigned'}',
                      );
                      details.writeln(
                        'Last Contact: ${_formatDate(lead.lastcontact ?? lead.dateadded)}',
                      );
                      details.writeln(
                        'Date Added: ${_formatDate(lead.dateadded)}',
                      );
                      if (lead.company != null && lead.company!.isNotEmpty) {
                        details.writeln('Company: ${lead.company}');
                      }
                      if (lead.address != null && lead.address!.isNotEmpty) {
                        details.writeln('Address: ${lead.address}');
                      }
                      if (lead.leadValue != null) {
                        details.writeln('Lead Value: ${lead.leadValue}');
                      }

                      await Clipboard.setData(
                        ClipboardData(text: details.toString()),
                      );
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('✅ All details copied to clipboard!'),
                            backgroundColor: Colors.green,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_all, size: 18),
                    label: Text(
                      'Copy All',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF7C3AED),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      foregroundColor: Colors.white,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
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
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF111827),
                  ),
                ),
              ],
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
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
              ),
              child: const Icon(Icons.copy, size: 16, color: Color(0xFF6B7280)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadRow(Lead lead, int index) {
    final statusColorMap = _getStatusColorMap(lead.statusName ?? '');
    final isNewlyAssigned = lead.isNewlyAssigned;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isNewlyAssigned
            ? const Color(0xFFF0FDF4) // Light green background for new leads
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isNewlyAssigned
            ? Border.all(color: const Color(0xFF10B981), width: 1.5)
            : Border.all(color: const Color(0xFFE5E7EB), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Checkbox
          SizedBox(
            width: 40,
            child: Checkbox(
              value: _selectedLeadIds.contains(lead.id),
              onChanged: (_) => _toggleSelection(lead.id),
              activeColor: const Color(0xFF7C3AED),
            ),
          ),
          // Fixed-width container for Info Button
          SizedBox(
            width: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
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
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Name with Avatar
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
                          statusColorMap['primary']!,
                          statusColorMap['primary']!.withOpacity(0.7),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                lead.name ?? 'Unknown',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF111827),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isNewlyAssigned) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF10B981),
                                      Color(0xFF059669),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withOpacity(0.4),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.new_releases,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'NEW',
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
                            ],
                          ],
                        ),
                        if (lead.email != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            lead.email!,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: const Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Status (Dropdown)
          Expanded(flex: 2, child: _buildStatusDropdown(lead)),
          const SizedBox(width: 12),

          // Contact (Phone & Email) - Editable
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Phone - Editable
                  if (lead.phonenumber != null && lead.phonenumber!.isNotEmpty)
                    _buildEditablePhone(lead)
                  else
                    InkWell(
                      onTap: () => _showEditDialog(context, 'Add Phone', '', (
                        newValue,
                      ) async {
                        try {
                          await LeadsService.updateLeadPhone(lead.id, newValue);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Phone number added successfully',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                            _updateLeadLocally(
                              lead.copyWith(phonenumber: newValue),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error adding phone: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF6EE7B7).withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: Color(0xFF059669),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Add Phone',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: const Color(0xFF059669),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Email - Editable
                  if (lead.email != null && lead.email!.isNotEmpty) ...[
                    if (lead.phonenumber != null &&
                        lead.phonenumber!.isNotEmpty)
                      const SizedBox(height: 6),
                    _buildEditableEmail(lead),
                  ] else ...[
                    if (lead.phonenumber != null &&
                        lead.phonenumber!.isNotEmpty)
                      const SizedBox(height: 6),
                    InkWell(
                      onTap: () => _showEditDialog(context, 'Add Email', '', (
                        newValue,
                      ) async {
                        try {
                          await LeadsService.updateLeadEmail(lead.id, newValue);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Email added successfully'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            _updateLeadLocally(lead.copyWith(email: newValue));
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error adding email: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF93C5FD).withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.email_outlined,
                              size: 14,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Add Email',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: const Color(0xFF2563EB),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  // Show N/A if both are empty
                  if ((lead.phonenumber == null || lead.phonenumber!.isEmpty) &&
                      (lead.email == null || lead.email!.isEmpty))
                    Text(
                      'N/A',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF9CA3AF),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Project (Editable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildEditableProject(lead),
            ),
          ),

          // Typology (Editable)
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildEditableTypology(lead),
            ),
          ),

          // Last Contact Badge (Editable)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildEditableLastContact(lead),
            ),
          ),

          // Assigned (Dropdown)
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _buildAssignedDropdown(lead),
            ),
          ),

          // Notes Icon Button
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => _showNotesDialog(lead),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE8DFFF), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 14,
                      color: Color(0xFF6C63FF),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Notes',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF6C63FF),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Actions (Edit & WhatsApp)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Edit Button
              SizedBox(
                width: 36,
                height: 36,
                child: InkWell(
                  onTap: () async {
                    final result = await showDialog(
                      context: context,
                      builder: (context) =>
                          EditLeadDialog(lead: lead, statuses: statuses),
                    );
                    if (result is Lead) {
                      _updateLeadLocally(result);
                    }
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // WhatsApp Button
              SizedBox(
                width: 36,
                height: 36,
                child: InkWell(
                  onTap: () => _openWhatsApp(lead),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F9EC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Image.asset(
                      'assets/img/whatsapp.png',
                      width: 24,
                      height: 24,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.chat,
                          size: 18,
                          color: Color(0xFF25D366),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Delete Button
              SizedBox(
                width: 36,
                height: 36,
                child: InkWell(
                  onTap: () => _deleteLead(lead),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _performBulkExtract() async {
    try {
      if (_selectedLeadIds.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No leads selected')));
        return;
      }

      setState(() {
        isLoading = true;
      });

      // Get selected leads
      final selectedLeads = leads
          .where((l) => _selectedLeadIds.contains(l.id))
          .toList();

      if (selectedLeads.isEmpty) {
        throw Exception('Selected leads not found in list');
      }

      // Create Excel
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Add Headers
      sheetObject.appendRow([
        TextCellValue('ID'),
        TextCellValue('Name'),
        TextCellValue('Email'),
        TextCellValue('Phone'),
        TextCellValue('Status'),
        TextCellValue('Project'),
        TextCellValue('Typology'),
        TextCellValue('Assigned To'),
        TextCellValue('Date Added'),
        TextCellValue('Last Contact'),
        TextCellValue('Lead Value'),
        TextCellValue('Company'),
        TextCellValue('Address'),
      ]);

      // Add Rows
      for (var lead in selectedLeads) {
        sheetObject.appendRow([
          IntCellValue(lead.id),
          TextCellValue(lead.name ?? ''),
          TextCellValue(lead.email ?? ''),
          TextCellValue(lead.phonenumber ?? ''),
          TextCellValue(lead.statusName ?? ''),
          TextCellValue(lead.project ?? ''),
          TextCellValue(lead.typology ?? ''),
          TextCellValue(lead.staffName ?? 'Unassigned'),
          TextCellValue(lead.dateadded ?? ''),
          TextCellValue(lead.lastcontact ?? ''),
          TextCellValue((lead.leadValue ?? 0).toString()),
          TextCellValue(lead.company ?? ''),
          TextCellValue(lead.address ?? ''),
        ]);
      }

      // Save file
      final fileBytes = excel.save();

      if (fileBytes != null) {
        if (kIsWeb) {
          // Web download (using universal_html logic theoretically, but simple dummy implementation for now as per minimal change)
          // Since I didn't add universal_html import properly with 'as html', I'll rely on a TODO or simple print for web if not requested explicitly,
          // but I added kIsWeb check.
          // Actually, for web, saving files is different. I'll focus on Mobile/Desktop here as 'open_file' is used.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Download not fully supported on Web in this view'),
            ),
          );
        } else {
          // Mobile/Desktop
          final directory = await getApplicationDocumentsDirectory();
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final file = File('${directory.path}/leads_export_$timestamp.xlsx');

          await file.writeAsBytes(fileBytes);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Exported to ${file.path}'),
                action: SnackBarAction(
                  label: 'Open',
                  onPressed: () {
                    OpenFile.open(file.path);
                  },
                ),
              ),
            );
            // Try to open immediately or just let user click
            OpenFile.open(file.path);
          }
        }
      }

      setState(() {
        isLoading = false;
        _selectedLeadIds.clear(); // Optional: clear selection after export
      });
    } catch (e) {
      print('Error exporting to Excel: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error exporting: $e')));
      }
    }
  }

  Future<void> _performBulkAssign() async {
    if (_selectedLeadIds.isEmpty) return;

    final selectedStaffId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign ${_selectedLeadIds.length} Leads'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ...employees.map(
                (e) => ListTile(
                  title: Text(e.fullName),
                  onTap: () => Navigator.pop(ctx, e.staffid.toString()),
                ),
              ),
              ListTile(
                title: const Text('Unassigned'),
                onTap: () => Navigator.pop(ctx, 'Unassigned'),
              ),
            ],
          ),
        ),
      ),
    );

    if (selectedStaffId != null) {
      try {
        final result = await LeadsService.bulkUpdateLeadAssignment(
          _selectedLeadIds.toList(),
          selectedStaffId,
        );

        if (mounted) {
          if (result['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.green,
              ),
            );

            // Update locally
            setState(() {
              for (int i = 0; i < leads.length; i++) {
                if (_selectedLeadIds.contains(leads[i].id)) {
                  if (selectedStaffId != 'Unassigned') {
                    final staff = employees.firstWhere(
                      (e) => e.staffid.toString() == selectedStaffId,
                      orElse: () => Employee(
                        staffid: 0,
                        firstname: '',
                        lastname: '',
                        email: '',
                        phonenumber: '',
                        staffIdentifi: '',
                        password: '',
                        active: 0,
                      ),
                    );
                    if (staff.staffid != 0) {
                      leads[i] = leads[i].copyWith(
                        assigned: selectedStaffId,
                        staffName: staff.fullName,
                        staffEmail: staff.email,
                        staffCode: staff.staffIdentifi,
                      );
                    }
                  } else {
                    leads[i] = leads[i].copyWith(
                      assigned: null, // or empty string depending on backend
                      staffName: null,
                      staffEmail: null,
                      staffCode: null,
                    );
                    // Explicitly set assigned to null in copyWith if needed, or handle empty string
                  }
                }
              }
              _clearSelection();
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _performBulkStatusChange() async {
    if (_selectedLeadIds.isEmpty) return;

    final selectedStatusId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Change Status for ${_selectedLeadIds.length} Leads'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: statuses
                .map(
                  (s) => ListTile(
                    title: Text(s.name ?? 'Unknown'),
                    leading: CircleAvatar(
                      backgroundColor: Color(
                        int.parse(
                          (s.color ?? '#CCCCCC').replaceAll('#', '0xFF'),
                        ),
                      ),
                      radius: 10,
                    ),
                    onTap: () => Navigator.pop(ctx, s.id.toString()),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );

    if (selectedStatusId != null) {
      try {
        final result = await LeadsService.bulkUpdateLeadStatus(
          _selectedLeadIds.toList(),
          selectedStatusId,
        );

        if (mounted) {
          if (result['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.green,
              ),
            );

            // Update locally
            final newStatus = statuses.firstWhere(
              (s) => s.id.toString() == selectedStatusId,
            );
            setState(() {
              for (int i = 0; i < leads.length; i++) {
                if (_selectedLeadIds.contains(leads[i].id)) {
                  leads[i] = leads[i].copyWith(
                    status: selectedStatusId,
                    statusName: newStatus.name,
                    statusColor: newStatus.color,
                  );
                }
              }
              _clearSelection();
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _performBulkDelete() async {
    if (_selectedLeadIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Bulk Delete'),
        content: Text(
          'Are you sure you want to delete ${_selectedLeadIds.length} leads? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final result = await LeadsService.bulkDeleteLeads(
          _selectedLeadIds.toList(),
        );

        if (mounted) {
          if (result['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.green,
              ),
            );

            // Update locally
            setState(() {
              leads.removeWhere((l) => _selectedLeadIds.contains(l.id));
              _clearSelection();
              _filterLeads();
            });
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message']),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _deleteLeadLocally(int leadId) {
    setState(() {
      leads.removeWhere((l) => l.id == leadId);
      _filterLeads();
    });
  }

  Future<void> _deleteLead(Lead lead) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete Lead',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete ${lead.name}? This action cannot be undone.',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: GoogleFonts.inter(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Don't set isLoading = true to avoid full page reload feel
      try {
        final result = await LeadsService.deleteLead(lead.id);
        if (result['success'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Lead deleted successfully'),
                backgroundColor: Colors.green,
              ),
            );
            _deleteLeadLocally(lead.id);
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(result['message'] ?? 'Failed to delete lead'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting lead: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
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

  Widget _buildStatusDropdown(Lead lead) {
    final currentStatus = lead.status ?? '';
    final currentStatusName = lead.statusName ?? 'Unknown';
    final statusColor = _getStatusColor(currentStatusName);
    final statusBgColor = _getStatusBgColor(currentStatusName);

    // Validate that the current status exists in the statuses list
    final statusItems = statuses.map((status) => status.id.toString()).toList();
    final validValue =
        currentStatus.isNotEmpty && statusItems.contains(currentStatus)
        ? currentStatus
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: statusBgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: validValue,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 16),
          hint: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  currentStatusName,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: statusColor,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          items: statuses.map((status) {
            return DropdownMenuItem<String>(
              value: status.id.toString(),
              child: Text(
                status.name ?? 'Unknown',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
          onChanged: (String? newStatusId) async {
            if (newStatusId != null && newStatusId != currentStatus) {
              try {
                await LeadsService.updateLeadStatus(lead.id, newStatusId);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Status updated successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  // Update locally instead of reloading
                  final newStatus = statuses.firstWhere(
                    (s) => s.id.toString() == newStatusId,
                  );
                  final updatedLead = lead.copyWith(
                    status: newStatusId,
                    statusName: newStatus.name,
                    statusColor: newStatus.color,
                  );
                  _updateLeadLocally(updatedLead);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating status: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            }
          },
        ),
      ),
    );
  }

  Color _getStatusBgColor(String status) {
    final statusLower = status.toLowerCase();

    // Success/Positive statuses - Green
    if (statusLower.contains('customer') ||
        statusLower.contains('booked') ||
        statusLower.contains('won') ||
        statusLower.contains('eoi done')) {
      return const Color(0xFFD1FAE5); // Light green
    }

    // Negative/Lost - Red (check before "bad timing" variations)
    if (statusLower.contains('lost')) {
      return const Color(0xFFFEE2E2); // Light red
    }

    // Bad timing variations - Red
    if (statusLower.contains('bad timing') ||
        statusLower.contains('bas timing')) {
      return const Color(0xFFFEE2E2); // Light red
    }

    // In Progress/Active - Indigo (check before generic follow-up)
    if (statusLower.contains('in follow-up') ||
        statusLower.contains('svp') ||
        statusLower.contains('rvp')) {
      return const Color(0xFFE0E7FF); // Light indigo
    }

    // Long time follow-up - Gray (check before generic follow-up)
    if (statusLower.contains('long time')) {
      return const Color(0xFFF3F4F6); // Light gray
    }

    // Pending/Action needed - Orange/Yellow
    if (statusLower.contains('callback') ||
        statusLower.contains('follow-up') ||
        statusLower.contains('follow up')) {
      return const Color(0xFFFFF4E6); // Light orange/yellow
    }

    // Completed actions - Gray
    if (statusLower.contains('visit done')) {
      return const Color(0xFFF3F4F6); // Light gray
    }

    // New/Fresh - Cyan/Blue
    if (statusLower.contains('new')) {
      return const Color(0xFFDBEAFE); // Light blue
    }

    // Default
    return const Color(0xFFF3F4F6);
  }

  Color _getStatusColor(String status) {
    final statusLower = status.toLowerCase();

    // Success/Positive statuses - Green
    if (statusLower.contains('customer') ||
        statusLower.contains('booked') ||
        statusLower.contains('won') ||
        statusLower.contains('eoi done')) {
      return const Color(0xFF059669); // Green
    }

    // Negative/Lost - Red (check before "bad timing" variations)
    if (statusLower.contains('lost')) {
      return const Color(0xFFDC2626); // Red
    }

    // Bad timing variations - Red
    if (statusLower.contains('bad timing') ||
        statusLower.contains('bas timing')) {
      return const Color(0xFFDC2626); // Red
    }

    // In Progress/Active - Indigo (check before generic follow-up)
    if (statusLower.contains('in follow-up') ||
        statusLower.contains('svp') ||
        statusLower.contains('rvp')) {
      return const Color(0xFF6366F1); // Indigo
    }

    // Long time follow-up - Gray (check before generic follow-up)
    if (statusLower.contains('long time')) {
      return const Color(0xFF6B7280); // Gray
    }

    // Pending/Action needed - Orange
    if (statusLower.contains('callback') ||
        statusLower.contains('follow-up') ||
        statusLower.contains('follow up')) {
      return const Color(0xFFF97316); // Orange
    }

    // Completed actions - Gray
    if (statusLower.contains('visit done')) {
      return const Color(0xFF6B7280); // Gray
    }

    // New/Fresh - Cyan/Blue
    if (statusLower.contains('new')) {
      return const Color(0xFF0284C7); // Cyan blue
    }

    // Default
    return const Color(0xFF6B7280);
  }

  Widget _buildAssignedDropdown(Lead lead) {
    final currentAssigned = lead.assigned ?? '';

    // Validate that the current assigned value exists in the employees list
    final employeeIds = employees.map((e) => e.staffid.toString()).toList();
    final validValue = currentAssigned.isEmpty
        ? 'Unassigned'
        : (currentAssigned == 'Unassigned' ||
              employeeIds.contains(currentAssigned))
        ? currentAssigned
        : 'Unassigned';

    return InkWell(
      onTap: () async {
        final result = await showDialog<String>(
          context: context,
          builder: (context) => SearchableSelectionDialog(
            items: employees,
            initialValue: validValue == 'Unassigned' ? null : validValue,
            title: 'Assign Lead',
          ),
        );

        if (result != null && result != currentAssigned) {
          try {
            await LeadsService.updateLeadAssignment(
              lead.id,
              result == 'Unassigned' ? 'Unassigned' : result,
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Assignment updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(
                lead.copyWith(assigned: result == 'Unassigned' ? null : result),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating assignment: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0FE),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD3E3FD), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_outline,
              size: 14,
              color: Color(0xFF1A73E8),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                lead.staffName ?? 'Unassigned',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF1A73E8),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: Color(0xFF1A73E8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditableTypology(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(
        context,
        'Edit Typology',
        lead.typology ?? '',
        (newValue) async {
          try {
            await LeadsService.updateLeadTypology(lead.id, newValue);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Typology updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(lead.copyWith(typology: newValue));
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating typology: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6E5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          lead.typology ?? '-',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: const Color(0xFFF9A825),
            fontWeight: FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildEditableProject(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(
        context,
        'Edit Project',
        lead.project ?? '',
        (newValue) async {
          try {
            await LeadsService.updateLeadProject(lead.id, newValue);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Project updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(lead.copyWith(project: newValue));
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating project: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FE),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF7C3AED), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.business_center_outlined,
              size: 12,
              color: Color(0xFF7C3AED),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                lead.project ?? 'No project',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF7C3AED),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditableLastContact(Lead lead) {
    return InkWell(
      onTap: () => _showDatePickerDialog(lead),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF0FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD3E3FD), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: Color(0xFF3367D6),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _formatDate(lead.lastcontact ?? lead.dateadded),
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF3367D6),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDatePickerDialog(Lead lead) async {
    // Parse current date or use today
    DateTime? initialDate;
    try {
      final dateString = lead.lastcontact ?? lead.dateadded;
      if (dateString != null && dateString.isNotEmpty) {
        initialDate = DateTime.parse(dateString);
      }
    } catch (e) {
      print('Error parsing date: $e');
    }
    initialDate ??= DateTime.now();

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF3367D6),
              onPrimary: Colors.white,
              onSurface: Color(0xFF111827),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != initialDate) {
      try {
        await LeadsService.updateLeadLastContact(lead.id, picked);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Last contact date updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _updateLeadLocally(lead.copyWith(lastcontact: picked.toString()));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating date: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildEditableEmail(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(context, 'Edit Email', lead.email ?? '', (
        newValue,
      ) async {
        try {
          await LeadsService.updateLeadEmail(lead.id, newValue);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Email updated successfully'),
                backgroundColor: Colors.green,
              ),
            );
            _updateLeadLocally(lead.copyWith(email: newValue));
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error updating email: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFDBEAFE),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF93C5FD), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.email_outlined,
              size: 14,
              color: Color(0xFF2563EB),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                lead.email ?? 'No email',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF2563EB),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditablePhone(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(
        context,
        'Edit Phone',
        lead.phonenumber ?? '',
        (newValue) async {
          try {
            await LeadsService.updateLeadPhone(lead.id, newValue);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Phone number updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(lead.copyWith(phonenumber: newValue));
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating phone: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6EE7B7), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.phone_outlined,
              size: 14,
              color: Color(0xFF059669),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                lead.phonenumber ?? 'No phone',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: const Color(0xFF059669),
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    String title,
    String currentValue,
    Future<void> Function(String) onSave,
  ) async {
    final controller = TextEditingController(text: currentValue);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter $title',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await onSave(controller.text);
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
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
    List<Map<String, dynamic>> initialNotes = await LeadsService.getLeadNotes(
      lead.id,
    );

    if (!mounted) return;

    final noteController = TextEditingController();

    // Use a ValueNotifier to persist notes across rebuilds on web
    final notesNotifier = ValueNotifier<List<Map<String, dynamic>>>(
      List<Map<String, dynamic>>.from(initialNotes),
    );

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Use ValueListenableBuilder to ensure notes are always displayed
            // This is critical for web where rebuilds can lose state
            return ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: notesNotifier,
              builder: (context, notes, _) {
                // Safety check: ensure notes list is never null or empty when initialNotes has data
                final displayNotes = notes.isEmpty && initialNotes.isNotEmpty
                    ? List<Map<String, dynamic>>.from(initialNotes)
                    : notes;

                return Dialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  backgroundColor: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(context).size.width > 600
                        ? 550
                        : MediaQuery.of(context).size.width * 0.95,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.85,
                      maxWidth: MediaQuery.of(context).size.width > 600
                          ? 550
                          : MediaQuery.of(context).size.width * 0.95,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1F2937), Color(0xFF111827)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Header
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.white.withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF6366F1),
                                      Color(0xFF8B5CF6),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.note_alt_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Notes',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white.withOpacity(0.7),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      lead.name ?? 'Unknown',
                                      style: GoogleFonts.inter(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.pop(ctx),
                                icon: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Content
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                // Add Note Section
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF6366F1,
                                      ).withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.add_circle_outline,
                                            color: Color(0xFF6366F1),
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Add New Note',
                                            style: GoogleFonts.inter(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: noteController,
                                        maxLines: 3,
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 14,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Type your note here...',
                                          hintStyle: GoogleFonts.inter(
                                            color: Colors.white.withOpacity(
                                              0.4,
                                            ),
                                            fontSize: 14,
                                          ),
                                          filled: true,
                                          fillColor: Colors.white.withOpacity(
                                            0.05,
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide(
                                              color: Colors.white.withOpacity(
                                                0.1,
                                              ),
                                              width: 1,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF6366F1),
                                              width: 2,
                                            ),
                                          ),
                                          contentPadding: const EdgeInsets.all(
                                            14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: () async {
                                            if (noteController.text
                                                .trim()
                                                .isNotEmpty) {
                                              try {
                                                await LeadsService.addLeadNote(
                                                  lead.id,
                                                  noteController.text.trim(),
                                                );
                                                noteController.clear();
                                                final updatedNotes =
                                                    await LeadsService.getLeadNotes(
                                                      lead.id,
                                                    );
                                                // Update the ValueNotifier - this will trigger ValueListenableBuilder rebuild
                                                notesNotifier.value =
                                                    List<
                                                      Map<String, dynamic>
                                                    >.from(updatedNotes);

                                                if (ctx.mounted) {
                                                  ScaffoldMessenger.of(
                                                    ctx,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: const Row(
                                                        children: [
                                                          Icon(
                                                            Icons.check_circle,
                                                            color: Colors.white,
                                                          ),
                                                          SizedBox(width: 8),
                                                          Text(
                                                            'Note added successfully',
                                                          ),
                                                        ],
                                                      ),
                                                      backgroundColor:
                                                          Colors.green,
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                    ),
                                                  );
                                                }
                                              } catch (e) {
                                                if (ctx.mounted) {
                                                  ScaffoldMessenger.of(
                                                    ctx,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Error: $e',
                                                      ),
                                                      backgroundColor:
                                                          Colors.red,
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                                }
                                              }
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                          ),
                                          label: Text(
                                            'Add Note',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xFF6366F1,
                                            ),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 14,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            elevation: 0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Notes List Header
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
                                        color: const Color(
                                          0xFF6366F1,
                                        ).withOpacity(0.2),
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
                                // Notes List
                                Expanded(
                                  child: displayNotes.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.note_outlined,
                                                size: 72,
                                                color: Colors.white.withOpacity(
                                                  0.2,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'No notes yet',
                                                style: GoogleFonts.inter(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white
                                                      .withOpacity(0.5),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Add your first note above',
                                                style: GoogleFonts.inter(
                                                  fontSize: 13,
                                                  color: Colors.white
                                                      .withOpacity(0.4),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.separated(
                                          key: ValueKey(
                                            'notes_list_${displayNotes.length}',
                                          ),
                                          itemCount: displayNotes.length,
                                          padding: EdgeInsets.zero,
                                          itemBuilder: (context, index) {
                                            if (index >= displayNotes.length) {
                                              return const SizedBox.shrink();
                                            }
                                            final note = displayNotes[index];
                                            return _buildNoteItem(note, ctx);
                                          },
                                          separatorBuilder: (context, index) =>
                                              const SizedBox(height: 10),
                                        ),
                                ),
                              ],
                            ),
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
    });
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return 'N/A';

    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildPagination() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Items per page
          Row(
            children: [
              Text(
                'Show:',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: itemsPerPage,
                    icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                    items: [10, 20, 50, 100].map((int value) {
                      return DropdownMenuItem<int>(
                        value: value,
                        child: Text(
                          '$value',
                          style: GoogleFonts.inter(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (int? newValue) {
                      if (newValue != null) {
                        setState(() {
                          itemsPerPage = newValue;
                          currentPage = 1;
                          _updatePagination();
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),

          // Page info
          Column(
            children: [
              Text(
                'Showing ${((currentPage - 1) * itemsPerPage) + 1}-${((currentPage - 1) * itemsPerPage + paginatedLeads.length)} of ${filteredLeads.length}',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Total Leads: ${leads.length}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),

          // Page navigation
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: currentPage > 1 ? () => _goToPage(1) : null,
                  icon: const Icon(
                    Icons.first_page,
                    size: 20,
                    color: Colors.white,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: currentPage > 1
                      ? () => _goToPage(currentPage - 1)
                      : null,
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: Colors.white,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 12),
                Text(
                  'Page $currentPage of $totalPages',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: currentPage < totalPages
                      ? () => _goToPage(currentPage + 1)
                      : null,
                  icon: const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Colors.white,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: currentPage < totalPages
                      ? () => _goToPage(totalPages)
                      : null,
                  icon: const Icon(
                    Icons.last_page,
                    size: 20,
                    color: Colors.white,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== MOBILE LAYOUT ====================

  Widget _buildMobileLayout() {
    return RefreshIndicator(
      onRefresh: () async {
        await _loadData();
      },
      child: CustomScrollView(
        slivers: [
          // Mobile Header
          SliverToBoxAdapter(child: _buildMobileHeader()),

          // Search and Filter Bar
          SliverToBoxAdapter(child: _buildMobileSearchAndFilters()),

          // Leads List
          isLoading
              ? const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              : paginatedLeads.isEmpty
              ? SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No leads found',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final lead = paginatedLeads[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildMobileLeadCard(lead),
                      );
                    }, childCount: paginatedLeads.length),
                  ),
                ),

          // Pagination
          SliverToBoxAdapter(child: _buildMobilePagination()),

          // Bottom spacing
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Menu Button
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white, size: 24),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
              ),
              const Spacer(),

              // Notification Bell
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () {
                        if (sentBackLeadsCount > 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '$sentBackLeadsCount sent back leads',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  if (sentBackLeadsCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Text(
                          sentBackLeadsCount > 99
                              ? '99+'
                              : sentBackLeadsCount.toString(),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),

              // Add Lead Button
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, color: Colors.white, size: 24),
                  onPressed: () async {
                    final result = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AddLeadDialog(
                        employees: employees,
                        statuses: statuses,
                      ),
                    );
                    if (result == true && mounted) {
                      _loadData();
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // User Info
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userEmail,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildMobileStatBadge('${leads.length} Leads'),
                        const SizedBox(width: 8),
                        _buildMobileStatBadge(
                          '${filteredLeads.length} Filtered',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStatBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildMobileSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        children: [
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: TextField(
              onChanged: (value) {
                searchQuery = value;
                _filterLeads();
              },
              decoration: InputDecoration(
                hintText: 'Search leads...',
                hintStyle: GoogleFonts.inter(
                  color: const Color(0xFF9CA3AF),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF9CA3AF),
                  size: 20,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildMobileFilterChip(
                  'Status',
                  selectedStatus == 'All'
                      ? 'All'
                      : statuses
                                .firstWhere(
                                  (s) => s.id.toString() == selectedStatus,
                                  orElse: () => statuses.first,
                                )
                                .name ??
                            'All',
                  () => _showMobileFiltersBottomSheet(),
                ),
                const SizedBox(width: 8),
                _buildMobileFilterChip(
                  'Assigned',
                  selectedAssigned == 'All'
                      ? 'All'
                      : selectedAssigned == 'Unassigned'
                      ? 'Unassigned'
                      : employees
                            .firstWhere(
                              (e) => e.staffid.toString() == selectedAssigned,
                              orElse: () => employees.first,
                            )
                            .fullName,
                  () => _showMobileFiltersBottomSheet(),
                ),
                const SizedBox(width: 8),
                _buildMobileFilterChip(
                  'Time',
                  selectedDateRange,
                  () => _showMobileFiltersBottomSheet(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileFilterChip(
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$label: ',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: Color(0xFF6B7280),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLeadCard(Lead lead) {
    final statusColor = _getStatusColor(lead.statusName ?? '');
    final statusBgColor = _getStatusBgColor(lead.statusName ?? '');
    final statusColorMap = _getStatusColorMap(lead.statusName ?? '');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Avatar, Name/Email, Info Icon
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar with first letter
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        statusColorMap['primary'] ?? const Color(0xFF6366F1),
                        (statusColorMap['primary'] ?? const Color(0xFF6366F1))
                            .withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      (lead.name?.isNotEmpty ?? false)
                          ? lead.name!.substring(0, 1).toUpperCase()
                          : 'U',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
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
                      Text(
                        lead.name ?? 'Unknown',
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (lead.email != null && lead.email!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          lead.email!,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF6B7280),
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),

                // Info Icon
                InkWell(
                  onTap: () => _showLeadDetailsDialog(lead),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Color(0xFF7C3AED),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Edit Icon
                InkWell(
                  onTap: () async {
                    final result = await showDialog(
                      context: context,
                      builder: (context) =>
                          EditLeadDialog(lead: lead, statuses: statuses),
                    );
                    if (result is Lead) {
                      _updateLeadLocally(result);
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Delete Icon
                InkWell(
                  onTap: () => _deleteLead(lead),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Status Badge - Tappable to change status
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  print('Status badge tapped for lead: ${lead.name}');
                  _showMobileStatusSelector(lead);
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withOpacity(0.4),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          lead.statusName ?? 'Unknown',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 20,
                        color: statusColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Phone Number
            if (lead.phonenumber != null && lead.phonenumber!.isNotEmpty)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.phone,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => _showEditDialog(
                        context,
                        'Edit Phone',
                        lead.phonenumber ?? '',
                        (newValue) async {
                          try {
                            await LeadsService.updateLeadPhone(
                              lead.id,
                              newValue,
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Phone number updated successfully',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              _updateLeadLocally(
                                lead.copyWith(phonenumber: newValue),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error updating phone: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                      child: Text(
                        lead.phonenumber!,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: const Color(0xFF111827),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 12),

            // Project and Typology Row
            Row(
              children: [
                // Project Tag
                if (lead.project != null && lead.project!.isNotEmpty)
                  Expanded(child: _buildMobileProjectTag(lead)),
                if (lead.project != null &&
                    lead.project!.isNotEmpty &&
                    lead.typology != null &&
                    lead.typology!.isNotEmpty)
                  const SizedBox(width: 8),
                // Typology Tag
                if (lead.typology != null && lead.typology!.isNotEmpty)
                  Expanded(child: _buildMobileTypologyTag(lead)),
              ],
            ),

            const SizedBox(height: 12),

            // Last Contact
            if (lead.lastcontact != null && lead.lastcontact!.isNotEmpty)
              _buildMobileCalendarTag(lead),

            const SizedBox(height: 12),

            // Assigned To (if available)
            if (lead.staffName != null && lead.staffName!.isNotEmpty)
              _buildMobileAssignedTag(lead),

            const SizedBox(height: 12),

            // Actions Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Notes Button
                Expanded(
                  child: InkWell(
                    onTap: () => _showNotesDialog(lead),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFE8DFFF),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            size: 16,
                            color: Color(0xFF6C63FF),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Notes',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: const Color(0xFF6C63FF),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // WhatsApp Button
                Expanded(
                  child: InkWell(
                    onTap: () => _openWhatsApp(lead),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F9EC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFD8F6E0),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.chat,
                            size: 16,
                            color: Color(0xFF25D366),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'WhatsApp',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: const Color(0xFF25D366),
                              fontWeight: FontWeight.w600,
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
                        color: _getStatusBgColor(currentStatusName),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getStatusColor(
                            currentStatusName,
                          ).withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _getStatusColor(currentStatusName),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            currentStatusName,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _getStatusColor(currentStatusName),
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
                    final statusColor = _getStatusColor(status.name ?? '');
                    final statusBgColor = _getStatusBgColor(status.name ?? '');

                    return InkWell(
                      onTap: () async {
                        if (statusId != currentStatusId) {
                          Navigator.pop(context);
                          try {
                            await LeadsService.updateLeadStatus(
                              lead.id,
                              statusId,
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 8),
                                      Text('Status changed to ${status.name}'),
                                    ],
                                  ),
                                  backgroundColor: Colors.green,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              );

                              // Update locally
                              final updatedLead = lead.copyWith(
                                status: statusId,
                                statusName: status.name,
                                statusColor: status.color,
                              );
                              _updateLeadLocally(updatedLead);
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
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

  Widget _buildStatusPill(
    String statusName,
    Color statusColor,
    Color statusBgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: statusBgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              statusName,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobilePagination() {
    if (totalPages <= 1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: currentPage > 1
                ? () => _goToPage(currentPage - 1)
                : null,
            icon: const Icon(Icons.chevron_left),
            color: currentPage > 1 ? const Color(0xFF6366F1) : Colors.grey[300],
          ),
          const SizedBox(width: 16),
          Text(
            'Page $currentPage of $totalPages',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(width: 16),
          IconButton(
            onPressed: currentPage < totalPages
                ? () => _goToPage(currentPage + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
            color: currentPage < totalPages
                ? const Color(0xFF6366F1)
                : Colors.grey[300],
          ),
        ],
      ),
    );
  }

  void _showMobileFiltersBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Handle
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
                      Text(
                        'Filters',
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            selectedStatus = 'All';
                            selectedAssigned = 'All';
                            selectedDateRange = 'All Time';
                          });
                          _filterLeads();
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Reset',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF6366F1),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(),

                // Filter Options
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Status Filter
                      Text(
                        'Status',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMobileFilterOption(
                            'All',
                            selectedStatus == 'All',
                            () {
                              setModalState(() => selectedStatus = 'All');
                              _filterLeads();
                            },
                          ),
                          ...statuses
                              .map(
                                (status) => _buildMobileFilterOption(
                                  status.name ?? 'Unknown',
                                  selectedStatus == status.id.toString(),
                                  () {
                                    setModalState(
                                      () =>
                                          selectedStatus = status.id.toString(),
                                    );
                                    _filterLeads();
                                  },
                                ),
                              )
                              .toList(),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Assigned Filter
                      Text(
                        'Assigned',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMobileFilterOption(
                            'All',
                            selectedAssigned == 'All',
                            () {
                              setModalState(() => selectedAssigned = 'All');
                              _filterLeads();
                            },
                          ),
                          _buildMobileFilterOption(
                            'Unassigned',
                            selectedAssigned == 'Unassigned',
                            () {
                              setModalState(
                                () => selectedAssigned = 'Unassigned',
                              );
                              _filterLeads();
                            },
                          ),
                          ...employees
                              .map(
                                (employee) => _buildMobileFilterOption(
                                  employee.fullName,
                                  selectedAssigned ==
                                      employee.staffid.toString(),
                                  () {
                                    setModalState(
                                      () => selectedAssigned = employee.staffid
                                          .toString(),
                                    );
                                    _filterLeads();
                                  },
                                ),
                              )
                              .toList(),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Date Range Filter
                      Text(
                        'Time Range',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            ['All Time', 'Today', 'This Week', 'This Month']
                                .map(
                                  (range) => _buildMobileFilterOption(
                                    range,
                                    selectedDateRange == range,
                                    () {
                                      setModalState(
                                        () => selectedDateRange = range,
                                      );
                                      _filterLeads();
                                    },
                                  ),
                                )
                                .toList(),
                      ),
                    ],
                  ),
                ),

                // Apply Button
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Apply Filters',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileFilterOption(
    String label,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6366F1)
                : const Color(0xFFE5E7EB),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF111827),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileProjectTag(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(
        context,
        'Edit Project',
        lead.project ?? '',
        (newValue) async {
          try {
            await LeadsService.updateLeadProject(lead.id, newValue);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Project updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(lead.copyWith(project: newValue));
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating project: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FE),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD8D1FF), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.business_center_outlined,
                  size: 14,
                  color: Color(0xFF7C3AED),
                ),
                const SizedBox(width: 4),
                Text(
                  'Project',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF7C3AED),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              lead.project ?? 'No project',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileTypologyTag(Lead lead) {
    return InkWell(
      onTap: () => _showEditDialog(
        context,
        'Edit Typology',
        lead.typology ?? '',
        (newValue) async {
          try {
            await LeadsService.updateLeadTypology(lead.id, newValue);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Typology updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              _updateLeadLocally(lead.copyWith(typology: newValue));
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating typology: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6E5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFE8B3), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.home_outlined,
                  size: 14,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 4),
                Text(
                  'Type',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFFF59E0B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              lead.typology ?? 'No type',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCalendarTag(Lead lead) {
    return InkWell(
      onTap: () => _showDatePickerDialog(lead),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF0FF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD3E3FD), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: Color(0xFF3367D6),
                ),
                const SizedBox(width: 4),
                Text(
                  'Last Contact',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF3367D6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _formatDate(lead.lastcontact ?? lead.dateadded),
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF111827),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileAssignedTag(Lead lead) {
    return InkWell(
      onTap: () => _showMobileAssignmentDialog(lead),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0FE),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD3E3FD), width: 1),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.person_outline,
              size: 14,
              color: Color(0xFF1A73E8),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Assigned',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: const Color(0xFF1A73E8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lead.staffName ?? 'Unassigned',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: const Color(0xFF111827),
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: Color(0xFF1A73E8),
            ),
          ],
        ),
      ),
    );
  }

  void _showMobileAssignmentDialog(Lead lead) async {
    final currentAssigned = lead.assigned ?? '';
    // Validate that the current assigned exists in the employees list
    final employeeIds = employees.map((e) => e.staffid.toString()).toList();
    final validValue =
        currentAssigned.isNotEmpty && employeeIds.contains(currentAssigned)
        ? currentAssigned
        : null;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => SearchableSelectionDialog(
        items: employees,
        initialValue: validValue,
        title: 'Assign Lead',
      ),
    );

    if (result != null && result != currentAssigned) {
      // If result is 'Unassigned', we pass 'Unassigned' to update method
      // If it's a staff ID, we pass that.
      await _updateMobileAssignment(
        lead,
        result == 'Unassigned' ? 'Unassigned' : result,
      );
    }
  }

  Future<void> _updateMobileAssignment(Lead lead, String staffId) async {
    try {
      await LeadsService.updateLeadAssignment(
        lead.id,
        staffId == 'Unassigned' ? 'Unassigned' : staffId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Assignment updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _updateLeadLocally(
          lead.copyWith(assigned: staffId == 'Unassigned' ? null : staffId),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating assignment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A2E), // Dark purple/blue background
        ),
        child: Column(
          children: [
            // Top Section
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
              child: Column(
                children: [
                  // Main Icon
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFF2D2D44,
                      ), // Dark purple circular background
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.business_center,
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Dashboard Title
                  Text(
                    'CRM Dashboard',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // User Identifier
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFF33334D,
                      ), // Dark gray pill background
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      userEmail,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildDrawerMenuItem(
                    icon: Icons.dashboard,
                    title: 'Dashboard',
                    subtitle: '${leads.length} total leads',
                    isActive: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 8),
                  _buildDrawerMenuItem(
                    icon: Icons.analytics,
                    title: 'Performance Analytics',
                    subtitle: 'Employee performance',
                    isActive: false,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PerformanceAnalyticsPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildDrawerMenuItem(
                    icon: Icons.people,
                    title: 'Staff Management',
                    subtitle: '${employees.length} members',
                    isActive: false,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const StaffManagementPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildDrawerMenuItem(
                    icon: Icons.arrow_back,
                    title: 'Sent Back Leads',
                    subtitle: '${sentBackLeadsCount} waiting',
                    isActive: false,
                    badge: sentBackLeadsCount > 0 ? sentBackLeadsCount : null,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SentBackLeadsPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildDrawerMenuItem(
                    icon: Icons.calendar_today,
                    title: 'All Site Visits',
                    subtitle: 'View all employee visits',
                    isActive: false,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AllSiteVisitsPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _buildDrawerMenuItem(
                    icon: Icons.cloud_upload,
                    title: 'Data Backup & Export',
                    subtitle: 'Backup to Supabase Storage',
                    isActive: false,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DataBackupPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Bottom Section
            Column(
              children: [
                // Separator
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  color: Colors.white.withOpacity(0.1),
                ),
                const SizedBox(height: 16),

                // Logout
                _buildDrawerMenuItem(
                  icon: Icons.logout,
                  title: 'Logout',
                  subtitle: '',
                  isActive: false,
                  onTap: () async {
                    Navigator.pop(context);
                    final authProvider = Provider.of<AuthProvider>(
                      context,
                      listen: false,
                    );
                    await authProvider.signOut();
                    // Navigation will be handled by AuthWrapper
                  },
                ),
                const SizedBox(height: 16),

                // Version Number
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Version 1.0.0',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required VoidCallback onTap,
    int? badge,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF33334D) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Icon Container
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44), // Light gray square background
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 12),

            // Title and Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Badge (for Sent Back Leads)
            if (badge != null && badge > 0) ...[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    badge > 99 ? '99+' : badge.toString(),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],

            // Arrow Indicator
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Colors.white.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}
