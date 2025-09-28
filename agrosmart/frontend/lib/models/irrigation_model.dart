import 'crop_model.dart';

class IrrigationPodModel {
  final String id;
  final String podId;
  final String deviceName;
  final Location location;
  final String farmerId;
  final int maxValves;
  final double flowRateLpm;
  final PodStatus status;
  final bool isOnline;
  final double batteryLevel;
  final List<String> assignedCrops;
  final List<ValveModel> valves;

  IrrigationPodModel({
    required this.id,
    required this.podId,
    required this.deviceName,
    required this.location,
    required this.farmerId,
    required this.maxValves,
    required this.flowRateLpm,
    required this.status,
    required this.isOnline,
    required this.batteryLevel,
    required this.assignedCrops,
    required this.valves,
  });

  factory IrrigationPodModel.fromJson(Map<String, dynamic> json) {
    return IrrigationPodModel(
      id: json['_id'] ?? '',
      podId: json['pod_id'] ?? '',
      deviceName: json['device_name'] ?? '',
      location: Location.fromJson(json['location'] ?? {}),
      farmerId: json['farmer_id'] ?? '',
      maxValves: json['max_valves'] ?? 0,
      flowRateLpm: (json['flow_rate_lpm'] ?? 0).toDouble(),
      status: PodStatus.fromString(json['status'] ?? 'idle'),
      isOnline: json['is_online'] ?? false,
      batteryLevel: (json['battery_level'] ?? 0).toDouble(),
      assignedCrops: List<String>.from(json['assigned_crops'] ?? []),
      valves: (json['valves'] as List<dynamic>? ?? [])
          .map((e) => ValveModel.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'pod_id': podId,
      'device_name': deviceName,
      'location': location.toJson(),
      'farmer_id': farmerId,
      'max_valves': maxValves,
      'flow_rate_lpm': flowRateLpm,
      'status': status.value,
      'is_online': isOnline,
      'battery_level': batteryLevel,
      'assigned_crops': assignedCrops,
    };
  }

  String get statusDisplay => status.displayName;
  String get batteryDisplay => '${batteryLevel.toInt()}%';
  String get flowRateDisplay => '${flowRateLpm.toStringAsFixed(1)} L/min';

  bool get isLowBattery => batteryLevel < 20;
  bool get needsAttention =>
      !isOnline || isLowBattery || status == PodStatus.error;
}

class ValveModel {
  final String id;
  final String valveId;
  final String podId;
  final int valveNumber;
  final String cropId;
  final ValveStatus status;
  final double flowRate;
  final int totalRuntimeMinutes;
  final double totalWaterUsedLiters;

  ValveModel({
    required this.id,
    required this.valveId,
    required this.podId,
    required this.valveNumber,
    required this.cropId,
    required this.status,
    required this.flowRate,
    required this.totalRuntimeMinutes,
    required this.totalWaterUsedLiters,
  });

  factory ValveModel.fromJson(Map<String, dynamic> json) {
    return ValveModel(
      id: json['_id'] ?? '',
      valveId: json['valve_id'] ?? '',
      podId: json['pod_id'] ?? '',
      valveNumber: json['valve_number'] ?? 0,
      cropId: json['crop_id'] ?? '',
      status: ValveStatus.fromString(json['status'] ?? 'closed'),
      flowRate: (json['flow_rate'] ?? 0).toDouble(),
      totalRuntimeMinutes: json['total_runtime_minutes'] ?? 0,
      totalWaterUsedLiters: (json['total_water_used_liters'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'valve_id': valveId,
      'pod_id': podId,
      'valve_number': valveNumber,
      'crop_id': cropId,
      'status': status.value,
      'flow_rate': flowRate,
      'total_runtime_minutes': totalRuntimeMinutes,
      'total_water_used_liters': totalWaterUsedLiters,
    };
  }

  String get displayName => 'Valve $valveNumber';
  String get statusDisplay => status.displayName;
  String get runtimeDisplay =>
      '${(totalRuntimeMinutes / 60).toStringAsFixed(1)}h';
  String get waterUsageDisplay => '${totalWaterUsedLiters.toStringAsFixed(1)}L';

  bool get isActive => status == ValveStatus.open;
  bool get hasFault => status == ValveStatus.fault;
}

enum PodStatus {
  idle('idle', 'Idle'),
  running('running', 'Running'),
  paused('paused', 'Paused'),
  error('error', 'Error');

  const PodStatus(this.value, this.displayName);

  final String value;
  final String displayName;

  static PodStatus fromString(String value) {
    return PodStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => PodStatus.idle,
    );
  }
}

enum ValveStatus {
  open('open', 'Open'),
  closed('closed', 'Closed'),
  fault('fault', 'Fault');

  const ValveStatus(this.value, this.displayName);

  final String value;
  final String displayName;

  static ValveStatus fromString(String value) {
    return ValveStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => ValveStatus.closed,
    );
  }
}
