class SiteVisit {
  final String id;
  final int employeeId;
  final String clientName;
  final String clientContact;
  final String propertyInterested;
  final DateTime visitDate;
  final String? visitTime;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Optional: Employee details (from join)
  final String? employeeName;
  final String? employeeEmail;

  SiteVisit({
    required this.id,
    required this.employeeId,
    required this.clientName,
    required this.clientContact,
    required this.propertyInterested,
    required this.visitDate,
    this.visitTime,
    this.notes,
    this.status = 'scheduled',
    required this.createdAt,
    required this.updatedAt,
    this.employeeName,
    this.employeeEmail,
  });

  factory SiteVisit.fromJson(Map<String, dynamic> json) {
    return SiteVisit(
      id: json['id'] as String,
      employeeId: json['employee_id'] as int,
      clientName: json['client_name'] as String,
      clientContact: json['client_contact'] as String,
      propertyInterested: json['property_interested'] as String,
      visitDate: DateTime.parse(json['visit_date'] as String),
      visitTime: json['visit_time'] as String?,
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'scheduled',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      employeeName: json['employee_name'] as String?,
      employeeEmail: json['employee_email'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employee_id': employeeId,
      'client_name': clientName,
      'client_contact': clientContact,
      'property_interested': propertyInterested,
      'visit_date': visitDate.toIso8601String(),
      'visit_time': visitTime,
      'notes': notes,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  SiteVisit copyWith({
    String? id,
    int? employeeId,
    String? clientName,
    String? clientContact,
    String? propertyInterested,
    DateTime? visitDate,
    String? visitTime,
    String? notes,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? employeeName,
    String? employeeEmail,
  }) {
    return SiteVisit(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      clientName: clientName ?? this.clientName,
      clientContact: clientContact ?? this.clientContact,
      propertyInterested: propertyInterested ?? this.propertyInterested,
      visitDate: visitDate ?? this.visitDate,
      visitTime: visitTime ?? this.visitTime,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      employeeName: employeeName ?? this.employeeName,
      employeeEmail: employeeEmail ?? this.employeeEmail,
    );
  }

  // Helper methods
  bool get isUpcoming => visitDate.isAfter(DateTime.now());
  bool get isPast => visitDate.isBefore(DateTime.now());
  bool get isToday {
    final now = DateTime.now();
    return visitDate.year == now.year &&
        visitDate.month == now.month &&
        visitDate.day == now.day;
  }

  String get statusColor {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return '#4CAF50'; // Green
      case 'completed':
        return '#2196F3'; // Blue
      case 'cancelled':
        return '#F44336'; // Red
      case 'rescheduled':
        return '#FF9800'; // Orange
      default:
        return '#9E9E9E'; // Grey
    }
  }

  String get formattedDate {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[visitDate.month - 1]} ${visitDate.day}, ${visitDate.year}';
  }
}




