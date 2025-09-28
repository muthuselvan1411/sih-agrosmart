class FarmerModel {
  final String id;
  final String firstName;
  final String lastName;
  final String username;
  final ContactInfo contactInfo;
  final FarmDetails farmDetails;
  final List<String> activeCrops;
  final List<String> iotDevices;
  final String subscriptionPlan;
  final Map<String, dynamic> notificationPreferences;

  FarmerModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.contactInfo,
    required this.farmDetails,
    required this.activeCrops,
    required this.iotDevices,
    required this.subscriptionPlan,
    required this.notificationPreferences,
  });

  factory FarmerModel.fromJson(Map<String, dynamic> json) {
    return FarmerModel(
      id: json['_id'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      username: json['username'] ?? '',
      contactInfo: ContactInfo.fromJson(json['contact_info'] ?? {}),
      farmDetails: FarmDetails.fromJson(json['farm_details'] ?? {}),
      activeCrops: List<String>.from(json['active_crops'] ?? []),
      iotDevices: List<String>.from(json['iot_devices'] ?? []),
      subscriptionPlan: json['subscription_plan'] ?? '',
      notificationPreferences: json['notification_preferences'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'first_name': firstName,
      'last_name': lastName,
      'username': username,
      'contact_info': contactInfo.toJson(),
      'farm_details': farmDetails.toJson(),
      'active_crops': activeCrops,
      'iot_devices': iotDevices,
      'subscription_plan': subscriptionPlan,
      'notification_preferences': notificationPreferences,
    };
  }

  String get fullName => '$firstName $lastName';
}

class ContactInfo {
  final String phone;
  final String email;
  final String address;
  final String district;
  final String state;
  final String pincode;

  ContactInfo({
    required this.phone,
    required this.email,
    required this.address,
    required this.district,
    required this.state,
    required this.pincode,
  });

  factory ContactInfo.fromJson(Map<String, dynamic> json) {
    return ContactInfo(
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      address: json['address'] ?? '',
      district: json['district'] ?? '',
      state: json['state'] ?? '',
      pincode: json['pincode'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'phone': phone,
      'email': email,
      'address': address,
      'district': district,
      'state': state,
      'pincode': pincode,
    };
  }
}

class FarmDetails {
  final String farmName;
  final double totalAreaHectares;
  final String soilType;
  final List<String> waterSource;
  final Location location;

  FarmDetails({
    required this.farmName,
    required this.totalAreaHectares,
    required this.soilType,
    required this.waterSource,
    required this.location,
  });

  factory FarmDetails.fromJson(Map<String, dynamic> json) {
    return FarmDetails(
      farmName: json['farm_name'] ?? '',
      totalAreaHectares: (json['total_area_hectares'] ?? 0).toDouble(),
      soilType: json['soil_type'] ?? '',
      waterSource: List<String>.from(json['water_source'] ?? []),
      location: Location.fromJson(json['location'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'farm_name': farmName,
      'total_area_hectares': totalAreaHectares,
      'soil_type': soilType,
      'water_source': waterSource,
      'location': location.toJson(),
    };
  }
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
}
