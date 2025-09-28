import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/backend_models.dart';

class BackendApiService {
  // Allow overriding the API base via --dart-define=API_BASE_URL=http://192.168.221.141:8000
  // Default to new IP for desktop/web. '/api/v1' is appended per-route below.
  static const String _baseOrigin = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.221.141:8000',
  );

  // Check backend health
  Future<bool> isBackendOnline() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseOrigin/health'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 3));

      return response.statusCode == 200;
    } catch (e) {
      print('Backend offline: $e');
      return false;
    }
  }

  // Get all zone sensor data
  Future<List<ZoneSensorData>> getZoneSensorData([String? farmerId]) async {
    try {
      // Backend currently exposes irrigation pods and status; sensor endpoints are not implemented.
      // We'll map pods to minimal ZoneSensorData (metrics as 0/false) so UI can render without mocks.
      final uri = Uri.parse('$_baseOrigin/api/v1/irrigation/pods');
      final response =
          await http.get(uri, headers: {'Content-Type': 'application/json'});
      if (response.statusCode != 200) {
        throw Exception('Failed to load pods: ${response.statusCode}');
      }
      final decoded = json.decode(response.body);
      final List<dynamic> pods =
          decoded is List ? decoded : (decoded['pods'] ?? []) as List<dynamic>;
      final now = DateTime.now();
      return pods.map((pod) {
        final zoneLabel =
            pod['zone'] ?? pod['name'] ?? pod['pod_id']?.toString() ?? 'Zone';
        final status = (pod['status'] ?? pod['valve_status'] ?? '')
            .toString()
            .toLowerCase();
        final isOpen = status.contains('open') ||
            status.contains('running') ||
            (pod['is_active'] == true);
        return ZoneSensorData(
          zone: zoneLabel,
          moisture: 0,
          temperature: 0,
          humidity: 0,
          waterLevel: 0,
          rain: false,
          valveStatus: isOpen ? 'open' : 'closed',
          timestamp: now,
        );
      }).toList();
    } catch (e) {
      print('Error fetching zones: $e');
      rethrow;
    }
  }

  // Get crops for farmer
  Future<List<CropInfo>> getCrops([String? farmerId]) async {
    try {
      final uri = Uri.parse('$_baseOrigin/api/v1/crops');
      final response =
          await http.get(uri, headers: {'Content-Type': 'application/json'});
      if (response.statusCode != 200) {
        throw Exception('Failed to load crops: ${response.statusCode}');
      }
      final decoded = json.decode(response.body);
      final List<dynamic> data =
          decoded is List ? decoded : (decoded['crops'] ?? []) as List<dynamic>;
      return data.map((json) => CropInfo.fromJson(json)).toList();
    } catch (e) {
      print('Error fetching crops: $e');
      rethrow;
    }
  }

  // Control irrigation for a zone
  Future<IrrigationStatus> controlIrrigation({
    required String zoneId,
    required String action, // 'turn_on' or 'turn_off'
    int? durationMinutes,
    String? farmerId,
  }) async {
    try {
      // NOTE: Backend does not expose a zone-level control endpoint yet.
      // Return a failed status so UI surfaces the limitation instead of silently mocking.
      return IrrigationStatus(
        zoneId: zoneId,
        action: action,
        success: false,
        status: 'unsupported',
        durationMinutes: durationMinutes,
      );
    } catch (e) {
      print('Error controlling irrigation: $e');
      return IrrigationStatus(
        zoneId: zoneId,
        action: action,
        success: false,
        status: 'error',
      );
    }
  }

  // Emergency stop all irrigation
  Future<bool> emergencyStopAll([String? farmerId]) async {
    try {
      // Endpoint not available in backend; return false to indicate not supported.
      return false;
    } catch (e) {
      print('Error emergency stop: $e');
      return false;
    }
  }

  // Send message to chatbot
  Future<String> sendChatMessage(String message, [String? farmerId]) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseOrigin/api/v1/chatbot'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'message': message,
          if (farmerId != null) 'farmer_id': farmerId,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['response'] ?? 'No response received';
      }
      return 'Backend unavailable. Please check your connection.';
    } catch (e) {
      print('Error sending chat message: $e');
      return 'Unable to connect to AI assistant. Please try again.';
    }
  }
}
