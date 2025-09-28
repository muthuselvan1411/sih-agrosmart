import 'package:flutter/material.dart';

/// Zone-based sensor data model matching the IoT system architecture
class ZoneSensorData {
  final String zone;
  final double moisture;
  final double temperature;
  final double humidity;
  final double level;
  final bool rain;
  final DateTime timestamp;
  final String? nodeId;
  final bool isOnline;

  ZoneSensorData({
    required this.zone,
    required this.moisture,
    required this.temperature,
    required this.humidity,
    required this.level,
    required this.rain,
    required this.timestamp,
    this.nodeId,
    this.isOnline = true,
  });

  factory ZoneSensorData.fromJson(Map<String, dynamic> json) {
    return ZoneSensorData(
      zone: json['zone'] ?? '',
      moisture: (json['moisture'] ?? 0).toDouble(),
      temperature: (json['temperature'] ?? 0).toDouble(),
      humidity: (json['humidity'] ?? 0).toDouble(),
      level: (json['level'] ?? 0).toDouble(),
      rain: json['rain'] ?? false,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      nodeId: json['node_id'],
      isOnline: json['is_online'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'zone': zone,
      'moisture': moisture,
      'temperature': temperature,
      'humidity': humidity,
      'level': level,
      'rain': rain,
      'timestamp': timestamp.toIso8601String(),
      'node_id': nodeId,
      'is_online': isOnline,
    };
  }

  // Display formatters
  String get moistureDisplay => '${moisture.toInt()}%';
  String get temperatureDisplay => '${temperature.toInt()}°C';
  String get humidityDisplay => '${humidity.toInt()}%';
  String get levelDisplay => '${level.toInt()}%';
  String get rainDisplay => rain ? 'Yes' : 'No';

  // Status indicators
  bool get needsIrrigation => moisture < 30; // Below 30% needs water
  bool get isCriticalMoisture => moisture < 20; // Critical level
  bool get isGoodMoisture => moisture >= 40 && moisture <= 70; // Optimal range
  bool get isHighTemperature => temperature > 35; // Too hot
  bool get isLowWaterLevel => level < 20; // Tank/pod water low

  Color get moistureColor {
    if (isCriticalMoisture) return const Color(0xFFD32F2F); // Red
    if (needsIrrigation) return const Color(0xFFFF9800); // Orange
    if (isGoodMoisture) return const Color(0xFF4CAF50); // Green
    return const Color(0xFF2196F3); // Blue (too wet)
  }

  Color get temperatureColor {
    if (temperature < 18) return const Color(0xFF2196F3); // Blue (cold)
    if (temperature > 35) return const Color(0xFFD32F2F); // Red (hot)
    return const Color(0xFF4CAF50); // Green (optimal)
  }

  Color get levelColor {
    if (level < 10) return const Color(0xFFD32F2F); // Red (critical)
    if (level < 20) return const Color(0xFFFF9800); // Orange (low)
    return const Color(0xFF4CAF50); // Green (good)
  }
}

/// Valve control model for each zone
class ZoneValveControl {
  final String zone;
  final String valveId;
  final String nodeId;
  final ValveState state;
  final bool isAutoMode;
  final DateTime? lastAction;
  final int? scheduledDuration; // minutes
  final double flowRate; // L/min
  final double totalWaterUsed; // Liters today
  final bool isOnline;

  ZoneValveControl({
    required this.zone,
    required this.valveId,
    required this.nodeId,
    required this.state,
    required this.isAutoMode,
    this.lastAction,
    this.scheduledDuration,
    this.flowRate = 0.0,
    this.totalWaterUsed = 0.0,
    this.isOnline = true,
  });

  factory ZoneValveControl.fromJson(Map<String, dynamic> json) {
    return ZoneValveControl(
      zone: json['zone'] ?? '',
      valveId: json['valve_id'] ?? '',
      nodeId: json['node_id'] ?? '',
      state: ValveState.fromString(json['state'] ?? 'closed'),
      isAutoMode: json['is_auto_mode'] ?? false,
      lastAction: json['last_action'] != null
          ? DateTime.tryParse(json['last_action'])
          : null,
      scheduledDuration: json['scheduled_duration'],
      flowRate: (json['flow_rate'] ?? 0).toDouble(),
      totalWaterUsed: (json['total_water_used'] ?? 0).toDouble(),
      isOnline: json['is_online'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'zone': zone,
      'valve_id': valveId,
      'node_id': nodeId,
      'state': state.value,
      'is_auto_mode': isAutoMode,
      'last_action': lastAction?.toIso8601String(),
      'scheduled_duration': scheduledDuration,
      'flow_rate': flowRate,
      'total_water_used': totalWaterUsed,
      'is_online': isOnline,
    };
  }

  String get stateDisplay => state.displayName;
  String get modeDisplay => isAutoMode ? 'Auto' : 'Manual';
  String get flowRateDisplay => '${flowRate.toStringAsFixed(1)} L/min';
  String get waterUsedDisplay => '${totalWaterUsed.toStringAsFixed(1)}L';

  bool get isActive => state == ValveState.open || state == ValveState.opening;
  bool get canControl => isOnline && state != ValveState.error;

  Color get stateColor {
    switch (state) {
      case ValveState.open:
        return const Color(0xFF4CAF50); // Green
      case ValveState.opening:
        return const Color(0xFF2196F3); // Blue
      case ValveState.closed:
        return const Color(0xFF757575); // Gray
      case ValveState.closing:
        return const Color(0xFFFF9800); // Orange
      case ValveState.error:
        return const Color(0xFFD32F2F); // Red
    }
  }
}

/// Arduino node status model
class ArduinoNodeStatus {
  final String nodeId;
  final String zone;
  final bool isOnline;
  final double batteryLevel;
  final int signalStrength; // RSSI
  final DateTime lastSeen;
  final String firmwareVersion;
  final List<String> connectedSensors;
  final NodeMode mode;

  ArduinoNodeStatus({
    required this.nodeId,
    required this.zone,
    required this.isOnline,
    required this.batteryLevel,
    required this.signalStrength,
    required this.lastSeen,
    required this.firmwareVersion,
    required this.connectedSensors,
    required this.mode,
  });

  factory ArduinoNodeStatus.fromJson(Map<String, dynamic> json) {
    return ArduinoNodeStatus(
      nodeId: json['node_id'] ?? '',
      zone: json['zone'] ?? '',
      isOnline: json['is_online'] ?? false,
      batteryLevel: (json['battery_level'] ?? 0).toDouble(),
      signalStrength: json['signal_strength'] ?? -100,
      lastSeen: DateTime.tryParse(json['last_seen'] ?? '') ?? DateTime.now(),
      firmwareVersion: json['firmware_version'] ?? '1.0.0',
      connectedSensors: List<String>.from(json['connected_sensors'] ?? []),
      mode: NodeMode.fromString(json['mode'] ?? 'auto'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'node_id': nodeId,
      'zone': zone,
      'is_online': isOnline,
      'battery_level': batteryLevel,
      'signal_strength': signalStrength,
      'last_seen': lastSeen.toIso8601String(),
      'firmware_version': firmwareVersion,
      'connected_sensors': connectedSensors,
      'mode': mode.value,
    };
  }

  String get batteryDisplay => '${batteryLevel.toInt()}%';
  String get signalDisplay => '${signalStrength}dBm';
  String get modeDisplay => mode.displayName;

  bool get isLowBattery => batteryLevel < 20;
  bool get isWeakSignal => signalStrength < -80;
  bool get needsAttention => !isOnline || isLowBattery || isWeakSignal;

  Color get statusColor {
    if (!isOnline) return const Color(0xFFD32F2F); // Red
    if (needsAttention) return const Color(0xFFFF9800); // Orange
    return const Color(0xFF4CAF50); // Green
  }
}

/// Gateway status model (Raspberry Pi)
class GatewayStatus {
  final String gatewayId;
  final bool isOnline;
  final DateTime lastSeen;
  final int connectedNodes;
  final double cpuUsage;
  final double memoryUsage;
  final double temperature;
  final String networkInterface; // LoRa, Wi-Fi, etc.
  final int packetsReceived;
  final int packetsSent;

  GatewayStatus({
    required this.gatewayId,
    required this.isOnline,
    required this.lastSeen,
    required this.connectedNodes,
    required this.cpuUsage,
    required this.memoryUsage,
    required this.temperature,
    required this.networkInterface,
    required this.packetsReceived,
    required this.packetsSent,
  });

  factory GatewayStatus.fromJson(Map<String, dynamic> json) {
    return GatewayStatus(
      gatewayId: json['gateway_id'] ?? '',
      isOnline: json['is_online'] ?? false,
      lastSeen: DateTime.tryParse(json['last_seen'] ?? '') ?? DateTime.now(),
      connectedNodes: json['connected_nodes'] ?? 0,
      cpuUsage: (json['cpu_usage'] ?? 0).toDouble(),
      memoryUsage: (json['memory_usage'] ?? 0).toDouble(),
      temperature: (json['temperature'] ?? 0).toDouble(),
      networkInterface: json['network_interface'] ?? 'LoRa',
      packetsReceived: json['packets_received'] ?? 0,
      packetsSent: json['packets_sent'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'gateway_id': gatewayId,
      'is_online': isOnline,
      'last_seen': lastSeen.toIso8601String(),
      'connected_nodes': connectedNodes,
      'cpu_usage': cpuUsage,
      'memory_usage': memoryUsage,
      'temperature': temperature,
      'network_interface': networkInterface,
      'packets_received': packetsReceived,
      'packets_sent': packetsSent,
    };
  }

  String get cpuDisplay => '${cpuUsage.toInt()}%';
  String get memoryDisplay => '${memoryUsage.toInt()}%';
  String get temperatureDisplay => '${temperature.toInt()}°C';

  bool get isHealthy =>
      isOnline && cpuUsage < 80 && memoryUsage < 80 && temperature < 70;

  Color get statusColor {
    if (!isOnline) return const Color(0xFFD32F2F); // Red
    if (!isHealthy) return const Color(0xFFFF9800); // Orange
    return const Color(0xFF4CAF50); // Green
  }
}

// Enums
enum ValveState {
  open('open', 'Open'),
  closed('closed', 'Closed'),
  opening('opening', 'Opening'),
  closing('closing', 'Closing'),
  error('error', 'Error');

  const ValveState(this.value, this.displayName);
  final String value;
  final String displayName;

  static ValveState fromString(String value) {
    return ValveState.values.firstWhere(
      (state) => state.value == value,
      orElse: () => ValveState.closed,
    );
  }
}

enum NodeMode {
  auto('auto', 'Auto'),
  manual('manual', 'Manual'),
  maintenance('maintenance', 'Maintenance'),
  sleep('sleep', 'Sleep');

  const NodeMode(this.value, this.displayName);
  final String value;
  final String displayName;

  static NodeMode fromString(String value) {
    return NodeMode.values.firstWhere(
      (mode) => mode.value == value,
      orElse: () => NodeMode.auto,
    );
  }
}
