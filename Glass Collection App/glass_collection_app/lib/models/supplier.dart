class Supplier {
  final String supplierId;
  final String name;
  final double latitude;
  final double longitude;
  final double expectedQuantity;
  final int stopOrder;
  final String status;
  final double distanceFromPrevious; 

  // Total glass collected supplier
  final double collectedAmount;

  Supplier({
    required this.supplierId,
    required this.name,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.expectedQuantity = 0.0,
    this.stopOrder = 0,
    required this.status,
    this.collectedAmount = 0.0,
    this.distanceFromPrevious = 0.0, 
  });

  Supplier copyWith({
    String? supplierId,
    String? name,
    double? latitude,
    double? longitude,
    double? expectedQuantity,
    int? stopOrder,
    String? status,
    double? collectedAmount,
    double? distanceFromPrevious,
  }) {
    return Supplier(
      supplierId: supplierId ?? this.supplierId,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      expectedQuantity: expectedQuantity ?? this.expectedQuantity,
      stopOrder: stopOrder ?? this.stopOrder,
      status: status ?? this.status,
      collectedAmount: collectedAmount ?? this.collectedAmount,
      distanceFromPrevious: distanceFromPrevious ?? this.distanceFromPrevious, 
    );
  }

  factory Supplier.fromJson(Map<String, dynamic> json) {
    final clearKg =
        double.tryParse(json['clearGlassKg']?.toString() ?? '') ?? 0.0;

    final colouredKg =
        double.tryParse(json['colouredGlassKg']?.toString() ?? '') ?? 0.0;

    final backendCollectedKg =
        double.tryParse(json['collectedKg']?.toString() ?? '') ?? 0.0;

    final calculatedCollectedKg =
        backendCollectedKg > 0
            ? backendCollectedKg
            : clearKg + colouredKg;

    return Supplier(
      supplierId: (json['supplierId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      latitude: double.tryParse(json['latitude']?.toString() ?? '') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? '') ?? 0.0,
      expectedQuantity:
          double.tryParse(
                (json['expectedKg'] ?? json['expectedQuantity'] ?? '').toString(),
              ) ??
              0.0,
      stopOrder: int.tryParse(json['stopOrder']?.toString() ?? '') ?? 0,
      status: (json['status'] ?? 'Pending').toString(),
      collectedAmount: calculatedCollectedKg,
      distanceFromPrevious: double.tryParse(json['distanceFromPrevious']?.toString() ?? '') ?? 0.0, 
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'supplierId': supplierId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'expectedKg': expectedQuantity,
      'stopOrder': stopOrder,
      'status': status,
      'collectedAmount': collectedAmount,
      'distanceFromPrevious': distanceFromPrevious, 
    };
  }
}

// ============================================================
// TRIP DATA
// ============================================================

class TripData {
  int sessionId;
  double totalDistance;
  int remainingStops;
  List<Supplier> stops;

  TripData({
    required this.sessionId,
    required this.totalDistance,
    required this.remainingStops,
    required this.stops,
  });

  factory TripData.fromJson(Map<String, dynamic> json) {
    return TripData(
      sessionId: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      totalDistance: double.tryParse(json['totalDistance']?.toString() ?? '') ?? 0.0,
      remainingStops: int.tryParse(json['remainingStops']?.toString() ?? '') ?? 0,
      stops: (json['stops'] as List? ?? []).map((item) => Supplier.fromJson(item as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': sessionId,
      'totalDistance': totalDistance,
      'remainingStops': remainingStops,
      'stops': stops.map((s) => s.toJson()).toList(),
    };
  }
}