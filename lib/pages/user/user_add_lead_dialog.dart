import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/leads_service.dart';

// Add Lead Dialog Widget for Users
class UserAddLeadDialog extends StatefulWidget {
  const UserAddLeadDialog({super.key});

  @override
  State<UserAddLeadDialog> createState() => _UserAddLeadDialogState();
}

class _UserAddLeadDialogState extends State<UserAddLeadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _projectController = TextEditingController();
  final _typologyController = TextEditingController();
  final _purposeController = TextEditingController();

  String? _selectedSource;
  bool _isSubmitting = false;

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
      // Users assign leads to themselves by default (or unassigned if logic dictates,
      // but usually they want to claim it or it goes to unassigned pool.
      // For now, let's leave assigned as null (Unassigned) or we could fetch current user ID.
      // Given the requirement "when they are addming new lead", usually means they bring it in.
      // Let's leave assigned null for now, or maybe the backend handles "addedfrom".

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
        assigned:
            null, // Or current user ID if we had it easily accessible here
        status: '2', // New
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
            width: isMobile ? null : 600,
            constraints: BoxConstraints(
              maxHeight: isMobile ? 600 : 700,
              maxWidth: isMobile ? double.infinity : 600,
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
                  // Header
                  Container(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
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
                        Icon(
                          Icons.person_add_alt_1,
                          color: Colors.white,
                          size: isMobile ? 20 : 24,
                        ),
                        SizedBox(width: isMobile ? 12 : 16),
                        Text(
                          'Add New Lead',
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 18 : 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Form Fields
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 16 : 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                            keyboardType: TextInputType.emailAddress,
                            isMobile: isMobile,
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
                              setState(() => _selectedSource = value);
                            },
                            isMobile: isMobile,
                          ),
                          SizedBox(height: isMobile ? 16 : 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildTextField(
                                  controller: _typologyController,
                                  label: 'Typology',
                                  hint: 'Type',
                                  icon: Icons.category_outlined,
                                  isMobile: isMobile,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildTextField(
                                  controller: _purposeController,
                                  label: 'Purpose',
                                  hint: 'Purpose',
                                  icon: Icons.description_outlined,
                                  isMobile: isMobile,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer
                  Container(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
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
                    child: Row(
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
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Create Lead',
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
        },
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool required = false,
    required bool isMobile,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: GoogleFonts.inter(fontSize: 14),
      decoration: InputDecoration(
        labelText: label + (required ? ' *' : ''),
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF6B7280)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required T? value,
    required String label,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    required bool isMobile,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      items: items,
      onChanged: onChanged,
      style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF6B7280)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
