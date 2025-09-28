class CropModel {
  final String id;
  final String name;
  final String variety;
  final String farmerId;
  final String plotId;
  final Location location;
  final double areaHectares;
  final DateTime? plantingDate;
  final DateTime? expectedHarvestDate;
  final String currentGrowthStage;
  final String podId;
  final SensorData? latestSensorData;
  final List<SensorData> sensorHistory;
  final List<Map<String, dynamic>> irrigationSchedule;
  final String healthStatus;
  final double totalWaterUsed;

  CropModel({
    required this.id,
    required this.name,
    required this.variety,
    required this.farmerId,
    required this.plotId,
    required this.location,
    required this.areaHectares,
    this.plantingDate,
    this.expectedHarvestDate,
    required this.currentGrowthStage,
    required this.podId,
    this.latestSensorData,
    required this.sensorHistory,
    required this.irrigationSchedule,
    required this.healthStatus,
    required this.totalWaterUsed,
  });

  factory CropModel.fromJson(Map<String, dynamic> json) {
    return CropModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      variety: json['variety'] ?? '',
      farmerId: json['farmer_id'] ?? '',
      plotId: json['plot_id'] ?? '',
      location: Location.fromJson(json['location'] ?? {}),
      areaHectares: (json['area_hectares'] ?? 0).toDouble(),
      plantingDate: json['planting_date'] != null
          ? DateTime.tryParse(json['planting_date'])
          : null,
      expectedHarvestDate: json['expected_harvest_date'] != null
          ? DateTime.tryParse(json['expected_harvest_date'])
          : null,
      currentGrowthStage: json['current_growth_stage'] ?? '',
      podId: json['pod_id'] ?? '',
      latestSensorData: json['latest_sensor_data'] != null
          ? SensorData.fromJson(json['latest_sensor_data'])
          : null,
      sensorHistory: (json['sensor_history'] as List<dynamic>? ?? [])
          .map((e) => SensorData.fromJson(e))
          .toList(),
      irrigationSchedule:
          List<Map<String, dynamic>>.from(json['irrigation_schedule'] ?? []),
      healthStatus: json['health_status'] ?? '',
      totalWaterUsed: (json['total_water_used'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'variety': variety,
      'farmer_id': farmerId,
      'plot_id': plotId,
      'location': location.toJson(),
      'area_hectares': areaHectares,
      'planting_date': plantingDate?.toIso8601String(),
      'expected_harvest_date': expectedHarvestDate?.toIso8601String(),
      'current_growth_stage': currentGrowthStage,
      'pod_id': podId,
      'latest_sensor_data': latestSensorData?.toJson(),
      'sensor_history': sensorHistory.map((e) => e.toJson()).toList(),
      'irrigation_schedule': irrigationSchedule,
      'health_status': healthStatus,
      'total_water_used': totalWaterUsed,
    };
  }

  String get displayName => '$name ($variety)';

  bool get isHealthy => healthStatus.toLowerCase() == 'healthy';

  String get waterUsageDisplay => '${totalWaterUsed.toStringAsFixed(1)}L';
}

class SensorData {
  final double soilMoisture;
  final double temperature;
  final double humidity;
  final double phLevel;
  final double lightIntensity;
  final DateTime timestamp;

  SensorData({
    required this.soilMoisture,
    required this.temperature,
    required this.humidity,
    required this.phLevel,
    required this.lightIntensity,
    required this.timestamp,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      soilMoisture: (json['soil_moisture'] ?? 0).toDouble(),
      temperature: (json['temperature'] ?? 0).toDouble(),
      humidity: (json['humidity'] ?? 0).toDouble(),
      phLevel: (json['ph_level'] ?? 0).toDouble(),
      lightIntensity: (json['light_intensity'] ?? 0).toDouble(),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'soil_moisture': soilMoisture,
      'temperature': temperature,
      'humidity': humidity,
      'ph_level': phLevel,
      'light_intensity': lightIntensity,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  String get moistureDisplay => '${soilMoisture.toStringAsFixed(1)}%';
  String get temperatureDisplay => '${temperature.toStringAsFixed(1)}°C';
  String get humidityDisplay => '${humidity.toStringAsFixed(1)}%';
  String get phDisplay => phLevel.toStringAsFixed(1);
}

class Location {
  final double lat;
  final double lng;

  Location({
    required this.lat,
    required this.lng,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      lat: (json['lat'] ?? 0).toDouble(),
      lng: (json['lng'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lat': lat,
      'lng': lng,
    };
  }

  String get display => '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
}
