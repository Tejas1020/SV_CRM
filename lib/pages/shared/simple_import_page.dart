import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/leads_service.dart';
import '../../config/supabase_config.dart';
import '../../utils/app_gradients.dart';
import '../../models/lead.dart';

/// Simple lead import page - No Facebook API needed!
/// Users can manually paste data or upload CSV
class SimpleImportPage extends StatefulWidget {
  const SimpleImportPage({super.key});

  @override
  State<SimpleImportPage> createState() => _SimpleImportPageState();
}

class _SimpleImportPageState extends State<SimpleImportPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyController = TextEditingController();
  final _notesController = TextEditingController();

  List<Employee> _employees = [];
  String? _selectedStaffId;
  bool _isLoading = false;
  List<Map<String, String>> _bulkLeads = [];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _companyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    try {
      final employees = await LeadsService.getEmployees();
      setState(() => _employees = employees);
    } catch (e) {
      print('Error loading employees: $e');
    }
  }

  /// Add a single lead manually
  Future<void> _addSingleLead() async {
    if (_nameController.text.isEmpty && _emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter at least a name or email'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final leadData = {
        'name': _nameController.text.isNotEmpty
            ? _nameController.text
            : 'No Name',
        'email': _emailController.text,
        'phonenumber': _phoneController.text,
        'company': _companyController.text,
        'description': _notesController.text.isNotEmpty
            ? _notesController.text
            : 'Imported manually',
        'assigned': _selectedStaffId ?? '', // Empty string for unassigned
        'status': '2', // Status ID 2 = "New"
        'dateadded': DateTime.now().toIso8601String(),
      };

      await SupabaseConfig.client.from('tblleads').insert(leadData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Lead added successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Clear form
        _nameController.clear();
        _emailController.clear();
        _phoneController.clear();
        _companyController.clear();
        _notesController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Import multiple leads from text (one per line)
  void _showBulkImportDialog() {
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Bulk Import Leads',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 600,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paste your leads here (one per line)\nFormat: Name, Email, Phone',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              Text(
                'Example:\nJohn Doe, john@email.com, 1234567890\nJane Smith, jane@email.com, 9876543210',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.blue[700],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                maxLines: 10,
                decoration: InputDecoration(
                  hintText: 'Paste leads here...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _parseBulkLeads(textController.text);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  /// Parse bulk leads from text
  void _parseBulkLeads(String text) {
    final lines = text.split('\n');
    final leads = <Map<String, String>>[];

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      final parts = line.split(',').map((e) => e.trim()).toList();

      leads.add({
        'name': parts.isNotEmpty ? parts[0] : 'No Name',
        'email': parts.length > 1 ? parts[1] : '',
        'phone': parts.length > 2 ? parts[2] : '',
      });
    }

    setState(() => _bulkLeads = leads);

    if (leads.isNotEmpty) {
      _showImportPreview();
    }
  }

  /// Show preview before importing
  void _showImportPreview() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Review & Import ${_bulkLeads.length} Leads',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 700,
          height: 500,
          child: Column(
            children: [
              // Staff assignment
              Row(
                children: [
                  const Icon(Icons.person_add, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Assign all to:',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedStaffId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      hint: const Text('Leave unassigned'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        ..._employees.map(
                          (emp) => DropdownMenuItem(
                            value: emp.staffid.toString(),
                            child: Text(emp.fullName),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _selectedStaffId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              // Preview list
              Expanded(
                child: ListView.builder(
                  itemCount: _bulkLeads.length,
                  itemBuilder: (context, index) {
                    final lead = _bulkLeads[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(child: Text('${index + 1}')),
                        title: Text(
                          lead['name']!,
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${lead['email']} | ${lead['phone']}',
                          style: GoogleFonts.inter(fontSize: 12),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _importBulkLeads();
            },
            icon: const Icon(Icons.cloud_upload),
            label: Text('Import ${_bulkLeads.length} Leads'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Actually import the bulk leads
  Future<void> _importBulkLeads() async {
    setState(() => _isLoading = true);

    int success = 0;
    int failed = 0;

    for (var lead in _bulkLeads) {
      try {
        final leadData = {
          'name': lead['name']!,
          'email': lead['email']!,
          'phonenumber': lead['phone']!,
          'description': 'Imported via bulk import',
          'assigned': _selectedStaffId ?? '', // Empty string for unassigned
          'status': '2', // Status ID 2 = "New"
          'dateadded': DateTime.now().toIso8601String(),
        };

        await SupabaseConfig.client.from('tblleads').insert(leadData);
        success++;
      } catch (e) {
        failed++;
        print('Failed to import lead: ${lead['name']}, Error: $e');
      }
    }

    setState(() {
      _isLoading = false;
      _bulkLeads.clear();
    });

    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 32),
              const SizedBox(width: 12),
              Text('Import Complete', style: GoogleFonts.inter()),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '✅ Successfully imported: $success',
                style: GoogleFonts.inter(color: Colors.green),
              ),
              if (failed > 0)
                Text(
                  '❌ Failed: $failed',
                  style: GoogleFonts.inter(color: Colors.red),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppGradients.prismCard,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.cloud_upload,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Simple Lead Import',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero section
            Container(
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(
                gradient: AppGradients.headerGradient,
              ),
              child: Column(
                children: [
                  const Icon(Icons.upload_file, size: 64, color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    'No Facebook API Required!',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Quickly import leads manually - no tokens, no permissions',
                    style: GoogleFonts.inter(color: Colors.white70),
                  ),
                ],
              ),
            ),

            // Action cards
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: _buildActionCard(
                      'Add Single Lead',
                      'Quick manual entry',
                      Icons.person_add,
                      Colors.blue,
                      () => _scrollToForm(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildActionCard(
                      'Bulk Import',
                      'Paste multiple leads',
                      Icons.paste,
                      Colors.green,
                      _showBulkImportDialog,
                    ),
                  ),
                ],
              ),
            ),

            // Single lead form
            Container(
              margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Single Lead',
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: 'Name *',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.person),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.email),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          decoration: InputDecoration(
                            labelText: 'Phone',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.phone),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _companyController,
                          decoration: InputDecoration(
                            labelText: 'Company',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: const Icon(Icons.business),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Notes',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(Icons.note),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      const Icon(Icons.person_add, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Assign to:',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedStaffId,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.grey[100],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          hint: const Text('Unassigned'),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Unassigned'),
                            ),
                            ..._employees.map(
                              (emp) => DropdownMenuItem(
                                value: emp.staffid.toString(),
                                child: Text(emp.fullName),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _selectedStaffId = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _addSingleLead,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add),
                      label: Text(
                        _isLoading ? 'Adding...' : 'Add Lead',
                        style: GoogleFonts.inter(fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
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
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  void _scrollToForm() {
    // Just a placeholder - form is already visible
  }
}
