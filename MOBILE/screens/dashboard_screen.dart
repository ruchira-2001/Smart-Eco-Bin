import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../models/container.dart' as model;
import '../models/bin.dart';
import 'container_detail_screen.dart';
import 'alerts_screen.dart';
import 'complaints_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  
  // Pages for bottom navigation
  final List<Widget> _pages = [
    const DashboardHome(),
    const AlertsScreen(),
    const ComplaintsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.rule_outlined),
            selectedIcon: Icon(Icons.rule),
            label: 'Complaints',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class DashboardHome extends StatefulWidget {
  const DashboardHome({super.key});

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  final ApiService _apiService = ApiService();
  Timer? _timer;
  Bin? _binData;
  List<model.Container> _containers = [];
  bool _isLoading = true;
  String? _error;
  
  @override
  void initState() {
    super.initState();
    _fetchData();
    // Poll every 8 seconds
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _fetchData());
  }
  
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
  
  Future<void> _fetchData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final binId = authService.assignedBin?.binId;
    
    if (binId == null) {
      if (mounted) setState(() {
        _isLoading = false;
        _error = 'No bin assigned to this technician';
      });
      return;
    }
    
    try {
      final result = await _apiService.getBinStatus(binId);
      
      if (!mounted) return;
      
      if (result['success'] == true) {
        setState(() {
          _binData = Bin.fromJson(result['bin']);
          _containers = (result['containers'] as List)
              .map((data) => model.Container.fromJson(data))
              .toList();
          _isLoading = false;
          _error = null;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load data';
          if (_isLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Connection error: $e';
          if (_isLoading) _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_error != null && _binData == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() { _isLoading = true; });
                  _fetchData();
                }, 
                child: const Text('Retry')
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Eco-Bin'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Refreshing data...'), duration: Duration(milliseconds: 500)),
              );
              _fetchData();
            },
          ),
        ],
      ),
      backgroundColor: Colors.grey.shade100,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bin Status Card
              _buildBinStatusCard(),
              
              const SizedBox(height: 24),
              const Text(
                'Waste Containers',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              // Containers List
              if (_containers.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(child: Text('No containers data available')),
                  ),
                )
              else
                ..._containers.map((container) => _buildContainerCard(container)),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildBinStatusCard() {
    if (_binData == null) return const SizedBox.shrink();
    
    return Card(
      elevation: 4,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.location_on, color: Colors.green.shade700),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _binData!.location,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'ID: ${_binData!.binId}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _binData!.isOnline ? Colors.green.shade100 : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _binData!.isOnline ? Colors.green : Colors.red,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _binData!.isOnline ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _binData!.isOnline ? 'ONLINE' : 'OFFLINE',
                        style: TextStyle(
                          color: _binData!.isOnline ? Colors.green.shade800 : Colors.red.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildBinStat(
                  'Last Update', 
                  _binData!.lastPing != null 
                      ? DateFormat('HH:mm:ss').format(_binData!.lastPing!) 
                      : 'Never',
                  Icons.access_time,
                ),
                _buildBinStat(
                  'Containers', 
                  '${_containers.length}',
                  Icons.layers,
                ),
                _buildBinStat(
                  'Alerts', 
                  'Checking...', // Could be fetched separately
                  Icons.warning_amber,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildBinStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
  
  Widget _buildContainerCard(model.Container container) {
    Color baseColor;
    Color lightColor;
    
    switch (container.type) {
      case 'RED':
        baseColor = Colors.red;
        lightColor = Colors.red.shade50;
        break;
      case 'YELLOW':
        baseColor = Colors.amber.shade700;
        lightColor = Colors.amber.shade50;
        break;
      case 'GREEN':
      default:
        baseColor = Colors.green;
        lightColor = Colors.green.shade50;
        break;
    }
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ContainerDetailScreen(container: container),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: lightColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: baseColor.withOpacity(0.3), width: 2),
                    ),
                    child: Icon(Icons.delete_outline, color: baseColor),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          container.containerName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          container.riskLevel,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusChip(container.statusLabel, container.status),
                ],
              ),
              const SizedBox(height: 20),
              
              // Fill Level Bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Fill Level',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${container.fillLevelPct.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: container.fillLevelPct / 100,
                      backgroundColor: Colors.grey.shade200,
                      color: _getFillColor(container.fillLevelPct),
                      minHeight: 12,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Secondary Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSecondaryStat(
                    'Weight',
                    '${container.weightKg.toStringAsFixed(1)} kg',
                    Icons.scale_outlined,
                  ),
                  _buildSecondaryStat(
                    'Air Quality',
                    '${container.airQualityStatus} (${container.particleCount})',
                    Icons.air,
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey.shade400),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildSecondaryStat(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
            ),
            Text(
              value,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade800, fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildStatusChip(String label, String status) {
    Color bgColor;
    Color textColor;
    
    switch (status.toUpperCase()) {
      case 'FULL':
        bgColor = Colors.red;
        textColor = Colors.white;
        break;
      case 'NEARLY_FULL':
        bgColor = Colors.orange;
        textColor = Colors.white;
        break;
      default:
        bgColor = Colors.green.shade100;
        textColor = Colors.green.shade800;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  Color _getFillColor(double fill) {
    if (fill >= 90) return Colors.red;
    if (fill >= 70) return Colors.orange;
    return Colors.green;
  }
}
