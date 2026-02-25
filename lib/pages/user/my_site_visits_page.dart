import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/site_visit.dart';
import '../../models/lead.dart';
import '../../services/site_visits_service.dart';
import '../../utils/app_gradients.dart';

class MySiteVisitsPage extends StatefulWidget {
  final Employee employee;

  const MySiteVisitsPage({super.key, required this.employee});

  @override
  State<MySiteVisitsPage> createState() => _MySiteVisitsPageState();
}

class _MySiteVisitsPageState extends State<MySiteVisitsPage> {
  List<SiteVisit> _visits = [];
  bool _isLoading = false;
  String _filter = 'upcoming'; // upcoming, all, today

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  Future<void> _loadVisits() async {
    setState(() => _isLoading = true);
    try {
      print('🔄 Loading visits for employee ${widget.employee.staffid}...');
      print('🔄 Filter: $_filter');

      List<SiteVisit> visits;
      switch (_filter) {
        case 'today':
          visits = await SiteVisitsService.getTodayVisits(
            widget.employee.staffid,
          );
          break;
        case 'upcoming':
          visits = await SiteVisitsService.getUpcomingVisits(
            widget.employee.staffid,
          );
          break;
        default:
          visits = await SiteVisitsService.getEmployeeVisits(
            widget.employee.staffid,
          );
      }

      print('✅ Loaded ${visits.length} visits');
      if (visits.isNotEmpty) {
        print(
          '📋 First visit: ${visits[0].clientName} - ${visits[0].visitDate}',
        );
      }

      setState(() {
        _visits = visits;
      });
    } catch (e) {
      print('❌ Error loading visits: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading visits: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showAddVisitDialog() {
    final clientNameController = TextEditingController();
    final clientContactController = TextEditingController();
    final propertyController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (dialogContext) => LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 768;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                ),
                insetPadding: EdgeInsets.all(isMobile ? 12 : 24),
                title: Row(
                  children: [
                    Icon(
                      Icons.add_business,
                      color: Colors.blue[700],
                      size: isMobile ? 20 : 24,
                    ),
                    SizedBox(width: isMobile ? 8 : 12),
                    Expanded(
                      child: Text(
                        'Schedule Site Visit',
                        style: GoogleFonts.poppins(
                          fontSize: isMobile ? 18 : 20,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: isMobile ? double.infinity : 400,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: clientNameController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Client Name',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.person,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: clientContactController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Client Contact',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.phone,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: propertyController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Property Interested In',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.home,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 16,
                            vertical: isMobile ? 4 : 8,
                          ),
                          title: Text(
                            'Visit Date',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          subtitle: Text(
                            DateFormat('MMM dd, yyyy').format(selectedDate),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          trailing: Icon(
                            Icons.calendar_today,
                            color: Colors.blue[700],
                            size: isMobile ? 18 : 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey[300]!),
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setDialogState(() {
                                selectedDate = date;
                              });
                            }
                          },
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 16,
                            vertical: isMobile ? 4 : 8,
                          ),
                          title: Text(
                            'Visit Time',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          subtitle: Text(
                            selectedTime.format(context),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          trailing: Icon(
                            Icons.access_time,
                            color: Colors.blue[700],
                            size: isMobile ? 18 : 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey[300]!),
                          ),
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: selectedTime,
                            );
                            if (time != null) {
                              setDialogState(() {
                                selectedTime = time;
                              });
                            }
                          },
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: notesController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Notes (Optional)',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.note,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  if (isMobile)
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (clientNameController.text.isEmpty ||
                                  clientContactController.text.isEmpty ||
                                  propertyController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please fill all required fields',
                                    ),
                                  ),
                                );
                                return;
                              }

                              try {
                                final visitDateTime = DateTime(
                                  selectedDate.year,
                                  selectedDate.month,
                                  selectedDate.day,
                                  selectedTime.hour,
                                  selectedTime.minute,
                                );

                                await SiteVisitsService.createVisit(
                                  employeeId: widget.employee.staffid,
                                  clientName: clientNameController.text,
                                  clientContact: clientContactController.text,
                                  propertyInterested: propertyController.text,
                                  visitDate: visitDateTime,
                                  visitTime: selectedTime.format(context),
                                  notes: notesController.text.isEmpty
                                      ? null
                                      : notesController.text,
                                );

                                Navigator.pop(context);
                                _loadVisits();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      '✅ Site visit scheduled successfully!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')),
                                );
                              }
                            },
                            icon: const Icon(Icons.check, size: 18),
                            label: Text(
                              'Schedule Visit',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (clientNameController.text.isEmpty ||
                                clientContactController.text.isEmpty ||
                                propertyController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please fill all required fields',
                                  ),
                                ),
                              );
                              return;
                            }

                            try {
                              final visitDateTime = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                                selectedDate.day,
                                selectedTime.hour,
                                selectedTime.minute,
                              );

                              await SiteVisitsService.createVisit(
                                employeeId: widget.employee.staffid,
                                clientName: clientNameController.text,
                                clientContact: clientContactController.text,
                                propertyInterested: propertyController.text,
                                visitDate: visitDateTime,
                                visitTime: selectedTime.format(context),
                                notes: notesController.text.isEmpty
                                    ? null
                                    : notesController.text,
                              );

                              Navigator.pop(context);
                              _loadVisits();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    '✅ Site visit scheduled successfully!',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          },
                          icon: const Icon(Icons.check, size: 20),
                          label: const Text('Schedule Visit'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                ],
              );
            },
          );
        },
      ),
    ).then((_) {
      // Dispose controllers after dialog is fully closed
      clientNameController.dispose();
      clientContactController.dispose();
      propertyController.dispose();
      notesController.dispose();
    });
  }

  void _showEditVisitDialog(SiteVisit visit) {
    final clientNameController = TextEditingController(text: visit.clientName);
    final clientContactController = TextEditingController(
      text: visit.clientContact,
    );
    final propertyController = TextEditingController(
      text: visit.propertyInterested,
    );
    final notesController = TextEditingController(text: visit.notes ?? '');
    DateTime selectedDate = visit.visitDate;

    // Parse visitTime string to TimeOfDay
    TimeOfDay selectedTime = TimeOfDay.now();
    if (visit.visitTime != null && visit.visitTime!.isNotEmpty) {
      try {
        // Parse time string like "4:58 PM" or "16:58"
        final timeStr = visit.visitTime!;
        if (timeStr.contains('AM') || timeStr.contains('PM')) {
          // Format: "4:58 PM"
          final parts = timeStr
              .replaceAll(' AM', '')
              .replaceAll(' PM', '')
              .split(':');
          if (parts.length == 2) {
            int hour = int.parse(parts[0]);
            int minute = int.parse(parts[1]);
            if (timeStr.contains('PM') && hour != 12) hour += 12;
            if (timeStr.contains('AM') && hour == 12) hour = 0;
            selectedTime = TimeOfDay(hour: hour, minute: minute);
          }
        } else {
          // Format: "16:58"
          final parts = timeStr.split(':');
          if (parts.length == 2) {
            selectedTime = TimeOfDay(
              hour: int.parse(parts[0]),
              minute: int.parse(parts[1]),
            );
          }
        }
      } catch (e) {
        print('Error parsing time: $e');
        selectedTime = TimeOfDay.now();
      }
    }

    showDialog(
      context: context,
      builder: (dialogContext) => LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 768;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                ),
                insetPadding: EdgeInsets.all(isMobile ? 12 : 24),
                title: Row(
                  children: [
                    Icon(
                      Icons.edit,
                      color: Colors.blue[700],
                      size: isMobile ? 20 : 24,
                    ),
                    SizedBox(width: isMobile ? 8 : 12),
                    Expanded(
                      child: Text(
                        'Edit Site Visit',
                        style: GoogleFonts.poppins(
                          fontSize: isMobile ? 18 : 20,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: SizedBox(
                    width: isMobile ? double.infinity : 400,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: clientNameController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Client Name',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.person,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: clientContactController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Client Contact',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.phone,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: propertyController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Property Interested In',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.home,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 16,
                            vertical: isMobile ? 4 : 8,
                          ),
                          title: Text(
                            'Visit Date',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          subtitle: Text(
                            DateFormat('MMM dd, yyyy').format(selectedDate),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          trailing: Icon(
                            Icons.calendar_today,
                            color: Colors.blue[700],
                            size: isMobile ? 18 : 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey[300]!),
                          ),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setDialogState(() {
                                selectedDate = date;
                              });
                            }
                          },
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 8 : 16,
                            vertical: isMobile ? 4 : 8,
                          ),
                          title: Text(
                            'Visit Time',
                            style: GoogleFonts.inter(
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          subtitle: Text(
                            selectedTime.format(context),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: isMobile ? 13 : 14,
                            ),
                          ),
                          trailing: Icon(
                            Icons.access_time,
                            color: Colors.blue[700],
                            size: isMobile ? 18 : 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey[300]!),
                          ),
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: selectedTime,
                            );
                            if (time != null) {
                              setDialogState(() {
                                selectedTime = time;
                              });
                            }
                          },
                        ),
                        SizedBox(height: isMobile ? 12 : 16),
                        TextField(
                          controller: notesController,
                          style: GoogleFonts.inter(
                            fontSize: isMobile ? 13 : 14,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Notes (Optional)',
                            labelStyle: GoogleFonts.inter(
                              fontSize: isMobile ? 12 : 14,
                            ),
                            prefixIcon: Icon(
                              Icons.note,
                              size: isMobile ? 18 : 20,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 12 : 16,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  if (isMobile)
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (clientNameController.text.isEmpty ||
                                  clientContactController.text.isEmpty ||
                                  propertyController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please fill all required fields',
                                    ),
                                  ),
                                );
                                return;
                              }

                              try {
                                final visitDateTime = DateTime(
                                  selectedDate.year,
                                  selectedDate.month,
                                  selectedDate.day,
                                  selectedTime.hour,
                                  selectedTime.minute,
                                );

                                await SiteVisitsService.updateVisit(
                                  visitId: visit.id,
                                  clientName: clientNameController.text,
                                  clientContact: clientContactController.text,
                                  propertyInterested: propertyController.text,
                                  visitDate: visitDateTime,
                                  visitTime: selectedTime.format(context),
                                  notes: notesController.text.isEmpty
                                      ? null
                                      : notesController.text,
                                );

                                if (mounted) {
                                  Navigator.pop(context);
                                  _loadVisits();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '✅ Site visit updated successfully!',
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e')),
                                );
                              }
                            },
                            icon: const Icon(Icons.save, size: 18),
                            label: Text(
                              'Update Visit',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            if (clientNameController.text.isEmpty ||
                                clientContactController.text.isEmpty ||
                                propertyController.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please fill all required fields',
                                  ),
                                ),
                              );
                              return;
                            }

                            try {
                              final visitDateTime = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                                selectedDate.day,
                                selectedTime.hour,
                                selectedTime.minute,
                              );

                              await SiteVisitsService.updateVisit(
                                visitId: visit.id,
                                clientName: clientNameController.text,
                                clientContact: clientContactController.text,
                                propertyInterested: propertyController.text,
                                visitDate: visitDateTime,
                                visitTime: selectedTime.format(context),
                                notes: notesController.text.isEmpty
                                    ? null
                                    : notesController.text,
                              );

                              if (mounted) {
                                Navigator.pop(context);
                                _loadVisits();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      '✅ Site visit updated successfully!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          },
                          icon: const Icon(Icons.save, size: 20),
                          label: const Text('Update Visit'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                ],
              );
            },
          );
        },
      ),
    ).then((_) async {
      // Wait a bit to ensure dialog is fully dismissed before disposing controllers
      await Future.delayed(const Duration(milliseconds: 100));
      if (mounted) {
        try {
          clientNameController.dispose();
        } catch (e) {
          // Controller already disposed or still in use
        }
        try {
          clientContactController.dispose();
        } catch (e) {
          // Controller already disposed or still in use
        }
        try {
          propertyController.dispose();
        } catch (e) {
          // Controller already disposed or still in use
        }
        try {
          notesController.dispose();
        } catch (e) {
          // Controller already disposed or still in use
        }
      }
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
              _buildFilterChips(),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _visits.isEmpty
                    ? _buildEmptyState()
                    : _buildVisitsList(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddVisitDialog,
        icon: const Icon(Icons.add),
        label: Text('Schedule Visit', style: GoogleFonts.poppins()),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue[700],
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
                  'My Site Visits',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Manage upcoming client visits',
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
              '${_visits.length} Visits',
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

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          _buildFilterChip('Today', 'today'),
          const SizedBox(width: 8),
          _buildFilterChip('Upcoming', 'upcoming'),
          const SizedBox(width: 8),
          _buildFilterChip('All', 'all'),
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
            'No site visits scheduled',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to schedule a visit',
            style: GoogleFonts.inter(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _visits.length,
      itemBuilder: (context, index) => LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 768;
          return _buildVisitCard(_visits[index], isMobile);
        },
      ),
    );
  }

  Widget _buildVisitCard(SiteVisit visit, bool isMobile) {
    return Card(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
      ),
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 6 : 8),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.person,
                    color: Colors.blue[700],
                    size: isMobile ? 18 : 20,
                  ),
                ),
                SizedBox(width: isMobile ? 8 : 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.clientName,
                        style: GoogleFonts.poppins(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      Text(
                        visit.clientContact,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 12 : 14,
                          color: Colors.grey[600],
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                _buildStatusChip(visit.status, isMobile),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow(
              Icons.home,
              'Property',
              visit.propertyInterested,
              isMobile,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.calendar_today,
              'Date',
              visit.formattedDate,
              isMobile,
            ),
            if (visit.visitTime != null) ...[
              const SizedBox(height: 8),
              _buildInfoRow(
                Icons.access_time,
                'Time',
                visit.visitTime!,
                isMobile,
              ),
            ],
            if (visit.notes != null && visit.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildInfoRow(Icons.note, 'Notes', visit.notes!, isMobile),
            ],
            const SizedBox(height: 16),
            if (isMobile)
              // On mobile, use Wrap to allow buttons to flow to next line
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                runSpacing: 8,
                children: [
                  if (visit.status == 'scheduled') ...[
                    TextButton.icon(
                      onPressed: () => _showEditVisitDialog(visit),
                      icon: const Icon(Icons.edit, size: 16),
                      label: Text(
                        'Edit',
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _markAsCompleted(visit.id),
                      icon: const Icon(Icons.check_circle, size: 16),
                      label: Text(
                        'Complete',
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _markAsCancelled(visit.id),
                      icon: const Icon(Icons.cancel, size: 16),
                      label: Text(
                        'Cancel',
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                  TextButton.icon(
                    onPressed: () => _deleteVisit(visit.id),
                    icon: const Icon(Icons.delete, size: 16),
                    label: Text(
                      'Delete',
                      style: GoogleFonts.inter(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 0),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              )
            else
              // On desktop, use Row as before
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (visit.status == 'scheduled') ...[
                    TextButton.icon(
                      onPressed: () => _showEditVisitDialog(visit),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(foregroundColor: Colors.blue),
                    ),
                    TextButton.icon(
                      onPressed: () => _markAsCompleted(visit.id),
                      icon: const Icon(Icons.check_circle, size: 18),
                      label: const Text('Complete'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _markAsCancelled(visit.id),
                      icon: const Icon(Icons.cancel, size: 18),
                      label: const Text('Cancel'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                  ],
                  TextButton.icon(
                    onPressed: () => _deleteVisit(visit.id),
                    icon: const Icon(Icons.delete, size: 18),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(foregroundColor: Colors.grey),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    bool isMobile,
  ) {
    return Row(
      children: [
        Icon(icon, size: isMobile ? 16 : 18, color: Colors.grey[600]),
        SizedBox(width: isMobile ? 6 : 8),
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: isMobile ? 12 : 14,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(fontSize: isMobile ? 12 : 14),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status, bool isMobile) {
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
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 12,
        vertical: isMobile ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isMobile ? 12 : 14, color: color),
          SizedBox(width: isMobile ? 3 : 4),
          Text(
            status.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: isMobile ? 10 : 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markAsCompleted(String visitId) async {
    try {
      await SiteVisitsService.markAsCompleted(visitId);
      _loadVisits();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Visit marked as completed!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _markAsCancelled(String visitId) async {
    try {
      await SiteVisitsService.markAsCancelled(visitId);
      _loadVisits();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visit cancelled'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteVisit(String visitId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Visit?'),
        content: const Text('Are you sure you want to delete this site visit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await SiteVisitsService.deleteVisit(visitId);
        _loadVisits();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Visit deleted')));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
