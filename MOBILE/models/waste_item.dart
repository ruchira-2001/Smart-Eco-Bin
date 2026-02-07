class WasteItem {
  final int id;
  final String itemName;
  final String category;
  final String hazardsProbability; // 'LOW', 'MEDIUM', 'HIGH'
  final double? classificationConfidence;
  final DateTime detectedAt;

  WasteItem({
    required this.id,
    required this.itemName,
    required this.category,
    required this.hazardsProbability,
    this.classificationConfidence,
    required this.detectedAt,
  });

  factory WasteItem.fromJson(Map<String, dynamic> json) {
    return WasteItem(
      id: json['id'] as int,
      itemName: json['itemName'] as String,
      category: json['category'] as String,
      hazardsProbability: json['hazardsProbability'] as String,
      classificationConfidence: json['classificationConfidence'] != null
          ? (json['classificationConfidence'] as num).toDouble()
          : null,
      detectedAt: DateTime.parse(json['detectedAt'] as String),
    );
  }

  /// Get color based on hazard probability
  String getHazardColor() {
    switch (hazardsProbability.toUpperCase()) {
      case 'HIGH':
        return 'red';
      case 'MEDIUM':
        return 'orange';
      case 'LOW':
      default:
        return 'green';
    }
  }
  
  /// Get icon based on hazard probability
  String getHazardIcon() {
    switch (hazardsProbability.toUpperCase()) {
      case 'HIGH':
        return '🔴';
      case 'MEDIUM':
        return '🟡';
      case 'LOW':
      default:
        return '🟢';
    }
  }
}
