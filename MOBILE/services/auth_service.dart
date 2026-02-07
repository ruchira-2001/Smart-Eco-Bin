import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/technician.dart';
import '../models/bin.dart';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  Technician? _currentTechnician;
  Bin? _assignedBin;
  bool _isLoading = false;
  String? _errorMessage;

  Technician? get currentTechnician => _currentTechnician;
  Bin? get assignedBin => _assignedBin;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentTechnician != null;

  /// Initialize - Check for saved session
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final technicianJson = prefs.getString('technician');
    final binJson = prefs.getString('bin');

    if (technicianJson != null && binJson != null) {
      try {
        _currentTechnician = Technician.fromJson(jsonDecode(technicianJson));
        _assignedBin = Bin.fromJson(jsonDecode(binJson));
        notifyListeners();
      } catch (e) {
        // Invalid saved data, clear it
        await logout();
      }
    }
  }

  /// Register new technician
  Future<bool> register({
    required String technicianId,
    required String userName,
    required String email,
    required String password,
    required String specificationArea,
    required String binId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.register(
        technicianId: technicianId,
        userName: userName,
        email: email,
        password: password,
        specificationArea: specificationArea,
        binId: binId,
      );

      if (response['success'] == true) {
        // Registration succeeded, now login
        final loginSuccess = await login(
          identifier: email,
          password: password,
        );
        
        _isLoading = false;
        notifyListeners();
        return loginSuccess;
      } else {
        _errorMessage = response['message'] ?? 'Registration failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login with email/technician ID and password
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.login(
        identifier: identifier,
        password: password,
      );

      if (response['success'] == true) {
        _currentTechnician = Technician.fromJson(response['technician']);
        _assignedBin = Bin.fromJson(response['bin']);

        // Save session
        await _saveSession();

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response['message'] ?? 'Login failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout and clear session
  Future<void> logout() async {
    _currentTechnician = null;
    _assignedBin = null;
    _errorMessage = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('technician');
    await prefs.remove('bin');

    notifyListeners();
  }

  /// Save session to SharedPreferences
  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    
    if (_currentTechnician != null) {
      await prefs.setString(
        'technician',
        jsonEncode(_currentTechnician!.toJson()),
      );
    }
    
    if (_assignedBin != null) {
      await prefs.setString(
        'bin',
        jsonEncode(_assignedBin!.toJson()),
      );
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
