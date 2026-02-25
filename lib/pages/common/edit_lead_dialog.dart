import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/lead.dart';
import '../../services/leads_service.dart';

class EditLeadDialog extends StatefulWidget {
  final Lead lead;
  final List<LeadStatus> statuses;

  const EditLeadDialog({super.key, required this.lead, required this.statuses});

  @override
  State<EditLeadDialog> createState() => _EditLeadDialogState();
}

class _EditLeadDialogState extends State<EditLeadDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _companyController;
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _websiteController;
  late TextEditingController _valueController;
  late TextEditingController _typologyController;
  late TextEditingController _projectController;
  late TextEditingController _purposeController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _addressController;
  late TextEditingController _countryController;
  String? _selectedStatusId;
  String? _selectedSource;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.lead.name);
    _emailController = TextEditingController(text: widget.lead.email);
    _phoneController = TextEditingController(text: widget.lead.phonenumber);
    _companyController = TextEditingController(text: widget.lead.company);
    _titleController = TextEditingController(text: widget.lead.title);
    _descriptionController = TextEditingController(
      text: widget.lead.description,
    );
    _websiteController = TextEditingController(text: widget.lead.website);
    _valueController = TextEditingController(
      text: widget.lead.leadValue?.toString() ?? '',
    );
    _typologyController = TextEditingController(text: widget.lead.typology);
    _projectController = TextEditingController(text: widget.lead.project);
    _purposeController = TextEditingController(text: widget.lead.purpose);
    _cityController = TextEditingController(text: widget.lead.city);
    _stateController = TextEditingController(text: widget.lead.state);
    _addressController = TextEditingController(text: widget.lead.address);
    _countryController = TextEditingController(text: widget.lead.country);
    _selectedStatusId = widget.lead.status;
    // Validate status ID
    if (_selectedStatusId != null &&
        !widget.statuses.any((s) => s.id.toString() == _selectedStatusId)) {
      _selectedStatusId = null;
    }

    _selectedSource = widget.lead.source;
    // Validate source
    const validSources = [
      'Facebook',
      'Housing',
      '99 Acers',
      'Reference',
      'Telecalling',
    ];
    if (_selectedSource != null &&
        _selectedSource!.isNotEmpty &&
        !validSources.contains(_selectedSource)) {
      // If source is not in the list, we can either add it or set to null.
      // For now, let's keep it null to avoid crash, or maybe add it to items dynamically.
      // But since items are hardcoded in build, we'll just set to null if invalid.
      // Better approach: Add it to the list in build if it exists.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _companyController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _websiteController.dispose();
    _valueController.dispose();
    _typologyController.dispose();
    _projectController.dispose();
    _purposeController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> _saveLead() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final result = await LeadsService.updateLead(
        leadId: widget.lead.id,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phonenumber: _phoneController.text.trim(),
        company: _companyController.text.trim(),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        website: _websiteController.text.trim(),
        leadValue: double.tryParse(_valueController.text.trim()),
        typology: _typologyController.text.trim(),
        project: _projectController.text.trim().isEmpty
            ? null
            : _projectController.text.trim(),
        purpose: _purposeController.text.trim().isEmpty
            ? null
            : _purposeController.text.trim(),
        source: _selectedSource,
        city: _cityController.text.trim(),
        state: _stateController.text.trim(),
        address: _addressController.text.trim(),
        country: _countryController.text.trim(),
      );

      if (mounted) {
        if (result['success'] == true) {
          // Construct updated lead
          final updatedStatus = widget.statuses.firstWhere(
            (s) => s.id.toString() == _selectedStatusId,
            orElse: () => LeadStatus(
              id: int.tryParse(_selectedStatusId ?? '0') ?? 0,
              name: widget.lead.statusName,
              color: widget.lead.statusColor,
            ),
          );

          final updatedLead = widget.lead.copyWith(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            phonenumber: _phoneController.text.trim(),
            company: _companyController.text.trim(),
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            website: _websiteController.text.trim(),
            leadValue: double.tryParse(_valueController.text.trim()),
            typology: _typologyController.text.trim(),
            project: _projectController.text.trim().isEmpty
                ? null
                : _projectController.text.trim(),
            purpose: _purposeController.text.trim().isEmpty
                ? null
                : _purposeController.text.trim(),
            source: _selectedSource,
            city: _cityController.text.trim(),
            state: _stateController.text.trim(),
            address: _addressController.text.trim(),
            country: _countryController.text.trim(),
            status: _selectedStatusId,
            statusName: updatedStatus.name,
            statusColor: updatedStatus.color,
          );

          Navigator.pop(context, updatedLead); // Return updated lead
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Lead updated successfully'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to update lead'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating lead: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 600,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit,
                      color: Color(0xFF6366F1),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Edit Lead Details',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111827),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),
            ),

            // Form Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Basic Information'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _nameController,
                              label: 'Name',
                              icon: Icons.person_outline,
                              validator: (v) =>
                                  v?.isEmpty == true ? 'Required' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _emailController,
                              label: 'Email',
                              icon: Icons.email_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _phoneController,
                              label: 'Phone',
                              icon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _companyController,
                              label: 'Company',
                              icon: Icons.business_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _titleController,
                              label: 'Title/Position',
                              icon: Icons.badge_outlined,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _websiteController,
                              label: 'Website',
                              icon: Icons.language_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      _buildSectionTitle('Lead Details'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _valueController,
                              label: 'Lead Value',
                              icon: Icons.attach_money,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _typologyController,
                              label: 'Typology',
                              icon: Icons.category_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _projectController,
                              label: 'Project',
                              icon: Icons.apartment_outlined,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _purposeController,
                              label: 'Purpose',
                              icon: Icons.flag_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildDropdownField(
                        value: _selectedStatusId,
                        label: 'Status',
                        items: widget.statuses.map((s) {
                          return DropdownMenuItem(
                            value: s.id.toString(),
                            child: Text(s.name ?? ''),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _selectedStatusId = val),
                      ),
                      const SizedBox(height: 16),
                      _buildDropdownField(
                        value: _selectedSource,
                        label: 'Lead Source',
                        items: () {
                          final sources = {
                            'Facebook',
                            'Housing',
                            '99 Acers',
                            'Reference',
                            'Telecalling',
                          };
                          if (_selectedSource != null &&
                              _selectedSource!.isNotEmpty) {
                            sources.add(_selectedSource!);
                          }
                          return sources.map((source) {
                            return DropdownMenuItem<String>(
                              value: source,
                              child: Text(source),
                            );
                          }).toList();
                        }(),
                        onChanged: (val) =>
                            setState(() => _selectedSource = val),
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        icon: Icons.description_outlined,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 24),

                      _buildSectionTitle('Address'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _cityController,
                              label: 'City',
                              icon: Icons.location_city_outlined,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _stateController,
                              label: 'State',
                              icon: Icons.map_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _countryController,
                              label: 'Country ID',
                              icon: Icons.public_outlined,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _addressController,
                              label: 'Address',
                              icon: Icons.place_outlined,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveLead,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Save Changes',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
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
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF6B7280),
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(
          color: const Color(0xFF6B7280),
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF9CA3AF), size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required T? value,
    required String label,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF111827)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          color: const Color(0xFF6B7280),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }
}
