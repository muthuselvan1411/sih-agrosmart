// Backend-aligned data models for AgriSmart IoT System

class ZoneSensorData {
  final String zone;
  final double moisture;
  final double temperature;
  final double humidity;
  final double waterLevel;
  final bool rain;
  final String valveStatus;
  final DateTime timestamp;

  ZoneSensorData({
    required this.zone,
    required this.moisture,
    required this.temperature,
    required this.humidity,
    required this.waterLevel,
    required this.rain,
    required this.valveStatus,
    required this.timestamp,
  });

  factory ZoneSensorData.fromJson(Map<String, dynamic> json) {
    return ZoneSensorData(
      zone: json['zone'] ?? '',
      moisture: (json['moisture'] ?? 0).toDouble(),
      temperature: (json['temperature'] ?? 0).toDouble(),
      humidity: (json['humidity'] ?? 0).toDouble(),
      waterLevel: (json['water_level'] ?? 0).toDouble(),
      rain: json['rain'] ?? false,
      valveStatus: json['valve_status'] ?? 'closed',
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
    );
  }

  // Helper methods for UI
  String get moistureDisplay => '${moisture.toInt()}%';
  String get temperatureDisplay => '${temperature.toInt()}°C';
  String get humidityDisplay => '${humidity.toInt()}%';
  String get waterLevelDisplay => '${waterLevel.toInt()}%';

  bool get needsIrrigation => moisture < 30;
  bool get isValveOpen => valveStatus.toLowerCase() == 'open';

  String get statusText {
    if (isValveOpen) return 'Irrigating';
    if (needsIrrigation) return 'Needs Water';
    return 'Good';
  }
}

class CropInfo {
  final String name;
  final String variety;
  final String plotId;
  final double areaHectares;
  final DateTime plantingDate;
  final DateTime expectedHarvestDate;
  final String podId;
  final String? notes;

  CropInfo({
    required this.name,
    required this.variety,
    required this.plotId,
    required this.areaHectares,
    required this.plantingDate,
    required this.expectedHarvestDate,
    required this.podId,
    this.notes,
  });

  factory CropInfo.fromJson(Map<String, dynamic> json) {
    return CropInfo(
      name: json['name'] ?? '',
      variety: json['variety'] ?? '',
      plotId: json['plot_id'] ?? '',
      areaHectares: (json['area_hectares'] ?? 0).toDouble(),
      plantingDate:
          DateTime.tryParse(json['planting_date'] ?? '') ?? DateTime.now(),
      expectedHarvestDate:
          DateTime.tryParse(json['expected_harvest_date'] ?? '') ??
              DateTime.now(),
      podId: json['pod_id'] ?? '',
      notes: json['notes'],
    );
  }

  String get areaDisplay => '${areaHectares.toStringAsFixed(1)} ha';
  int get daysToHarvest =>
      expectedHarvestDate.difference(DateTime.now()).inDays;
  String get harvestDisplay =>
      daysToHarvest > 0 ? '$daysToHarvest days' : 'Ready';
}

class IrrigationStatus {
  final String zoneId;
  final String action;
  final bool success;
  final String status;
  final int? durationMinutes;
  final double? flowRate;

  IrrigationStatus({
    required this.zoneId,
    required this.action,
    required this.success,
    required this.status,
    this.durationMinutes,
    this.flowRate,
  });

  factory IrrigationStatus.fromJson(Map<String, dynamic> json) {
    return IrrigationStatus(
      zoneId: json['zone_id'] ?? '',
      action: json['action'] ?? '',
      success: json['success'] ?? false,
      status: json['status'] ?? '',
      durationMinutes: json['duration_minutes'],
      flowRate: json['flow_rate']?.toDouble(),
    );
  }
}

class FarmerDashboard {
  final String farmerId;
  final List<ZoneSensorData> zones;
  final List<CropInfo> crops;
  final List<String> alerts;
  final DateTime lastUpdated;

  FarmerDashboard({
    required this.farmerId,
    required this.zones,
    required this.crops,
    required this.alerts,
    required this.lastUpdated,
  });

  factory FarmerDashboard.fromJson(Map<String, dynamic> json) {
    return FarmerDashboard(
      farmerId: json['farmer_id'] ?? '',
      zones: (json['zones'] as List<dynamic>? ?? [])
          .map((e) => ZoneSensorData.fromJson(e))
          .toList(),
      crops: (json['crops'] as List<dynamic>? ?? [])
          .map((e) => CropInfo.fromJson(e))
          .toList(),
      alerts: List<String>.from(json['alerts'] ?? []),
      lastUpdated:
          DateTime.tryParse(json['last_updated'] ?? '') ?? DateTime.now(),
    );
  }

  int get totalZones => zones.length;
  int get activeIrrigation => zones.where((z) => z.isValveOpen).length;
  int get zonesNeedingWater => zones.where((z) => z.needsIrrigation).length;
}
