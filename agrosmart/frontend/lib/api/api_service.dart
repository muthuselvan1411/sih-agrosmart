import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Backend base URL (overridable at build time)
  // Use: flutter run --dart-define=API_BASE_URL=http://192.168.221.141:8000
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.221.141:8000',
  );

  final http.Client _client = http.Client();
  static String? _bearerToken; // persisted in-memory; TODO: wire secure storage

  // Headers for all requests
  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_bearerToken != null && _bearerToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${_bearerToken!}';
    }
    return headers;
  }

  // ============== AUTH API ==============

  /// Set or clear bearer token for subsequent requests
  void setToken(String? token) {
    _bearerToken = token;
  }

  String? get token => _bearerToken;

  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/auth/login'),
        headers: _headers,
        body: json.encode({'username': username, 'password': password}),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final token = data['access_token'] as String?;
        if (token != null) setToken(token);
        return data;
      } else {
        throw Exception('Login failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> form) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/auth/register'),
        headers: _headers,
        body: json.encode(form),
      );
      if (response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Register failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Register error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> me() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/auth/me'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Me failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Me error: $e');
      rethrow;
    }
  }

  // ============== ZONES API ==============

  Future<List<Map<String, dynamic>>> getZones() async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/api/v1/zones'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.cast<Map<String, dynamic>>();
    }
    throw Exception('Failed to load zones: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createZone(Map<String, dynamic> zone) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/api/v1/zones'),
      headers: _headers,
      body: json.encode(zone),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to create zone: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> updateZone(
      String id, Map<String, dynamic> zone) async {
    final response = await _client.put(
      Uri.parse('$_baseUrl/api/v1/zones/$id'),
      headers: _headers,
      body: json.encode(zone),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to update zone: ${response.statusCode}');
  }

  Future<void> deleteZone(String id) async {
    final response = await _client.delete(
      Uri.parse('$_baseUrl/api/v1/zones/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete zone: ${response.statusCode}');
    }
  }

  // ============== CROPS API ==============

  /// Get all crops
  Future<List<Map<String, dynamic>>> getCrops() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/crops'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is List) {
          // In case backend returns a raw list
          return decoded.cast<Map<String, dynamic>>();
        }
        // Expected backend format: { crops: [...], total_count, ... }
        final List<dynamic> data = (decoded['crops'] ?? []) as List<dynamic>;
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load crops: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching crops: $e');
      rethrow;
    }
  }

  /// Create new crop
  Future<Map<String, dynamic>> createCrop(Map<String, dynamic> cropData) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/crops'),
        headers: _headers,
        body: json.encode(cropData),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create crop: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating crop: $e');
      rethrow;
    }
  }

  /// Get crop by ID
  Future<Map<String, dynamic>> getCrop(String cropId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/crops/$cropId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load crop: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching crop: $e');
      rethrow;
    }
  }

  /// Update crop
  Future<Map<String, dynamic>> updateCrop(
      String cropId, Map<String, dynamic> cropData) async {
    try {
      final response = await _client.put(
        Uri.parse('$_baseUrl/api/v1/crops/$cropId'),
        headers: _headers,
        body: json.encode(cropData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update crop: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating crop: $e');
      rethrow;
    }
  }

  /// Delete crop
  Future<void> deleteCrop(String cropId) async {
    try {
      final response = await _client.delete(
        Uri.parse('$_baseUrl/api/v1/crops/$cropId'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete crop: ${response.statusCode}');
      }
    } catch (e) {
      print('Error deleting crop: $e');
      rethrow;
    }
  }

  // ============== FARMERS API ==============

  /// Get all farmers
  Future<List<Map<String, dynamic>>> getFarmers() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/farmers'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        }
        // Expected backend format: { farmers: [...], total_count, ... }
        final List<dynamic> data = (decoded['farmers'] ?? []) as List<dynamic>;
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load farmers: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching farmers: $e');
      rethrow;
    }
  }

  /// Create new farmer
  Future<Map<String, dynamic>> createFarmer(
      Map<String, dynamic> farmerData) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/farmers'),
        headers: _headers,
        body: json.encode(farmerData),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create farmer: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating farmer: $e');
      rethrow;
    }
  }

  // ============== IRRIGATION API ==============

  /// Get all irrigation pods
  Future<List<Map<String, dynamic>>> getIrrigationPods() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/pods'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        }
        // Expected backend format: { pods: [...], total_count, ... }
        final List<dynamic> data = (decoded['pods'] ?? []) as List<dynamic>;
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception(
            'Failed to load irrigation pods: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching irrigation pods: $e');
      rethrow;
    }
  }

  /// Control irrigation valve
  Future<Map<String, dynamic>> controlValve(
      String podId, String valveId, bool isOpen,
      {int? duration}) async {
    try {
      final requestData = {
        'action': isOpen ? 'open' : 'close',
        if (duration != null) 'duration_minutes': duration,
      };

      final response = await _client.post(
        Uri.parse(
            '$_baseUrl/api/v1/irrigation/pods/$podId/valves/$valveId/control'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to control valve: ${response.statusCode}');
      }
    } catch (e) {
      print('Error controlling valve: $e');
      rethrow;
    }
  }

  /// Start irrigation (backend global/start action)
  Future<Map<String, dynamic>> startIrrigation({
    String? farmerId,
    List<String>? valveIds,
    int? durationMinutes,
  }) async {
    try {
      final body = <String, dynamic>{
        if (farmerId != null) 'farmer_id': farmerId,
        if (valveIds != null) 'valve_ids': valveIds,
        if (durationMinutes != null) 'duration_minutes': durationMinutes,
      };
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/irrigation/control/start'),
        headers: _headers,
        body: json.encode(body),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Failed to start irrigation: ${response.statusCode}');
    } catch (e) {
      print('Error starting irrigation: $e');
      rethrow;
    }
  }

  /// Stop irrigation (backend global/stop action)
  Future<Map<String, dynamic>> stopIrrigation({
    String? farmerId,
    List<String>? valveIds,
  }) async {
    try {
      final body = <String, dynamic>{
        if (farmerId != null) 'farmer_id': farmerId,
        if (valveIds != null) 'valve_ids': valveIds,
      };
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/irrigation/control/stop'),
        headers: _headers,
        body: json.encode(body),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Failed to stop irrigation: ${response.statusCode}');
    } catch (e) {
      print('Error stopping irrigation: $e');
      rethrow;
    }
  }

  /// Get irrigation system status
  Future<Map<String, dynamic>> getIrrigationSystemStatus() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/status'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception(
          'Failed to get irrigation status: ${response.statusCode}');
    } catch (e) {
      print('Error getting irrigation status: $e');
      rethrow;
    }
  }

  /// List irrigation schedules
  Future<List<Map<String, dynamic>>> getIrrigationSchedules() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/schedules'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      throw Exception('Failed to get schedules: ${response.statusCode}');
    } catch (e) {
      print('Error getting schedules: $e');
      rethrow;
    }
  }

  /// Get irrigation logs
  Future<List<Map<String, dynamic>>> getIrrigationLogs() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/logs'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      throw Exception('Failed to get irrigation logs: ${response.statusCode}');
    } catch (e) {
      print('Error getting irrigation logs: $e');
      rethrow;
    }
  }

  /// Get irrigation statistics
  Future<Map<String, dynamic>> getIrrigationStatistics() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/statistics'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception(
          'Failed to get irrigation statistics: ${response.statusCode}');
    } catch (e) {
      print('Error getting irrigation statistics: $e');
      rethrow;
    }
  }

  // ============== ALERTS API ==============

  /// Get all alerts
  Future<List<Map<String, dynamic>>> getAlerts(
      {String? severity, bool? acknowledged}) async {
    try {
      final queryParams = <String, String>{};
      if (severity != null) queryParams['severity'] = severity;
      if (acknowledged != null)
        queryParams['acknowledged'] = acknowledged.toString();

      final uri = Uri.parse('$_baseUrl/api/v1/alerts')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load alerts: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching alerts: $e');
      rethrow;
    }
  }

  /// Acknowledge alert
  Future<Map<String, dynamic>> acknowledgeAlert(String alertId) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/alerts/$alertId/acknowledge'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to acknowledge alert: ${response.statusCode}');
      }
    } catch (e) {
      print('Error acknowledging alert: $e');
      rethrow;
    }
  }

  /// Resolve alert
  Future<Map<String, dynamic>> resolveAlert(String alertId) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/alerts/$alertId/resolve'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to resolve alert: ${response.statusCode}');
      }
    } catch (e) {
      print('Error resolving alert: $e');
      rethrow;
    }
  }

  // ============== HEALTH CHECK ==============

  /// Check backend health
  Future<Map<String, dynamic>> healthCheck() async {
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/health'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Backend health check failed: ${response.statusCode}');
      }
    } catch (e) {
      print('Backend health check error: $e');
      rethrow;
    }
  }

  /// Get backend info
  Future<Map<String, dynamic>> getBackendInfo() async {
    try {
      final response = await _client
          .get(
            Uri.parse('$_baseUrl/'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to get backend info: ${response.statusCode}');
      }
    } catch (e) {
      print('Backend info error: $e');
      rethrow;
    }
  }

  // ============== ENHANCED FARMER DATA ==============

  /// Get farmer with complete profile data
  Future<Map<String, dynamic>> getFarmerProfile(String farmerId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/farmers/$farmerId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to load farmer profile: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching farmer profile: $e');
      rethrow;
    }
  }

  // ============== DETAILED CROP DATA ==============

  /// Get crop with sensor history and irrigation data
  Future<Map<String, dynamic>> getCropDetails(String cropId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/crops/$cropId/details'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load crop details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching crop details: $e');
      rethrow;
    }
  }

  /// Get sensor data for a crop
  Future<List<Map<String, dynamic>>> getCropSensorData(String cropId,
      {int? hours}) async {
    try {
      final queryParams = <String, String>{};
      if (hours != null) queryParams['hours'] = hours.toString();

      final uri = Uri.parse('$_baseUrl/api/v1/crops/$cropId/sensor-data')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load sensor data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching sensor data: $e');
      rethrow;
    }
  }

  // ============== IRRIGATION POD DETAILS ==============

  /// Get irrigation pod with complete details
  Future<Map<String, dynamic>> getIrrigationPodDetails(String podId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/pods/$podId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load pod details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching pod details: $e');
      rethrow;
    }
  }

  /// Get valves for a specific pod
  Future<List<Map<String, dynamic>>> getPodValves(String podId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/irrigation/pods/$podId/valves'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load valves: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching valves: $e');
      rethrow;
    }
  }

  // ============== CHATBOT INTEGRATION ==============

  /// Send message to backend chatbot (with context from database)
  Future<Map<String, dynamic>> sendChatMessage(String message,
      {String? farmerId}) async {
    try {
      final requestData = {
        'message': message,
        if (farmerId != null) 'farmer_id': farmerId,
      };

      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/chatbot'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to send chat message: ${response.statusCode}');
      }
    } catch (e) {
      print('Error sending chat message: $e');
      rethrow;
    }
  }

  // ============== WATER MANAGEMENT API ==============

  /// Get all water tanks
  Future<List<Map<String, dynamic>>> getWaterTanks({String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/water/tanks')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load water tanks: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching water tanks: $e');
      rethrow;
    }
  }

  /// Get water tank details
  Future<Map<String, dynamic>> getWaterTankDetails(String tankId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/water/tanks/$tankId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load tank details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching tank details: $e');
      rethrow;
    }
  }

  /// Get rainwater harvesting systems
  Future<List<Map<String, dynamic>>> getRainwaterHarvestingSystems(
      {String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/water/rainwater-harvesting')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception(
            'Failed to load rainwater systems: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching rainwater systems: $e');
      rethrow;
    }
  }

  /// Get rainwater harvesting system details
  Future<Map<String, dynamic>> getRainwaterHarvestingDetails(
      String systemId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/water/rainwater-harvesting/$systemId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to load rainwater system details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching rainwater system details: $e');
      rethrow;
    }
  }

  /// Toggle irrigation pod (turn on/off)
  Future<Map<String, dynamic>> toggleIrrigationPod(String podId, bool turnOn,
      {int? durationMinutes}) async {
    try {
      final requestData = {
        'action': turnOn ? 'start' : 'stop',
        if (durationMinutes != null && turnOn)
          'duration_minutes': durationMinutes,
      };

      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/irrigation/pods/$podId/toggle'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to toggle irrigation: ${response.statusCode}');
      }
    } catch (e) {
      print('Error toggling irrigation: $e');
      rethrow;
    }
  }

  /// Get current irrigation status for all pods
  Future<List<Map<String, dynamic>>> getIrrigationStatus(
      {String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/irrigation/status')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception(
            'Failed to load irrigation status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching irrigation status: $e');
      rethrow;
    }
  }

  /// Emergency stop all irrigation
  Future<Map<String, dynamic>> emergencyStopAllIrrigation(
      String farmerId) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/irrigation/emergency-stop'),
        headers: _headers,
        body: json.encode({'farmer_id': farmerId}),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to emergency stop irrigation: ${response.statusCode}');
      }
    } catch (e) {
      print('Error emergency stopping irrigation: $e');
      rethrow;
    }
  }

  // ============== ZONE-BASED SENSOR DATA ==============

  /// Get real-time sensor data for all zones
  Future<List<Map<String, dynamic>>> getZoneSensorData(
      {String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/sensors/zones')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception(
            'Failed to load zone sensor data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching zone sensor data: $e');
      rethrow;
    }
  }

  /// Get sensor data for a specific zone
  Future<Map<String, dynamic>> getZoneData(String zone) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/sensors/zones/$zone'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load zone data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching zone data: $e');
      rethrow;
    }
  }

  /// Get historical sensor data for a zone
  Future<List<Map<String, dynamic>>> getZoneHistory(String zone,
      {int? hours}) async {
    try {
      final queryParams = <String, String>{};
      if (hours != null) queryParams['hours'] = hours.toString();

      final uri = Uri.parse('$_baseUrl/api/v1/sensors/zones/$zone/history')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load zone history: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching zone history: $e');
      rethrow;
    }
  }

  // ============== ALT SENSOR DASHBOARD (non-v1 compatibility) ==============

  /// Ingest sensor data (alternate path: /api/sensor/data)
  Future<Map<String, dynamic>> ingestSensorData(
      Map<String, dynamic> reading) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/sensor/data'),
        headers: _headers,
        body: json.encode(reading),
      );
      if (response.statusCode.toString().startsWith('2')) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Failed to ingest sensor data: ${response.statusCode}');
    } catch (e) {
      print('Error ingesting sensor data: $e');
      rethrow;
    }
  }

  /// Latest sensor data for a zone (alternate path)
  Future<Map<String, dynamic>> getLatestZoneSensorDataAlt(int zoneId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/sensor/data/$zoneId/latest'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception(
          'Failed to get latest sensor data: ${response.statusCode}');
    } catch (e) {
      print('Error getting latest sensor data: $e');
      rethrow;
    }
  }

  /// Zones dashboard aggregated view (alternate path)
  Future<Map<String, dynamic>> getZonesDashboardAlt() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/sensor/zones/dashboard'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw Exception('Failed to get zones dashboard: ${response.statusCode}');
    } catch (e) {
      print('Error getting zones dashboard: $e');
      rethrow;
    }
  }

  // ============== VALVE CONTROL ==============

  /// Get valve status for all zones
  Future<List<Map<String, dynamic>>> getZoneValveStatus(
      {String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/valves/zones')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load valve status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching valve status: $e');
      rethrow;
    }
  }

  /// Control valve for a specific zone
  Future<Map<String, dynamic>> controlZoneValve(
      String zone, String action, // 'open' or 'close'
      {int? duration}) async {
    try {
      final requestData = {
        'action': action,
        if (duration != null) 'duration_minutes': duration,
      };

      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/valves/zones/$zone/control'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to control valve: ${response.statusCode}');
      }
    } catch (e) {
      print('Error controlling valve: $e');
      rethrow;
    }
  }

  /// Set valve mode (auto/manual) for a zone
  Future<Map<String, dynamic>> setZoneValveMode(
      String zone, String mode) async {
    try {
      final requestData = {'mode': mode}; // 'auto' or 'manual'

      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/valves/zones/$zone/mode'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to set valve mode: ${response.statusCode}');
      }
    } catch (e) {
      print('Error setting valve mode: $e');
      rethrow;
    }
  }

  // ============== NODE STATUS ==============

  /// Get Arduino node status for all zones
  Future<List<Map<String, dynamic>>> getNodeStatus({String? farmerId}) async {
    try {
      final queryParams = <String, String>{};
      if (farmerId != null) queryParams['farmer_id'] = farmerId;

      final uri = Uri.parse('$_baseUrl/api/v1/nodes')
          .replace(queryParameters: queryParams);
      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load node status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching node status: $e');
      rethrow;
    }
  }

  /// Get specific node details
  Future<Map<String, dynamic>> getNodeDetails(String nodeId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/nodes/$nodeId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load node details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching node details: $e');
      rethrow;
    }
  }

  // ============== GATEWAY STATUS ==============

  /// Get Raspberry Pi gateway status
  Future<Map<String, dynamic>> getGatewayStatus() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/gateway/status'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to load gateway status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching gateway status: $e');
      rethrow;
    }
  }

  // ============== IRRIGATION RECOMMENDATIONS ==============

  /// Get AI-powered irrigation recommendations
  Future<Map<String, dynamic>> getIrrigationRecommendations(
      String farmerId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/recommendations/irrigation/$farmerId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to load recommendations: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching recommendations: $e');
      rethrow;
    }
  }

  /// Execute automated irrigation based on recommendations
  Future<Map<String, dynamic>> executeAutoIrrigation(
      String farmerId, List<String> zones) async {
    try {
      final requestData = {
        'farmer_id': farmerId,
        'zones': zones,
      };

      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/irrigation/auto-execute'),
        headers: _headers,
        body: json.encode(requestData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to execute auto irrigation: ${response.statusCode}');
      }
    } catch (e) {
      print('Error executing auto irrigation: $e');
      rethrow;
    }
  }

  // ============== DASHBOARD DATA ==============

  /// Get complete dashboard data for a farmer
  Future<Map<String, dynamic>> getDashboardData(String farmerId) async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/v1/dashboard/$farmerId'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
            'Failed to load dashboard data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching dashboard data: $e');
      rethrow;
    }
  }

  /// Get dashboard data with zones and real-time sensor data
  Future<Map<String, dynamic>> getDashboardWithSensorData() async {
    try {
      // Use existing backend route from sensor module
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/sensor/zones/dashboard'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 404) {
        // Fallback: build a dashboard-like response from /api/v1/sensors/zones
        final fallback = await _client.get(
          Uri.parse('$_baseUrl/api/v1/sensors/zones'),
          headers: _headers,
        );
        if (fallback.statusCode == 200) {
          final List<dynamic> list = json.decode(fallback.body);
          final zones = list.map<Map<String, dynamic>>((z) {
            final m = z as Map<String, dynamic>;
            return {
              'zone_id': m['zone'] ?? m['zone_id'] ?? m['name'],
              'name': m['zone']?.toString() ?? m['name']?.toString() ?? 'Zone',
              'current_temperature': m['temperature'] ?? m['temp'] ?? 0,
              'current_humidity': m['humidity'] ?? 0,
              'current_soil_moisture': m['moisture'] ?? m['soil_moisture'] ?? 0,
              'current_water_level': m['water_level'] ?? 0,
              'last_updated':
                  m['timestamp'] ?? DateTime.now().toIso8601String(),
              'status': (m['status'] ?? m['valve_status'] ?? 'offline')
                      .toString()
                      .toLowerCase()
                      .contains('open')
                  ? 'online'
                  : 'offline',
            };
          }).toList();
          return {'zones': zones, 'total_zones': zones.length};
        }
        throw Exception(
            'Failed to fetch dashboard data: ${response.statusCode}');
      } else {
        throw Exception(
            'Failed to fetch dashboard data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching dashboard data: $e');
      rethrow;
    }
  }

  /// Get latest sensor data for a specific zone
  Future<Map<String, dynamic>> getZoneLatestSensorData(int zoneId) async {
    try {
      // Use existing backend route from sensor module
      final response = await _client.get(
        Uri.parse('$_baseUrl/api/sensor/data/$zoneId/latest'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to fetch sensor data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching sensor data: $e');
      rethrow;
    }
  }

  // ============== SENSOR DATA API ==============

  /// Get sensor data history for a zone
  Future<List<Map<String, dynamic>>> getSensorDataHistory(
    int zoneId, {
    int limit = 100,
    String? startTime,
    String? endTime,
  }) async {
    try {
      final queryParams = <String, String>{
        'zone_id': zoneId.toString(),
        'limit': limit.toString(),
      };

      if (startTime != null) queryParams['start_time'] = startTime;
      if (endTime != null) queryParams['end_time'] = endTime;

      final uri = Uri.parse('$_baseUrl/api/v1/sensor-data/').replace(
        queryParameters: queryParams,
      );

      final response = await _client.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      } else {
        throw Exception(
            'Failed to fetch sensor history: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching sensor history: $e');
      rethrow;
    }
  }

  /// Send sensor data (for testing ESP32 integration)
  Future<Map<String, dynamic>> sendSensorData(
      Map<String, dynamic> sensorData) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/api/v1/sensor-data/'),
        headers: _headers,
        body: json.encode(sensorData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to send sensor data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error sending sensor data: $e');
      rethrow;
    }
  }

  // ============== UTILITY METHODS ==============

  /// Test connection to backend
  Future<bool> testConnection() async {
    try {
      await healthCheck();
      return true;
    } catch (e) {
      print('Connection test failed: $e');
      return false;
    }
  }

  /// Get base URL for debugging
  String get baseUrl => _baseUrl;

  /// Dispose HTTP client
  void dispose() {
    _client.close();
  }
}
