import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/leads_service.dart';
import '../../models/lead.dart';
import '../../utils/responsive_helper.dart';

class SentBackLeadsPage extends StatefulWidget {
  const SentBackLeadsPage({super.key});

  @override
  State<SentBackLeadsPage> createState() => _SentBackLeadsPageState();
}

class _SentBackLeadsPageState extends State<SentBackLeadsPage> {
  List<Lead> sentBackLeads = [];
  List<Employee> employees = [];
  List<LeadStatus> statuses = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      // Load all leads, employees, and statuses
      final allLeads = await LeadsService.getLeads();
      final allEmployees = await LeadsService.getEmployees();
      employees = allEmployees.where((e) => e.active == 1).toList();
      statuses = await LeadsService.getStatuses();

      // Filter leads that are unassigned (sent back)
      final unassignedLeads = allLeads
          .where(
            (lead) =>
                lead.assigned == null ||
                lead.assigned == '' ||
                lead.assigned == 'Unassigned',
          )
          .toList();

      // Load "sent back by" information and notes for each lead
      for (var lead in unassignedLeads) {
        final sentBackBy = await LeadsService.getLeadSentBackBy(lead.id);
        lead.sentBackBy = sentBackBy ?? 'Unknown';
      }

      sentBackLeads = unassignedLeads;
      setState(() => isLoading = false);
    } catch (e) {
      print('Error loading sent back leads: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _editProject(Lead lead) async {
    final TextEditingController controller = TextEditingController(
      text: lead.project ?? '',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Project',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      try {
        await LeadsService.updateLeadProject(lead.id, result);
        lead.project = result;
        setState(() {});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Project updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update project: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _updateLeadStatus(Lead lead, String newStatusId) async {
    try {
      await LeadsService.updateLeadStatus(lead.id, newStatusId);

      // Update local state
      final status = statuses.firstWhere(
        (s) => s.id.toString() == newStatusId,
        orElse: () => statuses.first,
      );
      lead.statusName = status.name;
      lead.statusColor = status.color;

      setState(() {});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to ${status.name}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _reassignLead(Lead lead, String staffId) async {
    try {
      await LeadsService.updateLeadAssignment(
        int.parse(lead.id.toString()),
        staffId,
      );

      // Add note about reassignment
      final employee = employees.firstWhere(
        (e) => e.staffid.toString() == staffId,
        orElse: () => employees.first,
      );

      await LeadsService.addLeadNote(
        int.parse(lead.id.toString()),
        'Lead reassigned to ${employee.fullName} by admin',
      );

      // Reload data
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lead reassigned successfully'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reassigning lead: $e'),
            backgroundColor: Colors.red,
          ),
        );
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
      case 'customer':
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

  @override
  Widget build(BuildContext context) {
    // Get isMobile for AppBar (top level, safe to use ResponsiveHelper)
    final isMobileAppBar = ResponsiveHelper.isMobile(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          'Sent Back Leads',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontSize: isMobileAppBar ? 18 : 20,
          ),
        ),
        backgroundColor: const Color(0xFFEF4444),
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Colors.white,
            size: isMobileAppBar ? 20 : 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Get isMobile from constraints for body content
          final isMobile = constraints.maxWidth < 768;
          return isLoading
              ? const Center(child: CircularProgressIndicator())
              : sentBackLeads.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: isMobile ? 64 : 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Sent Back Leads',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All leads are currently assigned',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 12 : 14,
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Info Banner
                    Container(
                      margin: EdgeInsets.all(isMobile ? 12 : 16),
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                        ),
                        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF4444).withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.white,
                            size: isMobile ? 20 : 24,
                          ),
                          SizedBox(width: isMobile ? 12 : 16),
                          Expanded(
                            child: Text(
                              '${sentBackLeads.length} leads waiting for reassignment',
                              style: GoogleFonts.inter(
                                fontSize: isMobile ? 13 : 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Leads Table
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.all(isMobile ? 12 : 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            isMobile ? 12 : 16,
                          ),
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFFEF4444).withOpacity(0.1),
                                      const Color(0xFFDC2626).withOpacity(0.05),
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
                                      flex: 2,
                                      child: Text(
                                        'Name',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Email',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Phone',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Status',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Project',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Sent Back By',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Notes',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Reassign To',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF111827),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            // Table Body
                            Expanded(
                              child: ListView.builder(
                                itemCount: sentBackLeads.length,
                                itemBuilder: (context, index) {
                                  final lead = sentBackLeads[index];
                                  final colorMap = _getStatusColorMap(
                                    lead.statusName,
                                  );
                                  // Use the isMobile value from parent build method
                                  if (isMobile) {
                                    return _buildLeadCard(
                                      lead,
                                      colorMap,
                                      index,
                                      context,
                                    );
                                  }
                                  return _buildTableRow(
                                    lead,
                                    colorMap,
                                    index,
                                    context,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
        },
      ),
    );
  }

  // Mobile-friendly card layout for sent back leads
  Widget _buildLeadCard(
    Lead lead,
    Map<String, Color> colorMap,
    int index,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFEF4444).withOpacity(0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row with Name and Avatar
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      (lead.name?.isNotEmpty ?? false)
                          ? lead.name!.substring(0, 1).toUpperCase()
                          : 'U',
                      style: GoogleFonts.inter(
                        fontSize: 18,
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
                      Text(
                        lead.name ?? 'No Name',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF111827),
                        ),
                      ),
                      if (lead.email != null) ...[
                        const SizedBox(height: 4),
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
            const SizedBox(height: 12),
            // Status Badge - Editable
            PopupMenuButton<String>(
              onSelected: (String newStatusId) {
                _updateLeadStatus(lead, newStatusId);
              },
              itemBuilder: (BuildContext context) {
                return statuses.map((status) {
                  final statusColorMap = _getStatusColorMap(status.name);
                  return PopupMenuItem<String>(
                    value: status.id.toString(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColorMap['light'],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: statusColorMap['primary']!.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColorMap['primary'],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            status.name ?? 'Unknown',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: statusColorMap['primary'],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorMap['light'],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorMap['primary']!.withOpacity(0.25),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colorMap['primary'],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        lead.statusName ?? 'Unknown',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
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
            ),
            const SizedBox(height: 16),
            // Contact Details
            _buildMobileDetailRow(
              Icons.phone_outlined,
              lead.phonenumber ?? 'N/A',
              const Color(0xFF10B981),
            ),
            const SizedBox(height: 12),
            // Project - Editable
            _buildMobileEditableField(
              'Project',
              lead.project ?? 'N/A',
              Icons.business_center_outlined,
              const Color(0xFF8B5CF6),
              () => _editProject(lead),
            ),
            const SizedBox(height: 12),
            // Sent Back By
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.person_remove,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sent Back By',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFFF59E0B).withOpacity(0.8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lead.sentBackBy ?? 'Unknown',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFD97706),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Action Buttons Row
            Row(
              children: [
                Expanded(
                  child: _buildMobileActionButton(
                    Icons.note_outlined,
                    'Notes',
                    const Color(0xFF6366F1),
                    () => _showNotes(context, lead),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: _buildReassignButton(context, lead)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileDetailRow(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: const Color(0xFF4B5563),
              fontWeight: FontWeight.w400,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileEditableField(
    String label,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.2), width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: color.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: const Color(0xFF1F2937),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_outlined, size: 14, color: color.withOpacity(0.6)),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileActionButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReassignButton(BuildContext context, Lead lead) {
    return PopupMenuButton<String>(
      onSelected: (staffId) => _reassignLead(lead, staffId),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF10B981), Color(0xFF059669)],
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_add, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              'Assign',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 16, color: Colors.white),
          ],
        ),
      ),
      itemBuilder: (context) => employees.map((employee) {
        return PopupMenuItem<String>(
          value: employee.staffid.toString(),
          child: Text(
            employee.fullName,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTableRow(
    Lead lead,
    Map<String, Color> colorMap,
    int index,
    BuildContext context,
  ) {
    final bgColor = index.isEven ? Colors.white : const Color(0xFFF9FAFB);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFE5E7EB).withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Name
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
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
          // Email
          Expanded(
            flex: 2,
            child: Text(
              lead.email ?? 'N/A',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF6B7280),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Phone
          Expanded(
            flex: 2,
            child: Text(
              lead.phonenumber ?? 'N/A',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: const Color(0xFF6B7280),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Status - Editable Dropdown
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PopupMenuButton<String>(
                onSelected: (String newStatusId) {
                  _updateLeadStatus(lead, newStatusId);
                },
                itemBuilder: (BuildContext context) {
                  return statuses.map((status) {
                    final statusColorMap = _getStatusColorMap(status.name);
                    return PopupMenuItem<String>(
                      value: status.id.toString(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColorMap['light'],
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: statusColorMap['primary']!.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: statusColorMap['primary'],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                status.name ?? 'Unknown',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: statusColorMap['primary'],
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList();
                },
                child: Builder(
                  builder: (context) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorMap['light'],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: colorMap['primary']!.withOpacity(0.25),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: colorMap['primary'],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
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
                            size: 14,
                            color: colorMap['primary'],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          // Project - Editable
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: () => _editProject(lead),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF8B5CF6).withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.business_center_outlined,
                      size: 13,
                      color: const Color(0xFF8B5CF6),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        lead.project ?? 'N/A',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF8B5CF6),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.edit_outlined,
                      size: 12,
                      color: const Color(0xFF8B5CF6).withOpacity(0.6),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Sent Back By
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_remove,
                    size: 14,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      lead.sentBackBy ?? 'Unknown',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD97706),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Notes
          Expanded(
            flex: 2,
            child: Center(
              child: InkWell(
                onTap: () => _showNotes(context, lead),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.note_outlined,
                        size: 14,
                        color: Color(0xFF6366F1),
                      ),
                      const SizedBox(width: 6),
                      FutureBuilder<int>(
                        future: _getNotesCount(lead.id),
                        builder: (context, snapshot) {
                          final count = snapshot.data ?? 0;
                          return Text(
                            count > 0
                                ? '$count note${count > 1 ? 's' : ''}'
                                : 'View Notes',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6366F1),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Reassign To
          Expanded(
            flex: 2,
            child: Center(
              child: PopupMenuButton<String>(
                onSelected: (staffId) => _reassignLead(lead, staffId),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF10B981), Color(0xFF059669)],
                    ),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_add,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Assign',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down,
                        size: 16,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
                itemBuilder: (context) => employees.map((employee) {
                  return PopupMenuItem<String>(
                    value: employee.staffid.toString(),
                    child: Text(
                      employee.fullName,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<int> _getNotesCount(int leadId) async {
    try {
      final notes = await LeadsService.getLeadNotes(leadId);
      return notes.length;
    } catch (e) {
      print('Error getting notes count: $e');
      return 0;
    }
  }

  Future<void> _showNotes(BuildContext context, Lead lead) async {
    try {
      final notes = await LeadsService.getLeadNotes(lead.id);

      if (!context.mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 768;
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
              ),
              child: Container(
                width: isMobile ? null : 600,
                constraints: BoxConstraints(maxHeight: isMobile ? 600 : 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: EdgeInsets.all(isMobile ? 16 : 20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(isMobile ? 12 : 16),
                          topRight: Radius.circular(isMobile ? 12 : 16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.note_outlined,
                            color: Colors.white,
                            size: isMobile ? 20 : 24,
                          ),
                          SizedBox(width: isMobile ? 8 : 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lead Notes',
                                  style: GoogleFonts.inter(
                                    fontSize: isMobile ? 16 : 18,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${lead.name ?? "Lead"} - #${lead.id}',
                                  style: GoogleFonts.inter(
                                    fontSize: isMobile ? 11 : 12,
                                    color: Colors.white.withOpacity(0.9),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.close,
                              color: Colors.white,
                              size: isMobile ? 20 : 24,
                            ),
                            padding: EdgeInsets.all(isMobile ? 8 : 12),
                            constraints: BoxConstraints(
                              minWidth: isMobile ? 36 : 48,
                              minHeight: isMobile ? 36 : 48,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    // Notes List
                    Flexible(
                      child: notes.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.note_outlined,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No notes available',
                                    style: GoogleFonts.inter(
                                      fontSize: 16,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.all(isMobile ? 12 : 16),
                              itemCount: notes.length,
                              itemBuilder: (context, index) {
                                final note = notes[index];
                                final dateAdded = note['dateadded']?.toString();
                                final description =
                                    note['description']?.toString() ?? '';
                                DateTime? dateTime;
                                if (dateAdded != null && dateAdded.isNotEmpty) {
                                  try {
                                    dateTime = DateTime.parse(dateAdded);
                                  } catch (e) {
                                    // Ignore parse errors
                                  }
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FAFB),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE5E7EB),
                                      width: 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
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
                                              Icons.note,
                                              size: 16,
                                              color: Color(0xFF6366F1),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (dateTime != null)
                                            Expanded(
                                              child: Text(
                                                _formatDate(dateTime),
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  color: const Color(
                                                    0xFF6B7280,
                                                  ),
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.copy,
                                              size: 18,
                                              color: Color(0xFF6366F1),
                                            ),
                                            tooltip: 'Copy note',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            onPressed: () async {
                                              await Clipboard.setData(
                                                ClipboardData(
                                                  text: description,
                                                ),
                                              );
                                              if (mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      '✅ Note copied to clipboard!',
                                                    ),
                                                    backgroundColor:
                                                        Colors.green,
                                                    duration: Duration(
                                                      seconds: 2,
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        description,
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: const Color(0xFF111827),
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.person_outline,
                                            size: 12,
                                            color: const Color(
                                              0xFF6B7280,
                                            ).withOpacity(0.7),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'By: ${note['author_name']?.toString() ?? 'Unknown'}',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: const Color(0xFF6B7280),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    // Footer
                    Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: const Color(0xFFE5E7EB),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'Close',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: isMobile ? 14 : 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading notes: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'Just now';
        }
        return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
      }
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
