import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/container.dart' as model;
import '../models/waste_item.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class ContainerDetailScreen extends StatefulWidget {
  final model.Container container;

  const ContainerDetailScreen({super.key, required this.container});

  @override
  State<ContainerDetailScreen> createState() => _ContainerDetailScreenState();
}

class _ContainerDetailScreenState extends State<ContainerDetailScreen> {
  final ApiService _apiService = ApiService();
  List<WasteItem> _wasteItems = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchWasteItems();
  }

  Future<void> _fetchWasteItems() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final binId = authService.assignedBin?.binId;

    if (binId == null) {
      setState(() {
        _isLoading = false;
        _error = 'Bin ID not found';
      });
      return;
    }

    try {
      final result = await _apiService.getWasteItems(
        binId: binId,
        containerType: widget.container.type,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _wasteItems = (result['items'] as List)
              .map((data) => WasteItem.fromJson(data))
              .toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load waste items';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error loading items: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Color themeColor;
    switch (widget.container.type) {
      case 'RED':
        themeColor = Colors.red;
        break;
      case 'YELLOW':
        themeColor = Colors.amber.shade700;
        break;
      case 'GREEN':
      default:
        themeColor = Colors.green;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.container.containerName),
        backgroundColor: themeColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildStatRow(
                      'Fill Level', 
                      '${widget.container.fillLevelPct.toStringAsFixed(1)}%',
                      Icons.water_drop,
                      themeColor,
                    ),
                    const Divider(height: 24),
                    _buildStatRow(
                      'Current Weight', 
                      '${widget.container.weightKg.toStringAsFixed(2)} kg',
                      Icons.scale,
                      themeColor,
                    ),
                    const Divider(height: 24),
                    _buildStatRow(
                      'Air Quality (Particles)', 
                      '${widget.container.airQualityStatus} (${widget.container.particleCount})',
                      Icons.air,
                      themeColor,
                    ),
                    const Divider(height: 24),
                    _buildStatRow(
                      'Risk Level', 
                      widget.container.riskLevel,
                      Icons.warning_amber,
                      themeColor,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            Text(
              'Recent Detected Items',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 16),
            
            // Items List
            if (_isLoading)
              const Center(child: Padding(
                padding: EdgeInsets.all(32.0),
                child: CircularProgressIndicator(),
              ))
            else if (_error != null)
              Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
            else if (_wasteItems.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(
                    child: Text('No recent items detected'),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _wasteItems.length,
                itemBuilder: (context, index) {
                  final item = _wasteItems[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.getHazardIcon(),
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                      title: Text(
                        item.itemName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text('${item.category} • ${DateFormat('MMM d, HH:mm').format(item.detectedAt)}'),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getHazardColor(item.hazardsProbability).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: _getHazardColor(item.hazardsProbability), width: 0.5),
                            ),
                            child: Text(
                              '${item.hazardsProbability} HAZARD',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _getHazardColor(item.hazardsProbability),
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: item.classificationConfidence != null
                          ? CircularProgressIndicator(
                              value: item.classificationConfidence,
                              backgroundColor: Colors.grey.shade200,
                              color: themeColor,
                            )
                          : null,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getHazardColor(String probability) {
    switch (probability.toUpperCase()) {
      case 'HIGH': return Colors.red;
      case 'MEDIUM': return Colors.orange;
      case 'LOW': 
      default: return Colors.green;
    }
  }
}
