class Lead {
  final int id;
  final String? name;
  final String? email;
  final String? phonenumber;
  final String? status;
  final String? assigned;
  final String? dateadded;
  final String? dateassigned; // When lead was assigned/reassigned
  String? lastcontact; // Made non-final to allow updates
  final String? company;
  final String? title;
  final String? description;
  final String? country;
  final String? city;
  final String? state;
  final String? address;
  final String? website;
  final double? leadValue;
  String? typology; // Made non-final to allow updates
  String?
  project; // Made non-final to allow updates - Project name for real estate leads
  final String? purpose; // Purpose of the lead
  String?
  source; // Made non-final to allow updates - Lead Source (Facebook, Housing, etc.)

  // Enriched fields from joins
  String? statusName;
  String? statusColor;
  String? staffName;
  String? staffEmail;
  String? staffCode;
  String? sentBackBy; // Who sent back this lead (for unassigned leads)
  String? reassignedDate; // When this lead was last reassigned
  bool isNewlyAssigned = false; // Computed field for UI

  Lead({
    required this.id,
    this.name,
    this.email,
    this.phonenumber,
    this.status,
    this.assigned,
    this.dateadded,
    this.dateassigned,
    this.lastcontact,
    this.company,
    this.title,
    this.description,
    this.country,
    this.city,
    this.state,
    this.address,
    this.website,
    this.leadValue,
    this.typology,
    this.project,
    this.purpose,
    this.source,
    this.statusName,
    this.statusColor,
    this.staffName,
    this.staffEmail,
    this.staffCode,
    this.sentBackBy,
    this.reassignedDate,
    this.isNewlyAssigned = false,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      phonenumber: json['phonenumber']?.toString(),
      status: json['status']?.toString(),
      assigned: json['assigned']?.toString(),
      dateadded: json['dateadded']?.toString(),
      dateassigned: json['dateassigned']?.toString(),
      lastcontact: json['lastcontact']?.toString(),
      company: json['company']?.toString(),
      title: json['title']?.toString(),
      description: json['description']?.toString(),
      country: json['country']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      address: json['address']?.toString(),
      website: json['website']?.toString(),
      leadValue: json['lead_value'] != null
          ? double.tryParse(json['lead_value'].toString())
          : null,
      typology: json['typology']?.toString(),
      project: json['project']?.toString(),
      purpose: json['purpose']?.toString(),
      source: json['source']?.toString(),
      statusName: json['statusName']?.toString(),
      statusColor: json['statusColor']?.toString(),
      staffName: json['staffName']?.toString(),
      staffEmail: json['staffEmail']?.toString(),
      staffCode: json['staffCode']?.toString(),
      sentBackBy: json['sentBackBy']?.toString(),
      reassignedDate: json['reassignedDate']?.toString(),
      isNewlyAssigned: json['isNewlyAssigned'] == true,
    );
  }

  Lead copyWith({
    int? id,
    String? name,
    String? email,
    String? phonenumber,
    String? status,
    String? assigned,
    String? dateadded,
    String? dateassigned,
    String? lastcontact,
    String? company,
    String? title,
    String? description,
    String? country,
    String? city,
    String? state,
    String? address,
    String? website,
    double? leadValue,
    String? typology,
    String? project,
    String? purpose,
    String? source,
    String? statusName,
    String? statusColor,
    String? staffName,
    String? staffEmail,
    String? staffCode,
    String? sentBackBy,
    String? reassignedDate,
    bool? isNewlyAssigned,
  }) {
    return Lead(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phonenumber: phonenumber ?? this.phonenumber,
      status: status ?? this.status,
      assigned: assigned ?? this.assigned,
      dateadded: dateadded ?? this.dateadded,
      dateassigned: dateassigned ?? this.dateassigned,
      lastcontact: lastcontact ?? this.lastcontact,
      company: company ?? this.company,
      title: title ?? this.title,
      description: description ?? this.description,
      country: country ?? this.country,
      city: city ?? this.city,
      state: state ?? this.state,
      address: address ?? this.address,
      website: website ?? this.website,
      leadValue: leadValue ?? this.leadValue,
      typology: typology ?? this.typology,
      project: project ?? this.project,
      purpose: purpose ?? this.purpose,
      source: source ?? this.source,
      statusName: statusName ?? this.statusName,
      statusColor: statusColor ?? this.statusColor,
      staffName: staffName ?? this.staffName,
      staffEmail: staffEmail ?? this.staffEmail,
      staffCode: staffCode ?? this.staffCode,
      sentBackBy: sentBackBy ?? this.sentBackBy,
      reassignedDate: reassignedDate ?? this.reassignedDate,
      isNewlyAssigned: isNewlyAssigned ?? this.isNewlyAssigned,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phonenumber': phonenumber,
      'status': status,
      'assigned': assigned,
      'dateadded': dateadded,
      'lastcontact': lastcontact,
      'company': company,
      'title': title,
      'description': description,
      'country': country,
      'city': city,
      'state': state,
      'address': address,
      'website': website,
      'lead_value': leadValue,
      'typology': typology,
      'project': project,
      'purpose': purpose,
      'source': source,
    };
  }
}

class Employee {
  final int staffid;
  final String? firstname;
  final String? lastname;
  final String? email;
  final String? phonenumber;
  final String? staffIdentifi; // This is the code
  final String? password; // For admin viewing only
  final int? active; // Account status: 1 = active, 0 = inactive

  Employee({
    required this.staffid,
    this.firstname,
    this.lastname,
    this.email,
    this.phonenumber,
    this.staffIdentifi,
    this.password,
    this.active,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      staffid: json['staffid'] is int
          ? json['staffid']
          : int.tryParse(json['staffid'].toString()) ?? 0,
      firstname: json['firstname']?.toString(),
      lastname: json['lastname']?.toString(),
      email: json['email']?.toString(),
      phonenumber: json['phonenumber']?.toString(),
      staffIdentifi: json['staff_identifi']?.toString(),
      password: json['password']?.toString(),
      active: json['active'] is int
          ? json['active']
          : int.tryParse(json['active']?.toString() ?? '1') ?? 1,
    );
  }

  String get fullName => '${firstname ?? ''} ${lastname ?? ''}'.trim();
  bool get isActive => active == 1;
}

class LeadStatus {
  final int id;
  final String? name;
  final String? color;
  final int? statusorder;

  LeadStatus({required this.id, this.name, this.color, this.statusorder});

  factory LeadStatus.fromJson(Map<String, dynamic> json) {
    return LeadStatus(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString(),
      color: json['color']?.toString(),
      statusorder: json['statusorder'] is int
          ? json['statusorder']
          : int.tryParse(json['statusorder']?.toString() ?? '0'),
    );
  }
}
