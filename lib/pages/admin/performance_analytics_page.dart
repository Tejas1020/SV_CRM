import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;
import '../../models/lead.dart';
import '../../services/leads_service.dart';
import '../../utils/responsive_helper.dart';

class PerformanceAnalyticsPage extends StatefulWidget {
  const PerformanceAnalyticsPage({super.key});

  @override
  State<PerformanceAnalyticsPage> createState() =>
      _PerformanceAnalyticsPageState();
}

class _PerformanceAnalyticsPageState extends State<PerformanceAnalyticsPage> {
  List<Employee> employees = [];
  List<Lead> leads = [];
  List<LeadStatus> statuses = [];
  bool isLoading = true;
  Map<String, Map<String, dynamic>> employeeStats = {};
  String selectedEmployeeId = 'All';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final loadedEmployees = await LeadsService.getEmployees();
      final loadedLeads = await LeadsService.getLeads();
      final loadedStatuses = await LeadsService.getStatuses();

      setState(() {
        employees = loadedEmployees;
        leads = loadedLeads;
        statuses = loadedStatuses;
        isLoading = false;
      });

      _calculateStats();
    } catch (e) {
      print('Error loading data: $e');
      setState(() => isLoading = false);
    }
  }

  void _calculateStats() {
    employeeStats.clear();

    for (var employee in employees) {
      final employeeLeads = leads
          .where((lead) => lead.assigned == employee.staffid.toString())
          .toList();

      final totalLeads = employeeLeads.length;
      final statusBreakdown = <String, int>{};

      for (var status in statuses) {
        final count = employeeLeads
            .where((lead) => lead.status == status.id.toString())
            .length;
        statusBreakdown[status.name ?? 'Unknown'] = count;
      }

      employeeStats[employee.staffid.toString()] = {
        'employee': employee,
        'totalLeads': totalLeads,
        'statusBreakdown': statusBreakdown,
      };
    }

    setState(() {});
  }

  List<MapEntry<String, Map<String, dynamic>>> get filteredStats {
    if (selectedEmployeeId == 'All') {
      return employeeStats.entries.toList();
    }
    return employeeStats.entries
        .where((entry) => entry.key == selectedEmployeeId)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveHelper.isMobile(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          'Performance Analytics',
          style: GoogleFonts.inter(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
            ),
          ),
        ),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter Section
                Container(
                  padding: EdgeInsets.all(isMobile ? 12 : 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Employee:',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white,
                                    const Color(0xFF6366F1).withOpacity(0.05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(
                                    0xFF6366F1,
                                  ).withOpacity(0.3),
                                ),
                              ),
                              child: DropdownButton<String>(
                                value: selectedEmployeeId,
                                isExpanded: true,
                                underline: const SizedBox(),
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF6366F1),
                                ),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: const Color(0xFF111827),
                                  fontWeight: FontWeight.w500,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'All',
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF6366F1),
                                                Color(0xFF8B5CF6),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.people,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'All Employees Overview',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...employees.map((employee) {
                                    return DropdownMenuItem(
                                      value: employee.staffid.toString(),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF6366F1,
                                              ).withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.person,
                                              size: 14,
                                              color: Color(0xFF6366F1),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              employee.fullName,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    selectedEmployeeId = value!;
                                  });
                                },
                                selectedItemBuilder: (context) {
                                  return [
                                    // 'All' item builder
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF6366F1),
                                                Color(0xFF8B5CF6),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.people,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            'All Employees Overview',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    // Employee items builder
                                    ...employees.map((employee) {
                                      return Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF6366F1,
                                              ).withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.person,
                                              size: 14,
                                              color: Color(0xFF6366F1),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              employee.fullName,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }),
                                  ];
                                },
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Text(
                              'Select Employee:',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white,
                                      const Color(0xFF6366F1).withOpacity(0.05),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF6366F1,
                                    ).withOpacity(0.3),
                                  ),
                                ),
                                child: DropdownButton<String>(
                                  value: selectedEmployeeId,
                                  isExpanded: true,
                                  underline: const SizedBox(),
                                  icon: const Icon(
                                    Icons.arrow_drop_down,
                                    color: Color(0xFF6366F1),
                                  ),
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: const Color(0xFF111827),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  items: [
                                    DropdownMenuItem(
                                      value: 'All',
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFF6366F1),
                                                  Color(0xFF8B5CF6),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.people,
                                              size: 16,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'All Employees Overview',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...employees.map((employee) {
                                      return DropdownMenuItem(
                                        value: employee.staffid.toString(),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF6366F1,
                                                ).withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Icon(
                                                Icons.person,
                                                size: 16,
                                                color: Color(0xFF6366F1),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                employee.fullName,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      selectedEmployeeId = value!;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                ),

                // Dashboard Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isMobile ? 12 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Summary Cards
                        isMobile
                            ? Column(
                                children: [
                                  _buildSummaryCard(
                                    selectedEmployeeId == 'All'
                                        ? 'Total Employees'
                                        : 'Employee',
                                    selectedEmployeeId == 'All'
                                        ? employees.length.toString()
                                        : employees
                                              .firstWhere(
                                                (e) =>
                                                    e.staffid.toString() ==
                                                    selectedEmployeeId,
                                                orElse: () => employees.first,
                                              )
                                              .fullName,
                                    Icons.people,
                                    const Color(0xFF6366F1),
                                    isMobile: isMobile,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildSummaryCard(
                                    'Total Leads',
                                    _getFilteredLeadsCount().toString(),
                                    Icons.assignment,
                                    const Color(0xFF10B981),
                                    isMobile: isMobile,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildSummaryCard(
                                    selectedEmployeeId == 'All'
                                        ? 'Avg Leads/Employee'
                                        : 'Lead Conversion',
                                    selectedEmployeeId == 'All'
                                        ? (employees.isEmpty
                                              ? '0'
                                              : (leads.length /
                                                        employees.length)
                                                    .toStringAsFixed(1))
                                        : _getConversionRate(),
                                    Icons.trending_up,
                                    const Color(0xFFF59E0B),
                                    isMobile: isMobile,
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(
                                    child: _buildSummaryCard(
                                      selectedEmployeeId == 'All'
                                          ? 'Total Employees'
                                          : 'Employee',
                                      selectedEmployeeId == 'All'
                                          ? employees.length.toString()
                                          : employees
                                                .firstWhere(
                                                  (e) =>
                                                      e.staffid.toString() ==
                                                      selectedEmployeeId,
                                                  orElse: () => employees.first,
                                                )
                                                .fullName,
                                      Icons.people,
                                      const Color(0xFF6366F1),
                                      isMobile: isMobile,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildSummaryCard(
                                      'Total Leads',
                                      _getFilteredLeadsCount().toString(),
                                      Icons.assignment,
                                      const Color(0xFF10B981),
                                      isMobile: isMobile,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildSummaryCard(
                                      selectedEmployeeId == 'All'
                                          ? 'Avg Leads/Employee'
                                          : 'Lead Conversion',
                                      selectedEmployeeId == 'All'
                                          ? (employees.isEmpty
                                                ? '0'
                                                : (leads.length /
                                                          employees.length)
                                                      .toStringAsFixed(1))
                                          : _getConversionRate(),
                                      Icons.trending_up,
                                      const Color(0xFFF59E0B),
                                      isMobile: isMobile,
                                    ),
                                  ),
                                ],
                              ),
                        SizedBox(height: isMobile ? 16 : 32),

                        // Charts Section
                        isMobile
                            ? Column(
                                children: [
                                  _buildStatusDistributionChart(
                                    isMobile: isMobile,
                                  ),
                                  const SizedBox(height: 16),
                                  selectedEmployeeId == 'All'
                                      ? _buildTopPerformersCard(
                                          isMobile: isMobile,
                                        )
                                      : _buildEmployeeStatsCard(
                                          isMobile: isMobile,
                                        ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Status Distribution Chart
                                  Expanded(
                                    flex: 2,
                                    child: _buildStatusDistributionChart(
                                      isMobile: isMobile,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  // Top Performers or Employee Stats
                                  Expanded(
                                    child: selectedEmployeeId == 'All'
                                        ? _buildTopPerformersCard(
                                            isMobile: isMobile,
                                          )
                                        : _buildEmployeeStatsCard(
                                            isMobile: isMobile,
                                          ),
                                  ),
                                ],
                              ),
                        SizedBox(height: isMobile ? 16 : 24),

                        // Performance Metrics
                        if (selectedEmployeeId != 'All')
                          _buildPerformanceMetrics(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  int _getFilteredLeadsCount() {
    if (selectedEmployeeId == 'All') {
      return leads.length;
    }
    return leads.where((lead) => lead.assigned == selectedEmployeeId).length;
  }

  String _getConversionRate() {
    final employeeLeads = leads
        .where((lead) => lead.assigned == selectedEmployeeId)
        .toList();
    if (employeeLeads.isEmpty) return '0%';

    final qualifiedLeads = employeeLeads.where((lead) {
      final statusName = statuses
          .firstWhere(
            (s) => s.id.toString() == lead.status,
            orElse: () => statuses.first,
          )
          .name
          ?.toLowerCase();
      return statusName == 'qualified' ||
          statusName == 'customer' ||
          statusName == 'visit done';
    }).length;

    return '${((qualifiedLeads / employeeLeads.length) * 100).toStringAsFixed(1)}%';
  }

  Widget _buildStatusDistributionChart({required bool isMobile}) {
    final filteredLeads = selectedEmployeeId == 'All'
        ? leads
        : leads.where((lead) => lead.assigned == selectedEmployeeId).toList();

    final statusCounts = <String, int>{};
    for (var status in statuses) {
      final count = filteredLeads
          .where((lead) => lead.status == status.id.toString())
          .length;
      if (count > 0) {
        statusCounts[status.name ?? 'Unknown'] = count;
      }
    }

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFF6366F1).withOpacity(0.02)],
        ),
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 6 : 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(isMobile ? 6 : 8),
                ),
                child: Icon(
                  Icons.pie_chart,
                  color: Colors.white,
                  size: isMobile ? 16 : 20,
                ),
              ),
              SizedBox(width: isMobile ? 8 : 12),
              Flexible(
                child: Text(
                  'Status Distribution',
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 16 : 24),
          if (statusCounts.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 20 : 40),
                child: Text(
                  'No data available',
                  style: GoogleFonts.inter(color: const Color(0xFF6B7280)),
                ),
              ),
            )
          else
            ..._buildBarChart(statusCounts, isMobile: isMobile),
        ],
      ),
    );
  }

  List<Widget> _buildBarChart(Map<String, int> data, {required bool isMobile}) {
    final maxValue = data.values.reduce(math.max).toDouble();
    final colors = [
      const Color(0xFF6366F1),
      const Color(0xFF8B5CF6),
      const Color(0xFF10B981),
      const Color(0xFFF59E0B),
      const Color(0xFFEF4444),
      const Color(0xFF06B6D4),
    ];

    return data.entries.map((entry) {
      final index = data.keys.toList().indexOf(entry.key);
      final color = colors[index % colors.length];
      final percentage = (entry.value / maxValue);

      return Padding(
        padding: EdgeInsets.only(bottom: isMobile ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    entry.key,
                    style: GoogleFonts.inter(
                      fontSize: isMobile ? 12 : 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF374151),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 8 : 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(0.3)),
                  ),
                  child: Text(
                    entry.value.toString(),
                    style: GoogleFonts.inter(
                      fontSize: isMobile ? 11 : 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Stack(
              children: [
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: percentage,
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color, color.withOpacity(0.7)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildTopPerformersCard({required bool isMobile}) {
    final sortedStats = employeeStats.entries.toList()
      ..sort(
        (a, b) => (b.value['totalLeads'] as int).compareTo(
          a.value['totalLeads'] as int,
        ),
      );

    final topPerformers = sortedStats.take(5).toList();

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFF10B981).withOpacity(0.02)],
        ),
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 6 : 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(isMobile ? 6 : 8),
                ),
                child: Icon(
                  Icons.emoji_events,
                  color: Colors.white,
                  size: isMobile ? 16 : 20,
                ),
              ),
              SizedBox(width: isMobile ? 8 : 12),
              Flexible(
                child: Text(
                  'Top Performers',
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF111827),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 16 : 24),
          ...topPerformers.asMap().entries.map((entry) {
            final index = entry.key;
            final stats = entry.value.value;
            final employee = stats['employee'] as Employee;
            final totalLeads = stats['totalLeads'] as int;

            return Padding(
              padding: EdgeInsets.only(bottom: isMobile ? 12 : 16),
              child: Row(
                children: [
                  Container(
                    width: isMobile ? 28 : 32,
                    height: isMobile ? 28 : 32,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: index == 0
                            ? [const Color(0xFFFBBF24), const Color(0xFFF59E0B)]
                            : [
                                const Color(0xFF6366F1),
                                const Color(0xFF8B5CF6),
                              ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 12 : 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: isMobile ? 8 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee.fullName,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF111827),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '$totalLeads leads',
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 11 : 12,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (index == 0)
                    Icon(
                      Icons.star,
                      color: const Color(0xFFFBBF24),
                      size: isMobile ? 18 : 20,
                    ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildEmployeeStatsCard({required bool isMobile}) {
    final stats = employeeStats[selectedEmployeeId];
    if (stats == null) {
      return const SizedBox();
    }

    final employee = stats['employee'] as Employee;
    final totalLeads = stats['totalLeads'] as int;

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFF8B5CF6).withOpacity(0.02)],
        ),
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8B5CF6).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 8 : 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: isMobile ? 20 : 24,
                ),
              ),
              SizedBox(width: isMobile ? 12 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.fullName,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      employee.email ?? 'No email',
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 11 : 12,
                        color: const Color(0xFF6B7280),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 16 : 24),
          _buildStatRow(
            'Total Leads',
            totalLeads.toString(),
            Icons.assignment,
            const Color(0xFF10B981),
          ),
          const SizedBox(height: 16),
          _buildStatRow(
            'Conversion Rate',
            _getConversionRate(),
            Icons.trending_up,
            const Color(0xFFF59E0B),
          ),
          const SizedBox(height: 16),
          _buildStatRow(
            'Staff ID',
            employee.staffid.toString(),
            Icons.badge,
            const Color(0xFF6366F1),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, const Color(0xFFF59E0B).withOpacity(0.02)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.insights,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Performance Insights',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'This employee is managing ${_getFilteredLeadsCount()} leads with a ${_getConversionRate()} conversion rate.',
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.6,
              color: const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color, {
    required bool isMobile,
  }) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 8 : 10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(isMobile ? 8 : 10),
                ),
                child: Icon(icon, color: color, size: isMobile ? 20 : 24),
              ),
            ],
          ),
          SizedBox(height: isMobile ? 12 : 16),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 22 : (value.length > 20 ? 16 : 28),
              fontWeight: FontWeight.w700,
              color: color,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: isMobile ? 6 : 8),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 12 : 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF6B7280),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
