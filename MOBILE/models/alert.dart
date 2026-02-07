class Alert {
  final int id;
  final String binId;
  final String? containerType;
  final String alertType;
  final String severity; // HIGH, MEDIUM, LOW
  final String message;
  final String status; // NEW, ACKNOWLEDGED, RESOLVED
  final DateTime createdAt;
  final int? acknowledgedBy;
  final DateTime? acknowledgedAt;
  final int? resolvedBy;
  final DateTime? resolvedAt;
  final String? resolutionNote;

  Alert({
    required this.id,
    required this.binId,
    this.containerType,
    required this.alertType,
    required this.severity,
    required this.message,
    required this.status,
    required this.createdAt,
    this.acknowledgedBy,
    this.acknowledgedAt,
    this.resolvedBy,
    this.resolvedAt,
    this.resolutionNote,
  });

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'] as int,
      binId: json['binId'] as String,
      containerType: json['containerType'] as String?,
      alertType: json['alertType'] as String,
      severity: json['severity'] as String,
      message: json['message'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      acknowledgedBy: json['acknowledgedBy'] as int?,
      acknowledgedAt: json['acknowledgedAt'] != null
          ? DateTime.parse(json['acknowledgedAt'] as String)
          : null,
      resolvedBy: json['resolvedBy'] as int?,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.parse(json['resolvedAt'] as String)
          : null,
      resolutionNote: json['resolutionNote'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'binId': binId,
      'containerType': containerType,
      'alertType': alertType,
      'severity': severity,
      'message': message,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'acknowledgedBy': acknowledgedBy,
      'acknowledgedAt': acknowledgedAt?.toIso8601String(),
      'resolvedBy': resolvedBy,
      'resolvedAt': resolvedAt?.toIso8601String(),
      'resolutionNote': resolutionNote,
    };
  }

  bool get isNew => status == 'NEW';
  bool get isAcknowledged => status == 'ACKNOWLEDGED';
  bool get isResolved => status == 'RESOLVED';

  /// Get severity color
  String get severityColor {
    switch (severity.toUpperCase()) {
      case 'HIGH':
        return 'red';
      case 'MEDIUM':
        return 'orange';
      case 'LOW':
      default:
        return 'green';
    }
  }
}
