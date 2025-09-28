import 'package:flutter/material.dart';

class WaterTankModel {
  final String id;
  final String tankId;
  final String tankName;
  final TankType type;
  final double capacityLiters;
  final double currentLevelLiters;
  final double levelPercentage;
  final TankStatus status;
  final Location location;
  final DateTime lastUpdated;
  final List<WaterLevelReading> readings;

  WaterTankModel({
    required this.id,
    required this.tankId,
    required this.tankName,
    required this.type,
    required this.capacityLiters,
    required this.currentLevelLiters,
    required this.levelPercentage,
    required this.status,
    required this.location,
    required this.lastUpdated,
    required this.readings,
  });

  factory WaterTankModel.fromJson(Map<String, dynamic> json) {
    return WaterTankModel(
      id: json['_id'] ?? '',
      tankId: json['tank_id'] ?? '',
      tankName: json['tank_name'] ?? '',
      type: TankType.fromString(json['type'] ?? 'storage'),
      capacityLiters: (json['capacity_liters'] ?? 0).toDouble(),
      currentLevelLiters: (json['current_level_liters'] ?? 0).toDouble(),
      levelPercentage: (json['level_percentage'] ?? 0).toDouble(),
      status: TankStatus.fromString(json['status'] ?? 'normal'),
      location: Location.fromJson(json['location'] ?? {}),
      lastUpdated:
          DateTime.tryParse(json['last_updated'] ?? '') ?? DateTime.now(),
      readings: (json['readings'] as List<dynamic>? ?? [])
          .map((e) => WaterLevelReading.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'tank_id': tankId,
      'tank_name': tankName,
      'type': type.value,
      'capacity_liters': capacityLiters,
      'current_level_liters': currentLevelLiters,
      'level_percentage': levelPercentage,
      'status': status.value,
      'location': location.toJson(),
      'last_updated': lastUpdated.toIso8601String(),
      'readings': readings.map((e) => e.toJson()).toList(),
    };
  }

  String get levelDisplay => '${levelPercentage.toInt()}%';
  String get volumeDisplay =>
      '${currentLevelLiters.toStringAsFixed(0)}L / ${capacityLiters.toStringAsFixed(0)}L';
  String get statusDisplay => status.displayName;

  bool get isLow => levelPercentage < 20;
  bool get isCritical => levelPercentage < 10;
  bool get isFull => levelPercentage > 95;

  Color get statusColor {
    if (isCritical) return const Color(0xFFD32F2F); // Red
    if (isLow) return const Color(0xFFFF9800); // Orange
    if (isFull) return const Color(0xFF4CAF50); // Green
    return const Color(0xFF2196F3); // Blue
  }
}

class WaterLevelReading {
  final DateTime timestamp;
  final double levelLiters;
  final double levelPercentage;
  final double temperature;
  final double ph;
  final String source;

  WaterLevelReading({
    required this.timestamp,
    required this.levelLiters,
    required this.levelPercentage,
    required this.temperature,
    required this.ph,
    required this.source,
  });

  factory WaterLevelReading.fromJson(Map<String, dynamic> json) {
    return WaterLevelReading(
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      levelLiters: (json['level_liters'] ?? 0).toDouble(),
      levelPercentage: (json['level_percentage'] ?? 0).toDouble(),
      temperature: (json['temperature'] ?? 0).toDouble(),
      ph: (json['ph'] ?? 7.0).toDouble(),
      source: json['source'] ?? 'sensor',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'level_liters': levelLiters,
      'level_percentage': levelPercentage,
      'temperature': temperature,
      'ph': ph,
      'source': source,
    };
  }
}

class RainwaterHarvestingModel {
  final String id;
  final String systemId;
  final String systemName;
  final Location location;
  final double collectionAreaSqm;
  final double dailyCollectionLiters;
  final double monthlyCollectionLiters;
  final double totalCollectedLiters;
  final List<String> connectedTanks;
  final RainHarvestingStatus status;
  final DateTime lastRainfall;
  final double lastRainfallAmount;
  final List<RainfallReading> rainfallHistory;

  RainwaterHarvestingModel({
    required this.id,
    required this.systemId,
    required this.systemName,
    required this.location,
    required this.collectionAreaSqm,
    required this.dailyCollectionLiters,
    required this.monthlyCollectionLiters,
    required this.totalCollectedLiters,
    required this.connectedTanks,
    required this.status,
    required this.lastRainfall,
    required this.lastRainfallAmount,
    required this.rainfallHistory,
  });

  factory RainwaterHarvestingModel.fromJson(Map<String, dynamic> json) {
    return RainwaterHarvestingModel(
      id: json['_id'] ?? '',
      systemId: json['system_id'] ?? '',
      systemName: json['system_name'] ?? '',
      location: Location.fromJson(json['location'] ?? {}),
      collectionAreaSqm: (json['collection_area_sqm'] ?? 0).toDouble(),
      dailyCollectionLiters: (json['daily_collection_liters'] ?? 0).toDouble(),
      monthlyCollectionLiters:
          (json['monthly_collection_liters'] ?? 0).toDouble(),
      totalCollectedLiters: (json['total_collected_liters'] ?? 0).toDouble(),
      connectedTanks: List<String>.from(json['connected_tanks'] ?? []),
      status: RainHarvestingStatus.fromString(json['status'] ?? 'active'),
      lastRainfall:
          DateTime.tryParse(json['last_rainfall'] ?? '') ?? DateTime.now(),
      lastRainfallAmount: (json['last_rainfall_amount'] ?? 0).toDouble(),
      rainfallHistory: (json['rainfall_history'] as List<dynamic>? ?? [])
          .map((e) => RainfallReading.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'system_id': systemId,
      'system_name': systemName,
      'location': location.toJson(),
      'collection_area_sqm': collectionAreaSqm,
      'daily_collection_liters': dailyCollectionLiters,
      'monthly_collection_liters': monthlyCollectionLiters,
      'total_collected_liters': totalCollectedLiters,
      'connected_tanks': connectedTanks,
      'status': status.value,
      'last_rainfall': lastRainfall.toIso8601String(),
      'last_rainfall_amount': lastRainfallAmount,
      'rainfall_history': rainfallHistory.map((e) => e.toJson()).toList(),
    };
  }

  String get dailyCollectionDisplay =>
      '${dailyCollectionLiters.toStringAsFixed(1)}L';
  String get monthlyCollectionDisplay =>
      '${monthlyCollectionLiters.toStringAsFixed(0)}L';
  String get lastRainfallDisplay =>
      '${lastRainfallAmount.toStringAsFixed(1)}mm';
  String get statusDisplay => status.displayName;

  bool get hasRecentRainfall =>
      DateTime.now().difference(lastRainfall).inHours < 24;
  bool get isCollecting => status == RainHarvestingStatus.collecting;
}

class RainfallReading {
  final DateTime timestamp;
  final double amountMm;
  final double intensityMmPerHour;
  final int durationMinutes;
  final double collectedLiters;
  final String source;

  RainfallReading({
    required this.timestamp,
    required this.amountMm,
    required this.intensityMmPerHour,
    required this.durationMinutes,
    required this.collectedLiters,
    required this.source,
  });

  factory RainfallReading.fromJson(Map<String, dynamic> json) {
    return RainfallReading(
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      amountMm: (json['amount_mm'] ?? 0).toDouble(),
      intensityMmPerHour: (json['intensity_mm_per_hour'] ?? 0).toDouble(),
      durationMinutes: json['duration_minutes'] ?? 0,
      collectedLiters: (json['collected_liters'] ?? 0).toDouble(),
      source: json['source'] ?? 'rain_sensor',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'amount_mm': amountMm,
      'intensity_mm_per_hour': intensityMmPerHour,
      'duration_minutes': durationMinutes,
      'collected_liters': collectedLiters,
      'source': source,
    };
  }
}

// Location model (if not already defined elsewhere)
class Location {
  final double latitude;
  final double longitude;
  final String address;
  final double elevation;

  Location({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.elevation,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      address: json['address'] ?? '',
      elevation: (json['elevation'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'elevation': elevation,
    };
  }
}

// Enums
enum TankType {
  storage('storage', 'Storage Tank'),
  rainwater('rainwater', 'Rainwater Tank'),
  borewell('borewell', 'Borewell Tank'),
  river('river', 'River Water Tank');

  const TankType(this.value, this.displayName);
  final String value;
  final String displayName;

  static TankType fromString(String value) {
    return TankType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => TankType.storage,
    );
  }
}

enum TankStatus {
  normal('normal', 'Normal'),
  low('low', 'Low Level'),
  critical('critical', 'Critical Level'),
  full('full', 'Full'),
  maintenance('maintenance', 'Maintenance'),
  error('error', 'Error');

  const TankStatus(this.value, this.displayName);
  final String value;
  final String displayName;

  static TankStatus fromString(String value) {
    return TankStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => TankStatus.normal,
    );
  }
}

enum RainHarvestingStatus {
  active('active', 'Active'),
  collecting('collecting', 'Collecting'),
  idle('idle', 'Idle'),
  maintenance('maintenance', 'Maintenance'),
  error('error', 'Error');

  const RainHarvestingStatus(this.value, this.displayName);
  final String value;
  final String displayName;

  static RainHarvestingStatus fromString(String value) {
    return RainHarvestingStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => RainHarvestingStatus.idle,
    );
  }
}
