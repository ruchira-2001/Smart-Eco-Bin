import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/technician.dart';
import '../models/bin.dart';
import '../models/container.dart' as model;
import '../models/alert.dart';
import '../models/complaint.dart';
import '../models/waste_item.dart';

class ApiService {
  // API Base URL
  // For Android Emulator: use 10.0.2.2 (localhost alias)
  // For Physical Device: use your computer's IP address (e.g., 192.168.1.5)
  static const String baseUrl = 'http://192.168.1.185/smart-eco-bin/api';
  
  // ========== AUTHENTICATION ==========
  
  /// Register a new technician
  Future<Map<String, dynamic>> register({
    required String technicianId,
    required String userName,
    required String email,
    required String password,
    required String specificationArea,
    required String binId,
  }) async {
    final url = Uri.parse('$baseUrl/register.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'technicianId': technicianId,
          'userName': userName,
          'email': email,
          'password': password,
          'specificationArea': specificationArea,
          'binId': binId,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  /// Login with email/technician ID and password
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/login.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identifier': identifier,
          'password': password,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  // ========== BIN & CONTAINER OPERATIONS ==========
  
  /// Get bin status with all containers
  Future<Map<String, dynamic>> getBinStatus(String binId) async {
    final url = Uri.parse('$baseUrl/bin_status.php?binId=$binId');
    
    try {
      final response = await http.get(url);
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  /// Get waste items for a specific container
  Future<Map<String, dynamic>> getWasteItems({
    required String binId,
    required String containerType,
    int limit = 10,
  }) async {
    final url = Uri.parse(
        '$baseUrl/waste_items.php?binId=$binId&containerType=$containerType&limit=$limit');
    
    try {
      final response = await http.get(url);
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  // ========== ALERT OPERATIONS ==========
  
  /// Get alerts for a bin
  Future<Map<String, dynamic>> getAlerts(String binId, {String? status}) async {
    String url = '$baseUrl/alerts.php?binId=$binId';
    if (status != null) {
      url += '&status=$status';
    }
    
    try {
      final response = await http.get(Uri.parse(url));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  /// Acknowledge an alert
  Future<Map<String, dynamic>> acknowledgeAlert({
    required int alertId,
    required int technicianId,
  }) async {
    final url = Uri.parse('$baseUrl/alerts.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'alertId': alertId,
          'action': 'acknowledge',
          'technicianId': technicianId,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  /// Resolve an alert
  Future<Map<String, dynamic>> resolveAlert({
    required int alertId,
    required int technicianId,
    String? resolutionNote,
  }) async {
    final url = Uri.parse('$baseUrl/alerts.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'alertId': alertId,
          'action': 'resolve',
          'technicianId': technicianId,
          'resolutionNote': resolutionNote ?? '',
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  // ========== COMPLAINT OPERATIONS ==========
  
  /// Get complaints for a bin
  Future<Map<String, dynamic>> getComplaints(String binId, {String? status}) async {
    String url = '$baseUrl/complaints.php?binId=$binId';
    if (status != null) {
      url += '&status=$status';
    }
    
    try {
      final response = await http.get(Uri.parse(url));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  
  /// Update complaint status
  Future<Map<String, dynamic>> updateComplaint({
    required int complaintId,
    required String status,
    int? technicianId,
    String? resolvedNote,
  }) async {
    final url = Uri.parse('$baseUrl/complaints.php');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'complaintId': complaintId,
          'status': status,
          if (technicianId != null) 'technicianId': technicianId,
          if (resolvedNote != null) 'resolvedNote': resolvedNote,
        }),
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
}
