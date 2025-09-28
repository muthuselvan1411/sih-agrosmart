class AlertModel {
  final String id;
  final AlertType alertType;
  final AlertSeverity severity;
  final String title;
  final String description;
  final String farmerId;
  final String? cropId;
  final String? podId;
  final Map<String, dynamic> sensorReadings;
  final Map<String, dynamic> thresholdValues;
  final AlertStatus status;
  final NotificationStatus notificationSent;
  final bool autoResolve;
  final int escalationLevel;
  final DateTime createdAt;

  AlertModel({
    required this.id,
    required this.alertType,
    required this.severity,
    required this.title,
    required this.description,
    required this.farmerId,
    this.cropId,
    this.podId,
    required this.sensorReadings,
    required this.thresholdValues,
    required this.status,
    required this.notificationSent,
    required this.autoResolve,
    required this.escalationLevel,
    required this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    return AlertModel(
      id: json['_id'] ?? '',
      alertType: AlertType.fromString(json['alert_type'] ?? 'irrigation'),
      severity: AlertSeverity.fromString(json['severity'] ?? 'low'),
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      farmerId: json['farmer_id'] ?? '',
      cropId: json['crop_id'],
      podId: json['pod_id'],
      sensorReadings: json['sensor_readings'] ?? {},
      thresholdValues: json['threshold_values'] ?? {},
      status: AlertStatus.fromString(json['status'] ?? 'active'),
      notificationSent:
          NotificationStatus.fromJson(json['notification_sent'] ?? {}),
      autoResolve: json['auto_resolve'] ?? false,
      escalationLevel: json['escalation_level'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'alert_type': alertType.value,
      'severity': severity.value,
      'title': title,
      'description': description,
      'farmer_id': farmerId,
      'crop_id': cropId,
      'pod_id': podId,
      'sensor_readings': sensorReadings,
      'threshold_values': thresholdValues,
      'status': status.value,
      'notification_sent': notificationSent.toJson(),
      'auto_resolve': autoResolve,
      'escalation_level': escalationLevel,
      'created_at': createdAt.toIso8601String(),
    };
  }

  String get typeDisplay => alertType.displayName;
  String get severityDisplay => severity.displayName;
  String get statusDisplay => status.displayName;
  String get timeAgo => _getTimeAgo(createdAt);

  bool get isActive => status == AlertStatus.active;
  bool get isCritical => severity == AlertSeverity.critical;
  bool get needsAttention =>
      isActive &&
      (severity == AlertSeverity.high || severity == AlertSeverity.critical);

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}

enum AlertType {
  irrigation('irrigation', 'Irrigation'),
  weather('weather', 'Weather'),
  soilMoisture('soil_moisture', 'Soil Moisture'),
  temperature('temperature', 'Temperature'),
  disease('disease', 'Disease'),
  deviceOffline('device_offline', 'Device Offline');

  const AlertType(this.value, this.displayName);

  final String value;
  final String displayName;

  static AlertType fromString(String value) {
    return AlertType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => AlertType.irrigation,
    );
  }
}

enum AlertSeverity {
  low('low', 'Low'),
  medium('medium', 'Medium'),
  high('high', 'High'),
  critical('critical', 'Critical');

  const AlertSeverity(this.value, this.displayName);

  final String value;
  final String displayName;

  static AlertSeverity fromString(String value) {
    return AlertSeverity.values.firstWhere(
      (severity) => severity.value == value,
      orElse: () => AlertSeverity.low,
    );
  }
}

enum AlertStatus {
  active('active', 'Active'),
  acknowledged('acknowledged', 'Acknowledged'),
  resolved('resolved', 'Resolved');

  const AlertStatus(this.value, this.displayName);

  final String value;
  final String displayName;

  static AlertStatus fromString(String value) {
    return AlertStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => AlertStatus.active,
    );
  }
}

class NotificationStatus {
  final bool websocket;
  final bool email;

  NotificationStatus({
    required this.websocket,
    required this.email,
  });

  factory NotificationStatus.fromJson(Map<String, dynamic> json) {
    return NotificationStatus(
      websocket: json['websocket'] ?? false,
      email: json['email'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'websocket': websocket,
      'email': email,
    };
  }

  bool get allSent => websocket && email;
  bool get anySent => websocket || email;
}
