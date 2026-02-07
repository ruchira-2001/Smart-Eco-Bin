import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/alert.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AlertDetailScreen extends StatefulWidget {
  final Alert alert;

  const AlertDetailScreen({super.key, required this.alert});

  @override
  State<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends State<AlertDetailScreen> {
  final ApiService _apiService = ApiService();
  final _resolveController = TextEditingController();
  bool _isLoading = false;
  late Alert _currentAlert;

  @override
  void initState() {
    super.initState();
    _currentAlert = widget.alert;
  }

  @override
  void dispose() {
    _resolveController.dispose();
    super.dispose();
  }

  Future<void> _handleAcknowledge() async {
    setState(() => _isLoading = true);
    
    final authService = Provider.of<AuthService>(context, listen: false);
    final techId = authService.currentTechnician?.id;
    
    if (techId == null) return;

    try {
      final result = await _apiService.acknowledgeAlert(
        alertId: _currentAlert.id,
        technicianId: techId,
      );
      
      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alert acknowledged'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); // Return true to refresh list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Failed'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleResolve() async {
    if (_resolveController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a resolution note')),
      );
      return;
    }

    setState(() => _isLoading = true);
    
    final authService = Provider.of<AuthService>(context, listen: false);
    final techId = authService.currentTechnician?.id;
    
    if (techId == null) return;

    try {
      final result = await _apiService.resolveAlert(
        alertId: _currentAlert.id,
        technicianId: techId,
        resolutionNote: _resolveController.text.trim(),
      );
      
      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alert resolved'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Failed'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showResolveDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resolve Alert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please describe how you resolved this issue:'),
            const SizedBox(height: 16),
            TextField(
              controller: _resolveController,
              decoration: const InputDecoration(
                hintText: 'Resolution notes...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _handleResolve();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color severityColor;
    IconData icon;
    
    switch (_currentAlert.severity) {
      case 'HIGH':
        severityColor = Colors.red;
        icon = Icons.warning;
        break;
      case 'MEDIUM':
        severityColor = Colors.orange;
        icon = Icons.info;
        break;
      default:
        severityColor = Colors.green;
        icon = Icons.check_circle;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alert Details'),
        backgroundColor: severityColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getStatusColor(_currentAlert.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _getStatusColor(_currentAlert.status)),
              ),
              child: Column(
                children: [
                  Text(
                    _currentAlert.status,
                    style: TextStyle(
                      color: _getStatusColor(_currentAlert.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Created: ${DateFormat('MMM d, yyyy HH:mm').format(_currentAlert.createdAt)}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Details
            Row(
              children: [
                Icon(icon, color: severityColor, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentAlert.alertType,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Severity: ${_currentAlert.severity}',
                        style: TextStyle(
                          color: severityColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            const Text(
              'Message:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _currentAlert.message,
              style: const TextStyle(fontSize: 16),
            ),
            
            const SizedBox(height: 32),
            
             // Resolution info if resolved
            if (_currentAlert.isResolved && _currentAlert.resolutionNote != null) ...[
              const Divider(),
              const SizedBox(height: 16),
              const Text(
                'Resolution Note:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_currentAlert.resolutionNote!),
                    const SizedBox(height: 8),
                    if (_currentAlert.resolvedAt != null)
                    Text(
                      'Resolved at: ${DateFormat('MMM d, HH:mm').format(_currentAlert.resolvedAt!)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],

            // Actions
            if (!_currentAlert.isResolved) ...[
              const Divider(),
              const SizedBox(height: 24),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_currentAlert.isNew)
                      ElevatedButton.icon(
                        onPressed: _handleAcknowledge,
                        icon: const Icon(Icons.check),
                        label: const Text('ACKNOWLEDGE'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    
                    const SizedBox(height: 16),
                    
                    if (_currentAlert.isAcknowledged)
                    ElevatedButton.icon(
                      onPressed: _showResolveDialog,
                      icon: const Icon(Icons.done_all),
                      label: const Text('MARK AS RESOLVED'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'NEW': return Colors.red;
      case 'ACKNOWLEDGED': return Colors.orange;
      case 'RESOLVED': return Colors.green;
      default: return Colors.grey;
    }
  }
}
