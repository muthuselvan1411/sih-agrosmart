import 'package:flutter/material.dart';
import '../api/api_service.dart';
import '../models/backend_models.dart';
import 'ai_chatbot_simple.dart';

class IrrigationDashboard extends StatefulWidget {
  const IrrigationDashboard({Key? key}) : super(key: key);

  @override
  State<IrrigationDashboard> createState() => _IrrigationDashboardState();
}

class _IrrigationDashboardState extends State<IrrigationDashboard> {
  final ApiService _api = ApiService();
  List<ZoneSensorData> zones = [];
  List<CropInfo> crops = [];
  bool isLoading = true;
  bool isBackendOnline = false;
  String? _emergencyMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    Future.delayed(const Duration(seconds: 30), () {
      if (mounted) {
        _loadData();
        _startAutoRefresh();
      }
    });
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);

    try {
      await _api.healthCheck();
      isBackendOnline = true;
      print('✅ Backend is online - loading real data');
    } catch (_) {
      isBackendOnline = false;
      print('⚠️ Backend offline - using demo data');
    }

    // For demo purposes, always use fake data since backend endpoints don't exist yet
    print('📊 Using demo data to showcase the irrigation dashboard');
    _loadFakeData();

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _loadFakeData() {
    final now = DateTime.now();

    // Create fake ESP32 sensor data zones
    zones = [
      ZoneSensorData(
        zone: 'Onion Field Zone 1',
        moisture: 65.5, // ESP32 soil moisture: 1271 -> ~65%
        temperature: 26.2, // ESP32 DHT22 temperature
        humidity: 61.0, // ESP32 DHT22 humidity
        waterLevel: 82.3, // ESP32 water level sensor
        rain: false, // ESP32 rain sensor: 4095 -> no rain
        valveStatus: 'closed',
        timestamp: now.subtract(const Duration(seconds: 10)),
      ),
      ZoneSensorData(
        zone: 'Tomato Field Zone 2',
        moisture: 72.1,
        temperature: 24.8,
        humidity: 58.2,
        waterLevel: 75.6,
        rain: false,
        valveStatus: 'open',
        timestamp: now.subtract(const Duration(seconds: 30)),
      ),
      ZoneSensorData(
        zone: 'Vegetable Zone 3',
        moisture: 58.9,
        temperature: 25.4,
        humidity: 63.0,
        waterLevel: 68.2,
        rain: false,
        valveStatus: 'closed',
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
      ZoneSensorData(
        zone: 'Wheat Field Zone 4',
        moisture: 45.3,
        temperature: 27.1,
        humidity: 55.8,
        waterLevel: 91.7,
        rain: false,
        valveStatus: 'closed',
        timestamp: now.subtract(const Duration(minutes: 5)),
      ),
    ];

    // Create fake crop data
    crops = [
      CropInfo(
        name: 'Red Onion',
        variety: 'Nasik Red',
        plotId: 'ZONE_O1',
        areaHectares: 2.0,
        plantingDate: DateTime.now().subtract(const Duration(days: 45)),
        expectedHarvestDate: DateTime.now().add(const Duration(days: 75)),
        podId: 'ESP32_ZONE_1',
        notes: 'Growing well with drip irrigation',
      ),
      CropInfo(
        name: 'Cherry Tomato',
        variety: 'Roma Cherry',
        plotId: 'ZONE_T2',
        areaHectares: 1.5,
        plantingDate: DateTime.now().subtract(const Duration(days: 60)),
        expectedHarvestDate: DateTime.now().add(const Duration(days: 45)),
        podId: 'ESP32_ZONE_2',
        notes: 'In flowering stage',
      ),
      CropInfo(
        name: 'Mixed Vegetables',
        variety: 'Seasonal Mix',
        plotId: 'ZONE_V3',
        areaHectares: 1.2,
        plantingDate: DateTime.now().subtract(const Duration(days: 30)),
        expectedHarvestDate: DateTime.now().add(const Duration(days: 90)),
        podId: 'ESP32_ZONE_3',
        notes: 'Seasonal vegetable rotation',
      ),
      CropInfo(
        name: 'Wheat',
        variety: 'Durum Wheat',
        plotId: 'ZONE_W4',
        areaHectares: 3.5,
        plantingDate: DateTime.now().subtract(const Duration(days: 120)),
        expectedHarvestDate: DateTime.now().add(const Duration(days: 15)),
        podId: 'ESP32_ZONE_4',
        notes: 'Ready for harvest soon',
      ),
    ];

    print('📊 Fake irrigation data loaded:');
    print('   🌱 ${zones.length} zones with sensor data');
    print('   🚰 ${crops.length} crops across different zones');
    print(
        '   🌡️ Temperature range: ${zones.map((z) => z.temperature).reduce((a, b) => a < b ? a : b)}°C - ${zones.map((z) => z.temperature).reduce((a, b) => a > b ? a : b)}°C');
    print(
        '   💧 Moisture range: ${zones.map((z) => z.moisture).reduce((a, b) => a < b ? a : b)}% - ${zones.map((z) => z.moisture).reduce((a, b) => a > b ? a : b)}%');
  }

  Future<void> _controlIrrigation(String zoneId, bool turnOn) async {
    // Not supported by backend yet; surface message to user.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Irrigation ${turnOn ? 'start' : 'stop'} is not supported yet. Please implement backend control API.'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _emergencyStop() async {
    setState(() {
      _emergencyMessage =
          'Emergency stop is not available. Add backend endpoint to enable.';
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _emergencyMessage = null);
    });
  }

  void _openChatbot() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AIChatbotScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Modern App Bar
              SliverAppBar(
                expandedHeight: 120,
                floating: false,
                pinned: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF2E7D32),
                          Color(0xFF388E3C),
                          Color(0xFF43A047),
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.agriculture_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'AgroSmart',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Smart Farm Management',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: _loadData,
                                      icon: const Icon(Icons.refresh_rounded),
                                      color: Colors.white,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: isBackendOnline
                                                  ? Colors.greenAccent
                                                  : Colors.redAccent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isBackendOnline
                                                ? 'Online'
                                                : 'Offline',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Content
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Emergency Alert
                    if (_emergencyMessage != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.red[50]!, Colors.red[100]!],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_rounded, color: Colors.red[700]),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _emergencyMessage!,
                                style: TextStyle(
                                  color: Colors.red[800],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Quick Stats
                    _buildQuickStats(),
                    const SizedBox(height: 24),

                    // Emergency Button
                    _buildEmergencyButton(),
                    const SizedBox(height: 32),

                    // Loading State
                    if (isLoading)
                      Container(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.green[600]!,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Loading farm data...',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // Zone Status
                      _buildSectionHeader(
                          'Zone Status', Icons.location_on_rounded),
                      const SizedBox(height: 16),
                      ...zones.map((zone) => _buildZoneCard(zone)).toList(),

                      const SizedBox(height: 32),

                      // Crop Information
                      _buildSectionHeader('Active Crops', Icons.eco_rounded),
                      const SizedBox(height: 16),
                      _buildCropSummary(),

                      const SizedBox(height: 100), // Space for floating chatbot
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _openChatbot,
          backgroundColor: Colors.green[600],
          foregroundColor: Colors.white,
          icon: const Icon(Icons.smart_toy_rounded),
          label: const Text(
            'AI Assistant',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green[400]!, Colors.green[600]!],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStats() {
    final totalZones = zones.length;
    final activeIrrigation = zones.where((z) => z.isValveOpen).length;
    final zonesNeedingWater = zones.where((z) => z.needsIrrigation).length;
    final activeCrops = crops.length;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.dashboard_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Farm Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                  child: _buildStatCard(
                      'Zones', totalZones.toString(), Icons.grid_view_rounded)),
              Expanded(
                  child: _buildStatCard('Active', activeIrrigation.toString(),
                      Icons.water_drop_rounded)),
              Expanded(
                  child: _buildStatCard(
                      'Need Water',
                      zonesNeedingWater.toString(),
                      Icons.warning_amber_rounded)),
              Expanded(
                  child: _buildStatCard(
                      'Crops', activeCrops.toString(), Icons.eco_rounded)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: _emergencyStop,
        icon: const Icon(Icons.stop_circle_rounded, size: 28),
        label: const Text('EMERGENCY STOP ALL IRRIGATION'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red[600],
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildZoneCard(ZoneSensorData zone) {
    final isIrrigating = zone.valveStatus == 'open';
    final needsWater = zone.moisture < 30;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Zone Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.green[300]!, Colors.green[500]!],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Zone ${zone.zone}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isIrrigating
                          ? [Colors.blue[400]!, Colors.blue[600]!]
                          : [Colors.grey[300]!, Colors.grey[400]!],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isIrrigating
                            ? Icons.water_drop_rounded
                            : Icons.stop_circle_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isIrrigating ? 'IRRIGATING' : 'STOPPED',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Sensor readings
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                      child: _buildSensorReading(
                          'Moisture',
                          '${zone.moisture.toInt()}%',
                          Icons.water_drop_rounded,
                          needsWater ? Colors.red[600]! : Colors.green[600]!)),
                  Expanded(
                      child: _buildSensorReading(
                          'Temp',
                          '${zone.temperature.toInt()}°C',
                          Icons.thermostat_rounded,
                          Colors.orange[600]!)),
                  Expanded(
                      child: _buildSensorReading(
                          'Humidity',
                          '${zone.humidity.toInt()}%',
                          Icons.cloud_rounded,
                          Colors.blue[600]!)),
                  Expanded(
                      child: _buildSensorReading(
                          'Water',
                          '${zone.waterLevel.toInt()}%',
                          Icons.local_drink_rounded,
                          zone.waterLevel < 30
                              ? Colors.red[600]!
                              : Colors.green[600]!)),
                ],
              ),
            ),

            if (zone.rain) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue[50]!, Colors.blue[100]!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cloud_queue_rounded, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Text(
                      'Rain detected - Irrigation paused',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Control buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isIrrigating
                        ? null
                        : () => _controlIrrigation(zone.zone, true),
                    icon: const Icon(Icons.play_circle_filled_rounded),
                    label: const Text('Start'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[600],
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[300],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: !isIrrigating
                        ? null
                        : () => _controlIrrigation(zone.zone, false),
                    icon: const Icon(Icons.stop_circle_rounded),
                    label: const Text('Stop'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[600],
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey[300],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorReading(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildCropSummary() {
    return Column(
      children: crops.map((crop) => _buildCropCard(crop)).toList(),
    );
  }

  Widget _buildCropCard(CropInfo crop) {
    final daysToHarvest =
        crop.expectedHarvestDate.difference(DateTime.now()).inDays;
    final isReady = daysToHarvest <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isReady
                    ? [Colors.orange[300]!, Colors.orange[500]!]
                    : [Colors.green[300]!, Colors.green[500]!],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isReady ? Icons.agriculture_rounded : Icons.eco_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${crop.name} (${crop.variety})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on_rounded,
                        size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text('Zone ${crop.plotId}',
                        style:
                            TextStyle(color: Colors.grey[600], fontSize: 13)),
                    const SizedBox(width: 16),
                    Icon(Icons.crop_landscape_rounded,
                        size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text('${crop.areaHectares.toStringAsFixed(1)} ha',
                        style:
                            TextStyle(color: Colors.grey[600], fontSize: 13)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isReady
                    ? [Colors.orange[100]!, Colors.orange[200]!]
                    : [Colors.green[100]!, Colors.green[200]!],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isReady ? 'Ready!' : '$daysToHarvest days',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isReady ? Colors.orange[700] : Colors.green[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
