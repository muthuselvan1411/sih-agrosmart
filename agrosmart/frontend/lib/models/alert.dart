class Alert {
  final String id;
  final String zoneId;
  final String type;
  final String severity;
  final String message;
  final bool isRead;
  final bool isResolved;
  final DateTime timestamp;
  final Map<String, dynamic>? data;
  final String? description;
  final String? status;
  final DateTime? acknowledgedAt;
  final DateTime? resolvedAt;
  final String? resolutionNotes;
  final List<String>? recommendedActions;

  Alert({
    required this.id,
    required this.zoneId,
    required this.type,
    required this.severity,
    required this.message,
    this.isRead = false,
    this.isResolved = false,
    required this.timestamp,
    this.data,
    this.description,
    this.status,
    this.acknowledgedAt,
    this.resolvedAt,
    this.resolutionNotes,
    this.recommendedActions,
  });

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'] ?? json['_id'] ?? '',
      zoneId: json['zone_id'] ?? '',
      type: json['type'] ?? '',
      severity: json['severity'] ?? 'low',
      message: json['message'] ?? '',
      isRead: json['is_read'] ?? false,
      isResolved: json['is_resolved'] ?? false,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      data: json['data'],
      description: json['description'],
      status: json['status'],
      acknowledgedAt: json['acknowledged_at'] != null
          ? DateTime.parse(json['acknowledged_at'])
          : null,
      resolvedAt: json['resolved_at'] != null
          ? DateTime.parse(json['resolved_at'])
          : null,
      resolutionNotes: json['resolution_notes'],
      recommendedActions: json['recommended_actions'] != null
          ? List<String>.from(json['recommended_actions'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'zone_id': zoneId,
      'type': type,
      'severity': severity,
      'message': message,
      'is_read': isRead,
      'is_resolved': isResolved,
      'timestamp': timestamp.toIso8601String(),
      'data': data,
      'description': description,
      'status': status,
      'acknowledged_at': acknowledgedAt?.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'resolution_notes': resolutionNotes,
      'recommended_actions': recommendedActions,
    };
  }

  Alert copyWith({
    String? id,
    String? zoneId,
    String? type,
    String? severity,
    String? message,
    bool? isRead,
    bool? isResolved,
    DateTime? timestamp,
    Map<String, dynamic>? data,
    String? description,
    String? status,
    DateTime? acknowledgedAt,
    DateTime? resolvedAt,
    String? resolutionNotes,
    List<String>? recommendedActions,
  }) {
    return Alert(
      id: id ?? this.id,
      zoneId: zoneId ?? this.zoneId,
      type: type ?? this.type,
      severity: severity ?? this.severity,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      isResolved: isResolved ?? this.isResolved,
      timestamp: timestamp ?? this.timestamp,
      data: data ?? this.data,
      description: description ?? this.description,
      status: status ?? this.status,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      recommendedActions: recommendedActions ?? this.recommendedActions,
    );
  }

  String get severityDisplayText {
    switch (severity.toLowerCase()) {
      case 'high':
        return 'High Priority';
      case 'medium':
        return 'Medium Priority';
      case 'low':
        return 'Low Priority';
      case 'critical':
        return 'Critical';
      default:
        return 'Unknown';
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Alert && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Alert(id: $id, type: $type, severity: $severity, message: $message, isRead: $isRead, isResolved: $isResolved)';
  }
}
