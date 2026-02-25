import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/lead.dart';
import '../../services/leads_service.dart';
import '../common/searchable_selection_dialog.dart';

// Add Lead Dialog Widget
class AddLeadDialog extends StatefulWidget {
  final List<Employee> employees;
  final List<LeadStatus> statuses;

  const AddLeadDialog({
    super.key,
    required this.employees,
    required this.statuses,
  });

  @override
  State<AddLeadDialog> createState() => _AddLeadDialogState();
}

class _AddLeadDialogState extends State<AddLeadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _projectController = TextEditingController();
  final _typologyController = TextEditingController();
  final _purposeController = TextEditingController();

  String? _selectedStatusId;
  String? _selectedAssignedId;
  String? _selectedSource;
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
      // Check for duplicate email
      if (_emailController.text.trim().isNotEmpty) {
        final emailExists = await LeadsService.checkEmailExists(
          _emailController.text.trim(),
        );

        if (emailExists) {
          if (mounted) {
            setState(() => _isSubmitting = false);
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Duplicate Email'),
                content: const Text('Same email id exist already'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
            return;
          }
        }
      }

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
        assigned: _selectedAssignedId?.isEmpty ?? true
            ? null
            : _selectedAssignedId,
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
        source: _selectedSource,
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
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 768;
          return Container(
            width: isMobile ? null : 750,
            constraints: BoxConstraints(
              maxHeight: isMobile ? 600 : 750,
              maxWidth: isMobile ? double.infinity : 750,
            ),
            margin: EdgeInsets.all(isMobile ? 12 : 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(isMobile ? 16 : 24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: isMobile ? 20 : 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Modern Header with Gradient
                  Container(
                    padding: EdgeInsets.all(isMobile ? 16 : 28),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isMobile ? 16 : 24),
                        topRight: Radius.circular(isMobile ? 16 : 24),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(isMobile ? 8 : 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(
                              isMobile ? 8 : 12,
                            ),
                          ),
                          child: Icon(
                            Icons.person_add_alt_1,
                            color: Colors.white,
                            size: isMobile ? 20 : 28,
                          ),
                        ),
                        SizedBox(width: isMobile ? 12 : 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add New Lead',
                                style: GoogleFonts.inter(
                                  fontSize: isMobile ? 20 : 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              if (!isMobile) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Fill in the details to create a new lead',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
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
                            onPressed: _isSubmitting
                                ? null
                                : () => Navigator.pop(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Form Fields - Scrollable
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 16 : 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Basic Information Section Card
                          _buildSectionCard(
                            title: 'Lead Information',
                            icon: Icons.person_outline,
                            color: const Color(0xFF6366F1),
                            isMobile: isMobile,
                            child: Column(
                              children: [
                                _buildTextField(
                                  controller: _nameController,
                                  label: 'Full Name',
                                  hint: 'Enter lead full name',
                                  icon: Icons.person_outline,
                                  required: true,
                                  isMobile: isMobile,
                                ),
                                SizedBox(height: isMobile ? 16 : 20),
                                isMobile
                                    ? Column(
                                        children: [
                                          _buildTextField(
                                            controller: _phoneController,
                                            label: 'Contact Number',
                                            hint: '+1 234 567 8900',
                                            icon: Icons.phone_outlined,
                                            keyboardType: TextInputType.phone,
                                            isMobile: isMobile,
                                          ),
                                          SizedBox(height: isMobile ? 16 : 20),
                                          _buildTextField(
                                            controller: _emailController,
                                            label: 'Email ID',
                                            hint: 'name@example.com',
                                            icon: Icons.email_outlined,
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            isMobile: isMobile,
                                          ),
                                        ],
                                      )
                                    : Row(
                                        children: [
                                          Expanded(
                                            child: _buildTextField(
                                              controller: _phoneController,
                                              label: 'Contact Number',
                                              hint: '+1 234 567 8900',
                                              icon: Icons.phone_outlined,
                                              keyboardType: TextInputType.phone,
                                              isMobile: isMobile,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildTextField(
                                              controller: _emailController,
                                              label: 'Email ID',
                                              hint: 'name@example.com',
                                              icon: Icons.email_outlined,
                                              keyboardType:
                                                  TextInputType.emailAddress,
                                              isMobile: isMobile,
                                            ),
                                          ),
                                        ],
                                      ),
                                SizedBox(height: isMobile ? 16 : 20),
                                _buildTextField(
                                  controller: _projectController,
                                  label: 'Project',
                                  hint: 'Enter project name',
                                  icon: Icons.business_center_outlined,
                                  isMobile: isMobile,
                                ),
                                SizedBox(height: isMobile ? 16 : 20),
                                isMobile
                                    ? Column(
                                        children: [
                                          _buildTextField(
                                            controller: _typologyController,
                                            label: 'Typology',
                                            hint: 'Enter typology type',
                                            icon: Icons.category_outlined,
                                            isMobile: isMobile,
                                          ),
                                          SizedBox(height: isMobile ? 16 : 20),
                                          _buildTextField(
                                            controller: _purposeController,
                                            label: 'Purpose',
                                            hint: 'Enter purpose',
                                            icon: Icons.description_outlined,
                                            isMobile: isMobile,
                                          ),
                                        ],
                                      )
                                    : Row(
                                        children: [
                                          Expanded(
                                            child: _buildTextField(
                                              controller: _typologyController,
                                              label: 'Typology',
                                              hint: 'Enter typology type',
                                              icon: Icons.category_outlined,
                                              isMobile: isMobile,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildTextField(
                                              controller: _purposeController,
                                              label: 'Purpose',
                                              hint: 'Enter purpose',
                                              icon: Icons.description_outlined,
                                              isMobile: isMobile,
                                            ),
                                          ),
                                        ],
                                      ),
                              ],
                            ),
                          ),

                          SizedBox(height: isMobile ? 16 : 24),

                          // Assignment & Status Section Card
                          _buildSectionCard(
                            title: 'Assignment & Status',
                            icon: Icons.assignment_ind_outlined,
                            color: const Color(0xFF10B981),
                            isMobile: isMobile,
                            child: isMobile
                                ? Column(
                                    children: [
                                      _buildDropdownField(
                                        value: _selectedStatusId,
                                        label: 'Lead Status',
                                        icon: Icons.flag_outlined,
                                        items: widget.statuses.map((status) {
                                          return DropdownMenuItem<String>(
                                            value: status.id.toString(),
                                            child: Text(
                                              status.name ?? 'Unknown',
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          setState(
                                            () => _selectedStatusId = value,
                                          );
                                        },
                                        isMobile: isMobile,
                                      ),
                                      SizedBox(height: isMobile ? 16 : 20),
                                      _buildDropdownField(
                                        value: _selectedSource,
                                        label: 'Lead Source',
                                        icon: Icons.source_outlined,
                                        items:
                                            [
                                              'Facebook',
                                              'Housing',
                                              '99 Acers',
                                              'Reference',
                                              'Telecalling',
                                            ].map((source) {
                                              return DropdownMenuItem<String>(
                                                value: source,
                                                child: Text(source),
                                              );
                                            }).toList(),
                                        onChanged: (value) {
                                          setState(
                                            () => _selectedSource = value,
                                          );
                                        },
                                        isMobile: isMobile,
                                      ),
                                      SizedBox(height: isMobile ? 16 : 20),
                                      _buildsearchableSelector(
                                        value: _selectedAssignedId,
                                        label: 'Assigned',
                                        icon: Icons.person_outline,
                                        items: widget.employees,
                                        onChanged: (value) {
                                          setState(
                                            () => _selectedAssignedId = value,
                                          );
                                        },
                                        isMobile: isMobile,
                                        context: context,
                                      ),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      Expanded(
                                        child: _buildDropdownField(
                                          value: _selectedStatusId,
                                          label: 'Lead Status',
                                          icon: Icons.flag_outlined,
                                          items: widget.statuses.map((status) {
                                            return DropdownMenuItem<String>(
                                              value: status.id.toString(),
                                              child: Text(
                                                status.name ?? 'Unknown',
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (value) {
                                            setState(
                                              () => _selectedStatusId = value,
                                            );
                                          },
                                          isMobile: isMobile,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildDropdownField(
                                          value: _selectedSource,
                                          label: 'Lead Source',
                                          icon: Icons.source_outlined,
                                          items:
                                              [
                                                'Facebook',
                                                'Housing',
                                                '99 Acers',
                                                'Reference',
                                                'Telecalling',
                                              ].map((source) {
                                                return DropdownMenuItem<String>(
                                                  value: source,
                                                  child: Text(source),
                                                );
                                              }).toList(),
                                          onChanged: (value) {
                                            setState(
                                              () => _selectedSource = value,
                                            );
                                          },
                                          isMobile: isMobile,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: _buildsearchableSelector(
                                          value: _selectedAssignedId,
                                          label: 'Assigned',
                                          icon: Icons.person_outline,
                                          items: widget.employees,
                                          onChanged: (value) {
                                            setState(
                                              () => _selectedAssignedId = value,
                                            );
                                          },
                                          isMobile: isMobile,
                                          context: context,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Modern Action Footer
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 28,
                      vertical: isMobile ? 16 : 20,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(isMobile ? 16 : 24),
                        bottomRight: Radius.circular(isMobile ? 16 : 24),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: const Color(0xFFE5E7EB),
                          width: 1,
                        ),
                      ),
                    ),
                    child: isMobile
                        ? Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF10B981),
                                        Color(0xFF059669),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF10B981,
                                        ).withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton.icon(
                                    onPressed: _isSubmitting
                                        ? null
                                        : _submitForm,
                                    icon: _isSubmitting
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                          ),
                                    label: Text(
                                      _isSubmitting
                                          ? 'Creating...'
                                          : 'Create Lead',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 14,
                                      ),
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
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    'Cancel',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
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
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'Cancel',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF10B981),
                                      Color(0xFF059669),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF10B981,
                                      ).withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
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
                                      : const Icon(Icons.add_rounded, size: 20),
                                  label: Text(
                                    _isSubmitting
                                        ? 'Creating...'
                                        : 'Create Lead',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 28,
                                      vertical: 14,
                                    ),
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
  }

  // Helper method to build section cards
  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
    required bool isMobile,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(isMobile ? 12 : 16),
                topRight: Radius.circular(isMobile ? 12 : 16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 6 : 8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(isMobile ? 6 : 8),
                  ),
                  child: Icon(icon, color: color, size: isMobile ? 18 : 20),
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: EdgeInsets.all(isMobile ? 12 : 20), child: child),
        ],
      ),
    );
  }

  Widget _buildsearchableSelector({
    required String? value,
    required String label,
    required IconData icon,
    required List<Employee> items,
    required ValueChanged<String?> onChanged,
    required bool isMobile,
    required BuildContext context,
  }) {
    String displayText = 'Unassigned';
    if (value != null && value.isNotEmpty) {
      try {
        final employee = items.firstWhere((e) => e.staffid.toString() == value);
        displayText = employee.fullName;
      } catch (e) {
        // keep Unassigned if not found
      }
    }

    return InkWell(
      onTap: () async {
        final result = await showDialog<String>(
          context: context,
          builder: (context) => SearchableSelectionDialog(
            items: items,
            initialValue: value,
            title: 'Select $label',
          ),
        );
        if (result != null) {
          onChanged(result == 'Unassigned' ? null : result);
        }
      },
      child: Container(
        height: 50, // Match typical input height
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF6B7280)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (value != null)
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  Text(
                    displayText,
                    style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }

  // Helper method to build styled text fields
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool required = false,
    required bool isMobile,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: isMobile ? 4 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: GoogleFonts.inter(
          fontSize: isMobile ? 13 : 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF111827),
        ),
        decoration: InputDecoration(
          labelText: label + (required ? ' *' : ''),
          labelStyle: GoogleFonts.inter(
            fontSize: isMobile ? 12 : 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF6B7280),
          ),
          hintText: hint,
          hintStyle: GoogleFonts.inter(
            fontSize: isMobile ? 13 : 14,
            color: const Color(0xFF9CA3AF),
          ),
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF6366F1),
            size: isMobile ? 18 : 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 14 : 16,
            vertical: isMobile ? 14 : 16,
          ),
        ),
      ),
    );
  }

  // Helper method to build styled dropdown fields
  Widget _buildDropdownField<T>({
    required T? value,
    required String label,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    required bool isMobile,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: isMobile ? 4 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.inter(
            fontSize: isMobile ? 12 : 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF6B7280),
          ),
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF6366F1),
            size: isMobile ? 18 : 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 14 : 16,
            vertical: isMobile ? 14 : 16,
          ),
        ),
        items: items,
        onChanged: onChanged,
        style: GoogleFonts.inter(
          fontSize: isMobile ? 13 : 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF111827),
        ),
        dropdownColor: Colors.white,
        iconSize: isMobile ? 20 : 24,
      ),
    );
  }
}
