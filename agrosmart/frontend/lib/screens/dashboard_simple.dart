import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/api_service.dart';
import '../utils/websocket_service.dart';
import '../models/farmer_model.dart';
import '../models/crop_model.dart';
import '../models/irrigation_model.dart';
import '../models/alert_model.dart';
import '../models/water_management_model.dart';
import '../models/zone_sensor_model.dart';
import '../theme/app_theme.dart';
import 'chatbot_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isRefreshing = false;

  final ApiService _apiService = ApiService();
  final WebSocketService _webSocketService = WebSocketService();

  bool _backendConnected = false;
  String _backendStatus = 'Checking connection...';
  Map<String, dynamic>? _backendInfo;

  // Dashboard data
  List<CropModel> _crops = [];
  List<IrrigationPodModel> _irrigationPods = [];
  List<AlertModel> _alerts = [];
  List<WaterTankModel> _waterTanks = [];
  List<RainwaterHarvestingModel> _rainwaterSystems = [];
  FarmerModel? _currentFarmer;

  // Zone-based IoT data
  List<ZoneSensorData> _zoneSensorData = [];
  List<ZoneValveControl> _zoneValves = [];
  List<ArduinoNodeStatus> _nodeStatus = [];
  GatewayStatus? _gatewayStatus;

  // Mock farmer ID - in a real app, this would come from login
  final String _farmerId = "674a8f2e1234567890abcdef";

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    _animationController.forward();

    // Test backend connection
    _checkBackendConnection();
  }

  Future<void> _checkBackendConnection() async {
    try {
      final backendInfo = await _apiService.getBackendInfo();
      final healthCheck = await _apiService.healthCheck();

      setState(() {
        _backendConnected = true;
        _backendStatus = 'Connected to Agrosmart Backend';
        _backendInfo = {
          ...backendInfo,
          ...healthCheck,
        };
      });

      // Connect to WebSocket for real-time updates
      await _webSocketService.connect();

      print('✅ Backend connected successfully');
      print('Backend info: $backendInfo');
    } catch (e) {
      setState(() {
        _backendConnected = false;
        _backendStatus = 'Using Demo Mode - Backend offline';
      });

      print('⚠️ Backend connection failed, using demo mode: $e');
    }

    // Always load dashboard data (real or fake)
    await _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      // Try to load real data first
      if (_backendConnected) {
        // Load farmer profile
        final farmerData = await _apiService.getFarmerProfile(_farmerId);
        _currentFarmer = FarmerModel.fromJson(farmerData);

        // Load crops
        final cropsData = await _apiService.getCrops();
        _crops = cropsData.map((crop) => CropModel.fromJson(crop)).toList();

        // Load irrigation pods
        final podsData = await _apiService.getIrrigationPods();
        _irrigationPods =
            podsData.map((pod) => IrrigationPodModel.fromJson(pod)).toList();

        // Load alerts
        final alertsData = await _apiService.getAlerts();
        _alerts =
            alertsData.map((alert) => AlertModel.fromJson(alert)).toList();

        // Load water tanks
        final tanksData = await _apiService.getWaterTanks(farmerId: _farmerId);
        _waterTanks =
            tanksData.map((tank) => WaterTankModel.fromJson(tank)).toList();

        // Load rainwater harvesting systems
        final rainwaterData = await _apiService.getRainwaterHarvestingSystems(
            farmerId: _farmerId);
        _rainwaterSystems = rainwaterData
            .map((system) => RainwaterHarvestingModel.fromJson(system))
            .toList();

        // Load zone-based IoT data
        final zoneData =
            await _apiService.getZoneSensorData(farmerId: _farmerId);
        _zoneSensorData =
            zoneData.map((zone) => ZoneSensorData.fromJson(zone)).toList();

        // Load zone valve controls
        final valveData =
            await _apiService.getZoneValveStatus(farmerId: _farmerId);
        _zoneValves =
            valveData.map((valve) => ZoneValveControl.fromJson(valve)).toList();

        // Load Arduino node status
        final nodeData = await _apiService.getNodeStatus(farmerId: _farmerId);
        _nodeStatus =
            nodeData.map((node) => ArduinoNodeStatus.fromJson(node)).toList();

        // Load gateway status
        final gatewayData = await _apiService.getGatewayStatus();
        _gatewayStatus = GatewayStatus.fromJson(gatewayData);

        print('✅ Dashboard data loaded successfully from backend');
      } else {
        // Use fake data for demo when backend is not available
        _loadFakeData();
        print('📊 Using fake demo data - backend not available');
      }

      setState(() {});

      print(
          'Crops: ${_crops.length}, Pods: ${_irrigationPods.length}, Alerts: ${_alerts.length}');
      print(
          'Water Tanks: ${_waterTanks.length}, Rainwater Systems: ${_rainwaterSystems.length}');
      print(
          'Zone Sensors: ${_zoneSensorData.length}, Valves: ${_zoneValves.length}, Nodes: ${_nodeStatus.length}');
    } catch (e) {
      print('❌ Failed to load real data, falling back to demo data: $e');
      _loadFakeData();
      setState(() {});
    }
  }

  void _loadFakeData() {
    // Create fake farmer profile
    _currentFarmer = FarmerModel.fromJson({
      '_id': _farmerId,
      'first_name': 'Raj',
      'last_name': 'Kumar',
      'username': 'raj_farmer',
      'contact_info': {
        'phone': '9876543210',
        'email': 'raj.kumar@example.com',
        'address': 'Village Khandwa, Tehsil Khandwa',
        'district': 'Khandwa',
        'state': 'Madhya Pradesh',
        'pincode': '450001'
      },
      'farm_details': {
        'farm_name': 'Kumar Farms',
        'total_area_hectares': 5.0,
        'soil_type': 'loamy',
        'water_source': ['bore well', 'canal'],
        'location': {'lat': 21.8245, 'lng': 76.3711}
      },
      'is_active': true,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String()
    });

    // Create fake crops
    _crops = [
      CropModel.fromJson({
        '_id': 'crop_001',
        'name': 'Onion',
        'variety': 'Red Onion',
        'farmer_id': _farmerId,
        'plot_id': 'ZONE_O1',
        'location': {'lat': 21.8245, 'lng': 76.3711},
        'area_hectares': 2.0,
        'planting_date': '2024-09-01T06:00:00Z',
        'expected_harvest_date': '2025-01-10T06:00:00Z',
        'pod_id': 'IOT_POD_O1',
        'is_active': true,
        'growth_stage': 'vegetative',
        'health_status': 'healthy',
        'notes': 'Growing well with drip irrigation'
      }),
      CropModel.fromJson({
        '_id': 'crop_002',
        'name': 'Tomato',
        'variety': 'Cherry Tomato',
        'farmer_id': _farmerId,
        'plot_id': 'ZONE_T1',
        'location': {'lat': 21.8250, 'lng': 76.3715},
        'area_hectares': 1.5,
        'planting_date': '2024-08-15T06:00:00Z',
        'expected_harvest_date': '2024-12-15T06:00:00Z',
        'pod_id': 'IOT_POD_T1',
        'is_active': true,
        'growth_stage': 'flowering',
        'health_status': 'healthy',
        'notes': 'Good flowering stage'
      }),
    ];

    // Create fake zone sensor data (ESP32 data)
    _zoneSensorData = [
      ZoneSensorData.fromJson({
        '_id': 'zone_001',
        'zone_id': 1,
        'zone_name': 'Onion Field Zone 1',
        'farmer_id': _farmerId,
        'crop_type': 'Onion',
        'area_hectares': 2.0,
        'location': {'lat': 21.8245, 'lng': 76.3711},
        'pod_id': 'ESP32_ZONE_1',
        'is_active': true,
        'current_temperature': 26.2,
        'current_humidity': 61.0,
        'current_soil_moisture': 65.5, // converted from analog 1271
        'current_water_level': 82.3,
        'rain_detected': false,
        'valve_status': 'closed',
        'last_updated': DateTime.now().toIso8601String(),
        'sensor_readings': [
          {
            'timestamp': DateTime.now()
                .subtract(Duration(minutes: 10))
                .toIso8601String(),
            'temperature': 25.8,
            'humidity': 60.5,
            'soil_moisture': 64.2,
            'water_level': 81.8,
            'rain_detected': false
          },
          {
            'timestamp': DateTime.now()
                .subtract(Duration(minutes: 20))
                .toIso8601String(),
            'temperature': 25.4,
            'humidity': 63.0,
            'soil_moisture': 66.1,
            'water_level': 80.5,
            'rain_detected': false
          }
        ]
      }),
      ZoneSensorData.fromJson({
        '_id': 'zone_002',
        'zone_id': 2,
        'zone_name': 'Tomato Field Zone 2',
        'farmer_id': _farmerId,
        'crop_type': 'Tomato',
        'area_hectares': 1.5,
        'location': {'lat': 21.8250, 'lng': 76.3715},
        'pod_id': 'ESP32_ZONE_2',
        'is_active': true,
        'current_temperature': 24.8,
        'current_humidity': 58.2,
        'current_soil_moisture': 72.1,
        'current_water_level': 75.6,
        'rain_detected': false,
        'valve_status': 'open',
        'last_updated':
            DateTime.now().subtract(Duration(minutes: 2)).toIso8601String(),
        'sensor_readings': []
      })
    ];

    // Create fake alerts
    _alerts = [
      AlertModel.fromJson({
        '_id': 'alert_001',
        'farmer_id': _farmerId,
        'zone_id': 1,
        'type': 'soil_moisture',
        'severity': 'medium',
        'title': 'Soil Moisture Alert',
        'message': 'Soil moisture in Onion Zone 1 is getting low (65.5%)',
        'status': 'active',
        'created_at':
            DateTime.now().subtract(Duration(minutes: 15)).toIso8601String(),
        'acknowledged': false
      }),
      AlertModel.fromJson({
        '_id': 'alert_002',
        'farmer_id': _farmerId,
        'zone_id': 2,
        'type': 'irrigation',
        'severity': 'low',
        'title': 'Irrigation Status',
        'message': 'Irrigation active in Tomato Zone 2',
        'status': 'active',
        'created_at':
            DateTime.now().subtract(Duration(minutes: 5)).toIso8601String(),
        'acknowledged': false
      })
    ];

    // Create fake water tanks
    _waterTanks = [
      WaterTankModel.fromJson({
        '_id': 'tank_001',
        'farmer_id': _farmerId,
        'tank_name': 'Main Water Tank',
        'capacity_liters': 5000,
        'current_level_liters': 4115, // 82.3%
        'current_level_percentage': 82.3,
        'location': {'lat': 21.8240, 'lng': 76.3705},
        'sensor_id': 'WATER_SENSOR_001',
        'is_active': true,
        'last_updated': DateTime.now().toIso8601String()
      }),
      WaterTankModel.fromJson({
        '_id': 'tank_002',
        'farmer_id': _farmerId,
        'tank_name': 'Backup Tank',
        'capacity_liters': 2000,
        'current_level_liters': 1512, // 75.6%
        'current_level_percentage': 75.6,
        'location': {'lat': 21.8255, 'lng': 76.3720},
        'sensor_id': 'WATER_SENSOR_002',
        'is_active': true,
        'last_updated':
            DateTime.now().subtract(Duration(minutes: 3)).toIso8601String()
      })
    ];

    // Create fake irrigation pods
    _irrigationPods = [
      IrrigationPodModel.fromJson({
        '_id': 'pod_001',
        'pod_id': 'ESP32_ZONE_1',
        'farmer_id': _farmerId,
        'zone_id': 1,
        'pod_name': 'Onion Zone Controller',
        'location': {'lat': 21.8245, 'lng': 76.3711},
        'is_active': true,
        'valve_count': 4,
        'current_status': 'idle',
        'last_irrigation':
            DateTime.now().subtract(Duration(hours: 6)).toIso8601String(),
        'next_scheduled':
            DateTime.now().add(Duration(hours: 6)).toIso8601String(),
        'water_flow_rate': 0.0,
        'total_water_used_today': 245.5,
        'connectivity_status': 'online',
        'battery_level': 87,
        'signal_strength': -45
      }),
      IrrigationPodModel.fromJson({
        '_id': 'pod_002',
        'pod_id': 'ESP32_ZONE_2',
        'farmer_id': _farmerId,
        'zone_id': 2,
        'pod_name': 'Tomato Zone Controller',
        'location': {'lat': 21.8250, 'lng': 76.3715},
        'is_active': true,
        'valve_count': 6,
        'current_status': 'irrigating',
        'last_irrigation':
            DateTime.now().subtract(Duration(minutes: 15)).toIso8601String(),
        'next_scheduled':
            DateTime.now().add(Duration(hours: 8)).toIso8601String(),
        'water_flow_rate': 12.5,
        'total_water_used_today': 180.2,
        'connectivity_status': 'online',
        'battery_level': 92,
        'signal_strength': -38
      })
    ];

    // Create fake valve controls
    _zoneValves = [
      ZoneValveControl.fromJson({
        '_id': 'valve_001',
        'zone_id': 1,
        'valve_id': 'V001',
        'valve_name': 'Onion Field Main Valve',
        'status': 'closed',
        'last_operated':
            DateTime.now().subtract(Duration(hours: 6)).toIso8601String(),
        'operation_duration_minutes': 30,
        'flow_rate_lpm': 0.0,
        'is_manual_override': false
      }),
      ZoneValveControl.fromJson({
        '_id': 'valve_002',
        'zone_id': 2,
        'valve_id': 'V002',
        'valve_name': 'Tomato Field Main Valve',
        'status': 'open',
        'last_operated':
            DateTime.now().subtract(Duration(minutes: 15)).toIso8601String(),
        'operation_duration_minutes': 45,
        'flow_rate_lpm': 12.5,
        'is_manual_override': false
      })
    ];

    // Create fake node status
    _nodeStatus = [
      ArduinoNodeStatus.fromJson({
        '_id': 'node_001',
        'node_id': 'ESP32_ZONE_1',
        'farmer_id': _farmerId,
        'zone_id': 1,
        'node_name': 'ESP32 Sensor Node Zone 1',
        'hardware_type': 'ESP32',
        'firmware_version': '1.2.3',
        'status': 'online',
        'last_heartbeat':
            DateTime.now().subtract(Duration(seconds: 30)).toIso8601String(),
        'uptime_hours': 168.5,
        'wifi_signal_strength': -45,
        'battery_voltage': 3.7,
        'memory_usage_percent': 45,
        'sensors_connected': [
          'DHT22',
          'Soil Moisture',
          'Rain Sensor',
          'Water Level'
        ],
        'last_reboot':
            DateTime.now().subtract(Duration(days: 7)).toIso8601String()
      }),
      ArduinoNodeStatus.fromJson({
        '_id': 'node_002',
        'node_id': 'ESP32_ZONE_2',
        'farmer_id': _farmerId,
        'zone_id': 2,
        'node_name': 'ESP32 Sensor Node Zone 2',
        'hardware_type': 'ESP32',
        'firmware_version': '1.2.3',
        'status': 'online',
        'last_heartbeat':
            DateTime.now().subtract(Duration(minutes: 1)).toIso8601String(),
        'uptime_hours': 72.2,
        'wifi_signal_strength': -38,
        'battery_voltage': 3.8,
        'memory_usage_percent': 52,
        'sensors_connected': [
          'DHT22',
          'Soil Moisture',
          'Rain Sensor',
          'Water Level'
        ],
        'last_reboot':
            DateTime.now().subtract(Duration(days: 3)).toIso8601String()
      })
    ];

    // Create fake gateway status
    _gatewayStatus = GatewayStatus.fromJson({
      '_id': 'gateway_001',
      'gateway_id': 'MAIN_GATEWAY',
      'status': 'online',
      'connected_nodes': 2,
      'total_nodes': 2,
      'uptime_hours': 240.8,
      'last_updated': DateTime.now().toIso8601String(),
      'network_status': 'connected',
      'data_transmission_rate': 98.5
    });

    print('📊 Fake demo data loaded successfully!');
    print('🌱 2 Crops, 2 Zones, 2 Alerts, 2 Water Tanks');
    print('🔧 2 ESP32 Nodes Online, Gateway Active');
  }

  void _showBackendInfo() {
    if (_backendInfo?.isNotEmpty == true) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Backend Information'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: _backendInfo!.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('${entry.key}: ${entry.value}'),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _webSocketService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.veryLightGray,
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _fadeAnimation.value,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: CustomScrollView(
                    slivers: [
                      _buildAppBar(context),
                      SliverPadding(
                        padding: const EdgeInsets.all(20.0),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildWelcomeSection(),
                            const SizedBox(height: 24),
                            _buildIconTestSection(),
                            const SizedBox(height: 24),
                            _buildStatsOverview(),
                            const SizedBox(height: 24),
                            _buildIrrigationControls(),
                            const SizedBox(height: 24),
                            _buildWaterManagement(),
                            const SizedBox(height: 24),
                            _buildRainwaterHarvesting(),
                            const SizedBox(height: 24),
                            _buildWeatherWidget(),
                            const SizedBox(height: 24),
                            _buildQuickActions(),
                            const SizedBox(height: 24),
                            _buildRecentActivity(),
                            const SizedBox(
                                height: 80), // Extra space for floating button
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          _buildFloatingAIAssistant(),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 100.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: AppTheme.pureWhite,
      foregroundColor: AppTheme.darkSlate,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: AppTheme.darkSlate,
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        background: Container(
          decoration: const BoxDecoration(
            color: AppTheme.pureWhite,
            border: Border(
              bottom: BorderSide(
                color: AppTheme.lightGray,
                width: 1,
              ),
            ),
          ),
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => _showNotifications(),
            style: IconButton.styleFrom(
              foregroundColor: AppTheme.slateGray,
              backgroundColor: AppTheme.lightGray.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: 16),
          child: IconButton(
            icon: _isRefreshing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppTheme.mediumBlue),
                    ),
                  )
                : const Icon(Icons.refresh),
            onPressed: _isRefreshing ? null : _refreshData,
            style: IconButton.styleFrom(
              foregroundColor: AppTheme.slateGray,
              backgroundColor: AppTheme.lightGray.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeatherWidget() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.lightGray,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkSlate.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Weather',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkSlate,
                      ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.mediumBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.wb_sunny,
                    color: AppTheme.mediumBlue,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '28',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkSlate,
                      ),
                ),
                Text(
                  '°C',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppTheme.slateGray,
                      ),
                ),
                const Spacer(),
                Text(
                  'Partly Cloudy',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.slateGray,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildWeatherStat(Icons.water_drop, '65%', 'Humidity'),
                const SizedBox(width: 24),
                _buildWeatherStat(Icons.air, '12 km/h', 'Wind'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherStat(IconData icon, String value, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppTheme.slateGray.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            color: AppTheme.darkSlate,
            size: 20,
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkSlate,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.slateGray,
                  ),
            ),
          ],
        ),
      ],
    );
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Recent Notifications',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: Icon(Icons.info, color: Colors.blue),
              title: Text('System Update Available'),
              subtitle: Text('2 minutes ago'),
            ),
            ListTile(
              leading: Icon(Icons.warning, color: Colors.orange),
              title: Text('Low Soil Moisture Detected'),
              subtitle: Text('15 minutes ago'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshData() async {
    setState(() => _isRefreshing = true);
    HapticFeedback.lightImpact();

    // Simulate data refresh
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() => _isRefreshing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Dashboard updated successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Widget _buildWelcomeSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.lightGray,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkSlate.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.person_outline,
                color: AppTheme.primaryBlue,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, John',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkSlate,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Monitor and manage your farm operations',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.slateGray,
                        ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Online',
                style: TextStyle(
                  color: AppTheme.successGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconTestSection() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[50]!, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue[200]!, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bug_report, color: Colors.blue[700], size: 24),
                const SizedBox(width: 8),
                Text(
                  'Icon Diagnostic Test',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[700],
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Can you see these icons clearly? If not, there might be an icon visibility issue.',
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 16),

            // Test row with different icon sizes and colors
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue[700],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child:
                          const Icon(Icons.home, size: 24, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    const Text('Home',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange[700],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.notifications,
                          size: 24, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    const Text('Notify',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber[700],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.wb_sunny,
                          size: 24, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    const Text('Weather',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue[600],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.water_drop,
                          size: 24, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    const Text('Water',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Test without background
            const Text(
              'Same icons without colored background:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Icon(Icons.home, size: 32, color: Colors.blue[700]),
                Icon(Icons.notifications, size: 32, color: Colors.orange[700]),
                Icon(Icons.wb_sunny, size: 32, color: Colors.amber[700]),
                Icon(Icons.water_drop, size: 32, color: Colors.blue[600]),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/test-icons');
                    },
                    icon: const Icon(Icons.search, size: 18),
                    label: const Text('Full Diagnostic'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[700],
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                              'Check console for icon rendering info'),
                          backgroundColor: Colors.green[700],
                        ),
                      );
                      // Print diagnostic info to console
                      print('=== ICON DIAGNOSTIC INFO ===');
                      print(
                          'Theme.of(context).iconTheme: ${Theme.of(context).iconTheme}');
                      print(
                          'MediaQuery.devicePixelRatio: ${MediaQuery.of(context).devicePixelRatio}');
                      print('Platform: ${Theme.of(context).platform}');
                    },
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('Debug Info'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsOverview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Overview',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkSlate,
                ),
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.3,
          children: [
            GestureDetector(
              onTap: _backendConnected ? _showBackendInfo : null,
              child: _buildMinimalStatCard(
                'System Status',
                _backendConnected ? 'Online' : 'Offline',
                _backendConnected ? Icons.check_circle : Icons.error,
                _backendConnected ? AppTheme.successGreen : AppTheme.errorRed,
              ),
            ),
            _buildMinimalStatCard(
              'Active Zones',
              '12',
              Icons.grid_view,
              AppTheme.mediumBlue,
            ),
            _buildMinimalStatCard(
              'Irrigation',
              '8 Pods',
              Icons.water_drop,
              AppTheme.primaryBlue,
            ),
            _buildMinimalStatCard(
              'Alerts',
              '3',
              Icons.notifications,
              AppTheme.warningOrange,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMinimalStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.lightGray,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.darkSlate.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkSlate,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.slateGray,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            _buildModernActionButton(
              'Start Irrigation',
              Icons.play_circle_filled,
              [Colors.blue.shade400, Colors.blue.shade600],
              () => _performAction('Starting irrigation system...'),
            ),
            _buildModernActionButton(
              'View Alerts',
              Icons.notifications_active,
              [Colors.orange.shade400, Colors.orange.shade600],
              () => _performAction('Opening alerts...'),
            ),
            _buildModernActionButton(
              'Weather Forecast',
              Icons.wb_sunny,
              [Colors.amber.shade400, Colors.amber.shade600],
              () => _performAction('Checking weather forecast...'),
            ),
            _buildModernActionButton(
              'Analytics',
              Icons.analytics,
              [Colors.purple.shade400, Colors.purple.shade600],
              () => _performAction('Opening analytics...'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModernActionButton(String title, IconData icon,
      List<Color> gradientColors, VoidCallback onPressed) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onPressed();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 32,
                  color: Colors.white,
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _performAction(String message) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Activity',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
            TextButton(
              onPressed: () => _performAction('Opening full activity log...'),
              child: Text(
                'View All',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildModernActivityItem(
                'Irrigation completed in Zone A',
                '2 hours ago',
                Icons.check_circle,
                Colors.green,
                'Successfully irrigated 2.5 acres',
              ),
              const Divider(height: 1, indent: 70),
              _buildModernActivityItem(
                'Soil moisture alert resolved',
                '4 hours ago',
                Icons.water_drop,
                Colors.blue,
                'Zone B moisture levels normalized',
              ),
              const Divider(height: 1, indent: 70),
              _buildModernActivityItem(
                'Weather forecast updated',
                '6 hours ago',
                Icons.cloud,
                Colors.orange,
                'Rain expected tomorrow afternoon',
              ),
              const Divider(height: 1, indent: 70),
              _buildModernActivityItem(
                'New sensor data received',
                '8 hours ago',
                Icons.sensors,
                Colors.purple,
                'All 12 sensors reporting normally',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernActivityItem(String title, String time, IconData icon,
      Color color, String description) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[500],
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingAIAssistant() {
    return Positioned(
      bottom: 20,
      right: 20,
      child: GestureDetector(
        onTap: _openChatbot,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.shade400, Colors.purple.shade600],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Icons.smart_toy,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChatbot() {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ChatbotScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;

          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  // ============== IRRIGATION CONTROLS ==============

  Widget _buildIrrigationControls() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.water_drop,
                    color: Colors.blue[600],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Irrigation Control',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _emergencyStopAllIrrigation(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red[600],
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.stop, size: 16, color: Colors.red[600]),
                      const SizedBox(width: 4),
                      const Text('Emergency Stop'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _irrigationPods.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.water_drop_outlined,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No irrigation pods available',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _irrigationPods.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final pod = _irrigationPods[index];
                    return _buildIrrigationPodTile(pod);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildIrrigationPodTile(IrrigationPodModel pod) {
    final isActive =
        pod.status.value == 'active' || pod.status.value == 'irrigating';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isActive
              ? Colors.green.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          isActive ? Icons.water : Icons.water_outlined,
          color: isActive ? Colors.green[600] : Colors.grey[600],
          size: 24,
        ),
      ),
      title: Text(
        pod.deviceName,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            'Status: ${pod.statusDisplay} • Battery: ${pod.batteryDisplay}',
            style: TextStyle(color: Colors.grey[600]),
          ),
          if (pod.isOnline)
            Text(
              'Flow Rate: ${pod.flowRateDisplay}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!pod.isOnline)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Offline',
                style: TextStyle(
                  color: Colors.red[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(width: 8),
          Switch(
            value: isActive && pod.isOnline,
            onChanged:
                pod.isOnline ? (value) => _toggleIrrigation(pod, value) : null,
            activeColor: Colors.green[600],
          ),
        ],
      ),
    );
  }

  // ============== WATER MANAGEMENT ==============

  Widget _buildWaterManagement() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.cyan.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.water_damage,
                    color: Colors.cyan[600],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Water Levels',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _waterTanks.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.water_damage_outlined,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No water tanks configured',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _waterTanks.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final tank = _waterTanks[index];
                    return _buildWaterTankTile(tank);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildWaterTankTile(WaterTankModel tank) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: tank.statusColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          tank.type == TankType.rainwater ? Icons.cloud : Icons.water_damage,
          color: tank.statusColor,
          size: 24,
        ),
      ),
      title: Text(
        tank.tankName,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            tank.volumeDisplay,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 2),
          Text(
            'Status: ${tank.statusDisplay}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: tank.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              tank.levelDisplay,
              style: TextStyle(
                color: tank.statusColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 60,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: tank.levelPercentage / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: tank.statusColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============== RAINWATER HARVESTING ==============

  Widget _buildRainwaterHarvesting() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.cloud_queue,
                    color: Colors.indigo[600],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Rainwater Harvesting',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _rainwaterSystems.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No rainwater harvesting systems',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _rainwaterSystems.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final system = _rainwaterSystems[index];
                    return _buildRainwaterSystemTile(system);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildRainwaterSystemTile(RainwaterHarvestingModel system) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: system.isCollecting
              ? Colors.blue.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          system.isCollecting ? Icons.cloud_download : Icons.cloud_outlined,
          color: system.isCollecting ? Colors.blue[600] : Colors.grey[600],
          size: 24,
        ),
      ),
      title: Text(
        system.systemName,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            'Today: ${system.dailyCollectionDisplay} • Month: ${system.monthlyCollectionDisplay}',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 2),
          Text(
            'Last Rain: ${system.lastRainfallDisplay} • Status: ${system.statusDisplay}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: system.hasRecentRainfall
                  ? Colors.blue.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  system.hasRecentRainfall
                      ? Icons.water_drop
                      : Icons.water_drop_outlined,
                  size: 14,
                  color: system.hasRecentRainfall
                      ? Colors.blue[600]
                      : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  system.hasRecentRainfall ? 'Active' : 'Idle',
                  style: TextStyle(
                    color: system.hasRecentRainfall
                        ? Colors.blue[600]
                        : Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============== IRRIGATION CONTROL METHODS ==============

  Future<void> _toggleIrrigation(IrrigationPodModel pod, bool turnOn) async {
    try {
      HapticFeedback.lightImpact();

      final response = await _apiService.toggleIrrigationPod(
        pod.id,
        turnOn,
        durationMinutes:
            turnOn ? 30 : null, // Default 30 minutes when turning on
      );

      if (response['success'] == true) {
        // Refresh the irrigation pods data
        await _loadDashboardData();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              turnOn
                  ? '${pod.deviceName} irrigation started'
                  : '${pod.deviceName} irrigation stopped',
            ),
            backgroundColor: turnOn ? Colors.green[600] : Colors.orange[600],
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error toggling irrigation: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to control irrigation: $e'),
          backgroundColor: Colors.red[600],
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _emergencyStopAllIrrigation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emergency Stop'),
        content: const Text(
            'Are you sure you want to stop all irrigation systems immediately?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
            ),
            child: const Text('Emergency Stop'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        HapticFeedback.heavyImpact();

        final response =
            await _apiService.emergencyStopAllIrrigation(_farmerId);

        if (response['success'] == true) {
          await _loadDashboardData();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('All irrigation systems stopped'),
              backgroundColor: Colors.red[600],
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        print('Error emergency stopping irrigation: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to stop irrigation: $e'),
            backgroundColor: Colors.red[600],
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
