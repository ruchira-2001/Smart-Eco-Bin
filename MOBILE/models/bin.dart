class Bin {
  final String binId;
  final String location;
  final bool isOnline;
  final DateTime? lastPing;

  Bin({
    required this.binId,
    required this.location,
    required this.isOnline,
    this.lastPing,
  });

  factory Bin.fromJson(Map<String, dynamic> json) {
    return Bin(
      binId: json['binId'] as String,
      location: json['location'] as String,
      isOnline: json['isOnline'] as bool,
      lastPing: json['lastPing'] != null 
          ? DateTime.parse(json['lastPing'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'binId': binId,
      'location': location,
      'isOnline': isOnline,
      'lastPing': lastPing?.toIso8601String(),
    };
  }
}
