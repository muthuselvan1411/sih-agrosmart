class AppConstants {
  // API Configuration
  static const String baseUrl = 'http://192.168.221.141:8000/api/v1';
  static const String wsUrl = 'ws://192.168.221.141:8000/ws';

  // API Endpoints
  static const String loginEndpoint = '/farmers/login';
  static const String registerEndpoint = '/farmers/register';
  static const String zonesEndpoint = '/zones';
  static const String sensorsEndpoint = '/sensors';
  static const String irrigationEndpoint = '/irrigation';
  static const String alertsEndpoint = '/alerts';
  static const String cropsEndpoint = '/crops';

  // App Configuration
  static const Duration refreshInterval = Duration(seconds: 30);
  static const int maxRetries = 3;

  // Sensor Thresholds
  static const double criticalMoistureLevel = 20.0;
  static const double optimalMoistureMin = 40.0;
  static const double optimalMoistureMax = 70.0;
  static const double maxTemperature = 35.0;
  static const double minTemperature = 10.0;
  static const double maxHumidity = 90.0;
  static const double minHumidity = 30.0;

  // Colors
  static const int primaryColorValue = 0xFF2E7D32;
  static const int secondaryColorValue = 0xFF4CAF50;
  static const int accentColorValue = 0xFF81C784;
}
