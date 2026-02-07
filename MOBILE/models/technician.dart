class Technician {
  final int id;
  final String technicianId;
  final String fullName;
  final String email;
  final String specificationArea;
  final String? assignedBinId;

  Technician({
    required this.id,
    required this.technicianId,
    required this.fullName,
    required this.email,
    required this.specificationArea,
    this.assignedBinId,
  });

  factory Technician.fromJson(Map<String, dynamic> json) {
    return Technician(
      id: json['id'] as int,
      technicianId: json['technicianId'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      specificationArea: json['specificationArea'] as String,
      assignedBinId: json['assignedBinId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'technicianId': technicianId,
      'fullName': fullName,
      'email': email,
      'specificationArea': specificationArea,
      'assignedBinId': assignedBinId,
    };
  }
}
