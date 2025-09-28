import 'dart:async';
import 'dart:math';

class FakeDataService {
  static final Random _random = Random();

  /// Stream that emits fake sensor data periodically
  Stream<Map<String, dynamic>> get fakeDataStream {
    return Stream.periodic(const Duration(seconds: 3), (count) {
      return generateFakeSensorData();
    });
  }

  /// Generate fake sensor data
  static Map<String, dynamic> generateFakeSensorData() {
    return {
      'type': 'sensor_data',
      'timestamp': DateTime.now().toIso8601String(),
      'soil_moisture': _random.nextDouble() * 100, // 0-100%
      'temperature': 20 + _random.nextDouble() * 15, // 20-35°C
      'humidity': 40 + _random.nextDouble() * 40, // 40-80%
      'ph_level': 6.0 + _random.nextDouble() * 2, // 6.0-8.0
      'light_intensity': _random.nextDouble() * 1000, // 0-1000 lux
      'conductivity': 100 + _random.nextDouble() * 500, // 100-600 μS/cm
    };
  }

  /// Generate fake weather data
  static Map<String, dynamic> generateFakeWeatherData() {
    final conditions = ['sunny', 'partly_cloudy', 'cloudy', 'rainy'];
    return {
      'type': 'weather_data',
      'timestamp': DateTime.now().toIso8601String(),
      'condition': conditions[_random.nextInt(conditions.length)],
      'temperature': 18 + _random.nextDouble() * 20, // 18-38°C
      'humidity': 30 + _random.nextDouble() * 50, // 30-80%
      'wind_speed': _random.nextDouble() * 15, // 0-15 km/h
      'precipitation_chance': _random.nextDouble() * 100, // 0-100%
      'uv_index': _random.nextInt(11), // 0-10
    };
  }

  /// Generate fake irrigation status
  static Map<String, dynamic> generateFakeIrrigationStatus() {
    return {
      'type': 'irrigation_status',
      'timestamp': DateTime.now().toIso8601String(),
      'pod_id': 'POD_${_random.nextInt(5) + 1}',
      'valve_status': _random.nextBool() ? 'open' : 'closed',
      'water_flow_rate': _random.nextDouble() * 50, // 0-50 L/min
      'pressure': 1.0 + _random.nextDouble() * 2.0, // 1.0-3.0 bar
      'duration_remaining': _random.nextInt(60), // 0-60 minutes
    };
  }

  /// Generate fake alert
  static Map<String, dynamic> generateFakeAlert() {
    final types = [
      'low_soil_moisture',
      'high_temperature',
      'system_error',
      'maintenance_required'
    ];
    final severities = ['low', 'medium', 'high', 'critical'];
    final messages = [
      'Soil moisture level is below optimal range',
      'Temperature is too high for current crops',
      'Irrigation system requires attention',
      'Sensor calibration needed',
      'Water pressure is low',
    ];

    return {
      'type': 'alert',
      'timestamp': DateTime.now().toIso8601String(),
      'alert_type': types[_random.nextInt(types.length)],
      'severity': severities[_random.nextInt(severities.length)],
      'message': messages[_random.nextInt(messages.length)],
      'location': 'Field ${_random.nextInt(3) + 1}',
      'acknowledged': false,
      'resolved': false,
    };
  }

  /// Generate fake crop data
  static Map<String, dynamic> generateFakeCropData() {
    final cropTypes = [
      'Tomato',
      'Lettuce',
      'Cucumber',
      'Bell Pepper',
      'Spinach'
    ];
    final stages = [
      'Seed',
      'Germination',
      'Vegetative',
      'Flowering',
      'Fruiting',
      'Harvest'
    ];

    return {
      'type': 'crop_data',
      'timestamp': DateTime.now().toIso8601String(),
      'crop_id': 'CROP_${_random.nextInt(10) + 1}',
      'crop_type': cropTypes[_random.nextInt(cropTypes.length)],
      'growth_stage': stages[_random.nextInt(stages.length)],
      'health_score': 60 + _random.nextDouble() * 40, // 60-100%
      'days_to_harvest': _random.nextInt(90),
      'expected_yield': 50 + _random.nextDouble() * 200, // 50-250 kg
    };
  }

  /// Generate comprehensive fake IoT data
  static Map<String, dynamic> generateFakeIoTData() {
    final dataTypes = [
      'sensor_data',
      'weather_data',
      'irrigation_status',
      'alert',
      'crop_data'
    ];
    final selectedType = dataTypes[_random.nextInt(dataTypes.length)];

    switch (selectedType) {
      case 'sensor_data':
        return generateFakeSensorData();
      case 'weather_data':
        return generateFakeWeatherData();
      case 'irrigation_status':
        return generateFakeIrrigationStatus();
      case 'alert':
        return generateFakeAlert();
      case 'crop_data':
        return generateFakeCropData();
      default:
        return generateFakeSensorData();
    }
  }
}
