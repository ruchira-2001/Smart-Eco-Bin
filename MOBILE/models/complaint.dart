class Complaint {
  final int id;
  final String binId;
  final String category;
  final String description;
  final String? contactInfo;
  final String status; // NEW, IN_PROGRESS, RESOLVED
  final DateTime submittedAt;
  final int? assignedTo;
  final String? resolvedNote;
  final DateTime? resolvedAt;

  Complaint({
    required this.id,
    required this.binId,
    required this.category,
    required this.description,
    this.contactInfo,
    required this.status,
    required this.submittedAt,
    this.assignedTo,
    this.resolvedNote,
    this.resolvedAt,
  });

  factory Complaint.fromJson(Map<String, dynamic> json) {
    return Complaint(
      id: json['id'] as int,
      binId: json['binId'] as String,
      category: json['category'] as String,
      description: json['description'] as String,
      contactInfo: json['contactInfo'] as String?,
      status: json['status'] as String,
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      assignedTo: json['assignedTo'] as int?,
      resolvedNote: json['resolvedNote'] as String?,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.parse(json['resolvedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'binId': binId,
      'category': category,
      'description': description,
      'contactInfo': contactInfo,
      'status': status,
      'submittedAt': submittedAt.toIso8601String(),
      'assignedTo': assignedTo,
      'resolvedNote': resolvedNote,
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  bool get isNew => status == 'NEW';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isResolved => status == 'RESOLVED';

  /// Get category label
  String get categoryLabel {
    switch (category) {
      case 'BIN_FULL':
        return 'Bin Full';
      case 'BIN_DAMAGED':
        return 'Bin Damaged';
      case 'ODOR':
        return 'Odor Issue';
      case 'HYGIENE':
        return 'Hygiene Concern';
      case 'OTHER':
      default:
        return 'Other';
    }
  }

  /// Get status color
  String get statusColor {
    switch (status) {
      case 'NEW':
        return 'red';
      case 'IN_PROGRESS':
        return 'orange';
      case 'RESOLVED':
        return 'green';
      default:
        return 'grey';
    }
  }
}
