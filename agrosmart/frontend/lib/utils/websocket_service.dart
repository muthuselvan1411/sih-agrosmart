import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'fake_data_service.dart';

class WebSocketService extends ChangeNotifier {
  // Default WS base (override with updateBaseUrl for Android/iOS/LAN testing)
  String _wsBaseUrl = 'ws://192.168.221.141:8000/ws';

  // For Android emulator, use: ws://10.0.2.2:8000/ws
  // For real device on same network, use: ws://192.168.221.141:8000/ws

  WebSocketChannel? _channel;
  bool _isConnected = false;
  String _clientId = 'flutter_client_${DateTime.now().millisecondsSinceEpoch}';
  Timer? _pingTimer;

  // Mock mode support
  bool _mockMode = false;
  FakeDataService? _fake;
  StreamSubscription<Map<String, dynamic>>? _fakeSub;

  // Message listeners
  final List<Function(Map<String, dynamic>)> _messageListeners = [];

  // Cached realtime data
  Map<String, dynamic> _latestSensorData = {};
  Map<String, dynamic> _irrigationStatus = {};
  List<Map<String, dynamic>> _recentAlerts = [];

  // Stream controllers (broadcast so multiple listeners can subscribe)
  final _sensorDataController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _weatherDataController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _alertController = StreamController<Map<String, dynamic>>.broadcast();
  final _irrigationDataController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Connection status
  bool get isConnected => _isConnected;
  String get clientId => _clientId;
  String get baseUrl => _wsBaseUrl;
  bool get isMockMode => _mockMode;

  // Allow overriding the WS base URL at runtime (e.g., Android emulator use 10.0.2.2, device use LAN IP)
  void updateBaseUrl(String url) {
    _wsBaseUrl = url;
    // ignore: avoid_print
    print('WebSocket base URL set to: $_wsBaseUrl');
  }

  // Realtime data getters
  Map<String, dynamic> get latestSensorData => _latestSensorData;
  Map<String, dynamic> get irrigationStatus => _irrigationStatus;
  List<Map<String, dynamic>> get recentAlerts => _recentAlerts;

  // Stream getters
  Stream<Map<String, dynamic>> get sensorDataStream =>
      _sensorDataController.stream;
  Stream<Map<String, dynamic>> get weatherDataStream =>
      _weatherDataController.stream;
  Stream<Map<String, dynamic>> get alertStream => _alertController.stream;
  Stream<Map<String, dynamic>> get irrigationDataStream =>
      _irrigationDataController.stream;

  // Connect to WebSocket (works on web and io using WebSocketChannel.connect)
  Future<void> connect() async {
    try {
      if (_isConnected) return;

      // If mock mode is enabled, start fake stream and simulate connection
      if (_mockMode) {
        _startFakeStream();
        _isConnected = true;
        notifyListeners();
        return;
      }

      // Compute effective URL
      String wsBase = _wsBaseUrl;
      if (kIsWeb) {
        // If running on web during development, default to backend at 192.168.221.141:8000
        // If deployed behind same origin, you can set updateBaseUrl accordingly
        final scheme = Uri.base.scheme == 'https' ? 'wss' : 'ws';
        if (Uri.base.host.isNotEmpty &&
            Uri.base.host != 'localhost' &&
            Uri.base.host != '127.0.0.1') {
          // Same host deployment fallback (no explicit port to rely on reverse proxy)
          wsBase = '$scheme://${Uri.base.host}/ws';
        } else {
          wsBase = '$scheme://192.168.221.141:8000/ws';
        }
      }
      final url = Uri.parse('$wsBase/$_clientId');
      _channel = WebSocketChannel.connect(url);

      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDisconnected,
      );

      _isConnected = true;
      notifyListeners();

      // Send initial ping and start periodic keepalive pings
      _sendPing();
      _pingTimer?.cancel();
      _pingTimer =
          Timer.periodic(const Duration(seconds: 30), (_) => _sendPing());

      // Auto-subscribe to common topics so UI starts receiving updates
      subscribeToTopics(const [
        'sensor_update',
        'weather_update',
        'irrigation_update',
        'new_alert'
      ]);
    } catch (e) {
      _isConnected = false;
      notifyListeners();
      // ignore: avoid_print
      print('WebSocket connection error: $e');
    }
  }

  // Disconnect from WebSocket
  void disconnect() {
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _isConnected = false;
    _pingTimer?.cancel();
    if (_mockMode) {
      _stopFakeStream();
    }
    notifyListeners();
  }

  // Public send (for UI callers)
  void sendMessage(Map<String, dynamic> message) => _sendMessage(message);

  // Internal send helper
  void _sendMessage(Map<String, dynamic> message) {
    if (_channel == null) return;
    try {
      _channel!.sink.add(json.encode(message));
    } catch (e) {
      // ignore: avoid_print
      print('Error sending WebSocket message: $e');
    }
  }

  // Incoming messages handler
  void _onMessage(dynamic message) {
    try {
      final data = message is String
          ? json.decode(message)
          : message as Map<String, dynamic>;
      _handleMessage(data);

      for (final listener in _messageListeners) {
        listener(data);
      }

      notifyListeners();
    } catch (e) {
      // ignore: avoid_print
      print('Error parsing WebSocket message: $e');
    }
  }

  void _handleMessage(Map<String, dynamic> data) {
    switch (data['type']) {
      case 'connection':
        break;
      case 'pong':
        break;
      case 'sensor_update':
        _handleSensorUpdate(data);
        break;
      case 'weather_update':
        _handleWeatherUpdate(data);
        break;
      case 'irrigation_started':
      case 'irrigation_stopped':
      case 'irrigation_update':
        _handleIrrigationUpdate(data);
        break;
      case 'new_alert':
        _handleNewAlert(data);
        break;
      case 'alert_acknowledged':
      case 'alert_resolved':
        _handleAlertUpdate(data);
        break;
      case 'crop_created':
      case 'crop_updated':
        _handleCropUpdate(data);
        break;
      default:
        // ignore: avoid_print
        print('Unknown message type: ${data['type']}');
    }
  }

  void _handleSensorUpdate(Map<String, dynamic> data) {
    _latestSensorData = {
      'pod_id': data['pod_id'],
      'data': data['data'],
      'timestamp': data['timestamp'],
    };
    _sensorDataController.add(_latestSensorData);
  }

  void _handleWeatherUpdate(Map<String, dynamic> data) {
    final weatherData = {
      'temperature': data['temperature'],
      'humidity': data['humidity'],
      'pressure': data['pressure'],
      'timestamp': data['timestamp'],
    };
    _weatherDataController.add(weatherData);
  }

  void _handleIrrigationUpdate(Map<String, dynamic> data) {
    _irrigationStatus = {
      'type': data['type'],
      'valve_ids': data['valve_ids'] ?? [],
      'status': data['status'] ??
          (data['type']?.toString().replaceAll('irrigation_', '')),
      'timestamp': data['timestamp'],
      'initiated_by': data['initiated_by'] ?? data['user_id'],
      'duration': data['duration'] ?? data['duration_minutes'],
    };
    _irrigationDataController.add(_irrigationStatus);
  }

  void _handleNewAlert(Map<String, dynamic> data) {
    final alertData = {
      'alert_id': data['alert_id'],
      'alert_type': data['alert_type'],
      'severity': data['severity'],
      'title': data['title'],
      'farmer_id': data['farmer_id'],
      'timestamp': data['timestamp'],
    };
    _recentAlerts.insert(0, alertData);
    _alertController.add(alertData);
    if (_recentAlerts.length > 50) {
      _recentAlerts = _recentAlerts.take(50).toList();
    }
  }

  void _handleAlertUpdate(Map<String, dynamic> data) {
    final alertId = data['alert_id'];
    final idx = _recentAlerts.indexWhere((a) => a['alert_id'] == alertId);
    if (idx != -1) {
      _recentAlerts[idx]['status'] =
          data['type']?.toString().replaceAll('alert_', '');
      _recentAlerts[idx]['updated_at'] = data['timestamp'];
    }
  }

  void _handleCropUpdate(Map<String, dynamic> data) {
    // Currently only logging; extend if UI needs crop updates via WS
    // ignore: avoid_print
    print(
        'Crop ${data['type']?.toString().replaceAll('crop_', '')}: ${data['crop_name'] ?? data['crop_id']}');
  }

  void _onError(error) {
    // ignore: avoid_print
    print('WebSocket error: $error');
    _isConnected = false;
    _pingTimer?.cancel();
    notifyListeners();
    Future.delayed(const Duration(seconds: 5), () {
      if (!_isConnected) {
        connect();
      }
    });
  }

  void _onDisconnected() {
    // ignore: avoid_print
    print('WebSocket disconnected');
    _isConnected = false;
    _pingTimer?.cancel();
    notifyListeners();
    Future.delayed(const Duration(seconds: 3), () {
      if (!_isConnected) {
        connect();
      }
    });
  }

  void _sendPing() {
    _sendMessage({
      'type': 'ping',
      'client_id': _clientId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void sendIrrigationCommand({
    required String command, // start, stop, pause, resume
    required List<String> valveIds,
    int? duration,
    double? flowRate,
  }) {
    _sendMessage({
      'type': 'irrigation_command',
      'command': command,
      'valve_ids': valveIds,
      'duration': duration,
      'flow_rate': flowRate,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void subscribeToTopics(List<String> topics) {
    _sendMessage({
      'type': 'subscribe',
      'topics': topics,
      'client_id': _clientId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void sendSensorData({
    required String podId,
    required Map<String, dynamic> sensorData,
  }) {
    _sendMessage({
      'type': 'sensor_data',
      'pod_id': podId,
      'data': sensorData,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void addMessageListener(Function(Map<String, dynamic>) listener) {
    _messageListeners.add(listener);
  }

  void removeMessageListener(Function(Map<String, dynamic>) listener) {
    _messageListeners.remove(listener);
  }

  Map<String, dynamic> getConnectionStats() {
    return {
      'is_connected': _isConnected,
      'client_id': _clientId,
      'sensor_updates_received': _latestSensorData.isNotEmpty ? 1 : 0,
      'irrigation_updates_received': _irrigationStatus.isNotEmpty ? 1 : 0,
      'alerts_received': _recentAlerts.length,
      'last_sensor_update': _latestSensorData['timestamp'],
      'last_irrigation_update': _irrigationStatus['timestamp'],
    };
  }

  void clearCache() {
    _latestSensorData.clear();
    _irrigationStatus.clear();
    _recentAlerts.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _sensorDataController.close();
    _weatherDataController.close();
    _alertController.close();
    _irrigationDataController.close();
    disconnect();
    _messageListeners.clear();
    _pingTimer?.cancel();
    super.dispose();
  }

  // Mock mode API
  void setMockMode(bool enabled) {
    if (_mockMode == enabled) return;
    _mockMode = enabled;
    if (_mockMode) {
      // Switch to fake stream
      _stopWs();
      _startFakeStream();
      _isConnected = true; // Present as connected for UI purposes
    } else {
      // Stop fake and optionally reconnect real WS
      _stopFakeStream();
      _isConnected = false;
    }
    notifyListeners();
  }

  void _startFakeStream() {
    _fake ??= FakeDataService();
    _fakeSub?.cancel();
    _fakeSub = _fake!.fakeDataStream.listen((event) {
      // Reuse the same handler as WS
      _handleMessage(event);
      notifyListeners();
    });
  }

  void _stopFakeStream() {
    _fakeSub?.cancel();
    _fakeSub = null;
  }

  void _stopWs() {
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _pingTimer?.cancel();
  }
}
