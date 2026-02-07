class Container {
  final int id;
  final String type; // GREEN, YELLOW, RED
  final String riskLevel;
  final double fillLevelPct;
  final double weightKg;
  final int particleCount;
  final String status; // NORMAL, NEARLY_FULL, FULL
  final DateTime lastUpdated;

  Container({
    required this.id,
    required this.type,
    required this.riskLevel,
    required this.fillLevelPct,
    required this.weightKg,
    required this.particleCount,
    required this.status,
    required this.lastUpdated,
  });

  factory Container.fromJson(Map<String, dynamic> json) {
    return Container(
      id: json['id'] as int,
      type: json['type'] as String,
      riskLevel: json['riskLevel'] as String,
      fillLevelPct: (json['fillLevelPct'] as num).toDouble(),
      weightKg: (json['weightKg'] as num).toDouble(),
      particleCount: json['particleCount'] as int,
      status: json['status'] as String,
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'riskLevel': riskLevel,
      'fillLevelPct': fillLevelPct,
      'weightKg': weightKg,
      'particleCount': particleCount,
      'status': status,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  /// Get status label for display
  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'FULL':
        return 'Full';
      case 'NEARLY_FULL':
        return 'Nearly Full';
      case 'NORMAL':
      default:
        return 'Normal';
    }
  }

  /// Get container name from type
  String get containerName {
    switch (type) {
      case 'GREEN':
        return 'Low Risk Waste';
      case 'YELLOW':
        return 'Medium Risk Waste';
      case 'RED':
        return 'Hazardous E-Waste';
      default:
        return type;
    }
  }

  /// Get color for container type
  String get containerColor {
    return type.toLowerCase();
  }

  /// Get air quality status based on particle count
  String get airQualityStatus {
    if (particleCount < 200) return 'Good';
    if (particleCount < 500) return 'Moderate';
    if (particleCount < 800) return 'Poor';
    return 'Hazardous';
  }
}
