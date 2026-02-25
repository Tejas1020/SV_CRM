import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/site_visit.dart';
import '../../services/site_visits_service.dart';
import '../../utils/app_gradients.dart';

class AllSiteVisitsPage extends StatefulWidget {
  const AllSiteVisitsPage({super.key});

  @override
  State<AllSiteVisitsPage> createState() => _AllSiteVisitsPageState();
}

class _AllSiteVisitsPageState extends State<AllSiteVisitsPage> {
  List<SiteVisit> _visits = [];
  List<SiteVisit> _filteredVisits = [];
  bool _isLoading = false;
  String _filter = 'upcoming'; // upcoming, all, today
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  Future<void> _loadVisits() async {
    setState(() => _isLoading = true);
    try {
      List<SiteVisit> visits;
      switch (_filter) {
        case 'upcoming':
          visits = await SiteVisitsService.getAllUpcomingVisits();
          break;
        case 'completed':
          visits = await SiteVisitsService.getAllCompletedVisits();
          break;
        default:
          visits = await SiteVisitsService.getAllVisits();
      }
      setState(() {
        _visits = visits;
        _applyFilters();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading visits: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _filteredVisits = _visits.where((visit) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          visit.clientName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          visit.employeeName!.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          visit.propertyInterested.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );

      return matchesSearch;
    }).toList();

    // Group by employee
    _filteredVisits.sort((a, b) {
      final employeeCompare = a.employeeName!.compareTo(b.employeeName!);
      if (employeeCompare != 0) return employeeCompare;
      return a.visitDate.compareTo(b.visitDate);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.headerGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchAndFilter(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredVisits.isEmpty
                    ? _buildEmptyState()
                    : _buildVisitsList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Site Visits',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _filter == 'upcoming'
                      ? 'View upcoming employee visits'
                      : _filter == 'completed'
                      ? 'View completed employee visits'
                      : 'View all employee client visits',
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_filteredVisits.length} Visits',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          TextField(
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
                _applyFilters();
              });
            },
            decoration: InputDecoration(
              hintText: 'Search by client, employee, or property...',
              hintStyle: GoogleFonts.inter(color: Colors.white70),
              prefixIcon: const Icon(Icons.search, color: Colors.white),
              filled: true,
              fillColor: Colors.white24,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            style: GoogleFonts.inter(color: Colors.white),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildFilterChip('Upcoming', 'upcoming'),
              const SizedBox(width: 8),
              _buildFilterChip('Completed', 'completed'),
              const SizedBox(width: 8),
              _buildFilterChip('All', 'all'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _filter = value);
        _loadVisits();
      },
      backgroundColor: Colors.white24,
      selectedColor: Colors.white,
      labelStyle: GoogleFonts.inter(
        color: isSelected ? Colors.blue[700] : Colors.white,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 80, color: Colors.white54),
          const SizedBox(height: 16),
          Text(
            'No site visits found',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No visits match your search criteria',
            style: GoogleFonts.inter(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsList() {
    // Group visits by employee
    final Map<String, List<SiteVisit>> groupedVisits = {};
    for (var visit in _filteredVisits) {
      final employeeName = visit.employeeName ?? 'Unknown';
      if (!groupedVisits.containsKey(employeeName)) {
        groupedVisits[employeeName] = [];
      }
      groupedVisits[employeeName]!.add(visit);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: groupedVisits.length,
      itemBuilder: (context, index) {
        final employeeName = groupedVisits.keys.elementAt(index);
        final visits = groupedVisits[employeeName]!;
        return _buildEmployeeSection(employeeName, visits);
      },
    );
  }

  Widget _buildEmployeeSection(String employeeName, List<SiteVisit> visits) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(
                  employeeName[0].toUpperCase(),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employeeName,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${visits.length} visit${visits.length != 1 ? 's' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ...visits.map((visit) => _buildVisitCard(visit)).toList(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildVisitCard(SiteVisit visit) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.person, color: Colors.blue[700]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.clientName,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        visit.clientContact,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(visit.status),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow(Icons.home, 'Property', visit.propertyInterested),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.calendar_today, 'Date', visit.formattedDate),
            if (visit.visitTime != null) ...[
              const SizedBox(height: 8),
              _buildInfoRow(Icons.access_time, 'Time', visit.visitTime!),
            ],
            if (visit.notes != null && visit.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow(Icons.note, 'Notes', visit.notes!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(child: Text(value, style: GoogleFonts.inter(fontSize: 14))),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'scheduled':
        color = Colors.green;
        icon = Icons.schedule;
        break;
      case 'completed':
        color = Colors.blue;
        icon = Icons.check_circle;
        break;
      case 'cancelled':
        color = Colors.red;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.orange;
        icon = Icons.event;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
