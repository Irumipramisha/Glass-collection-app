// ============================================================
// CollectionRecord – SQLite / Offline storage model
// ============================================================

class CollectionRecord {
  final int? id;
  final String sessionId;
  final String supplierId;
  final double clearGlassKg;
  final double colouredGlassKg;
  final String condition;
  final DateTime collectionDate;
  final int synced;
  final DateTime createdAt;

  CollectionRecord({
    this.id,
    required this.sessionId,
    required this.supplierId,
    required this.clearGlassKg,
    required this.colouredGlassKg,
    required this.condition,
    required this.collectionDate,
    this.synced = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // Computed property – total collected glass
  double get collectedKg =>
      clearGlassKg + colouredGlassKg;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sessionId': sessionId,
      'supplierId': supplierId,
      'clearGlassKg': clearGlassKg,
      'colouredGlassKg': colouredGlassKg,
      'condition': condition,
      'collectionDate':
          collectionDate.toIso8601String(),
      'synced': synced,
      'createdAt':
          createdAt.toIso8601String(),
    };
  }

  factory CollectionRecord.fromMap(
      Map<String, dynamic> map) {
    return CollectionRecord(
      id: map['id'] as int?,
      sessionId:
          map['sessionId'] as String,
      supplierId:
          map['supplierId'] as String,
      clearGlassKg:
          (map['clearGlassKg'] as num)
              .toDouble(),
      colouredGlassKg:
          (map['colouredGlassKg'] as num)
              .toDouble(),
      condition:
          map['condition'] as String,
      collectionDate:
          DateTime.parse(
        map['collectionDate'] as String,
      ),
      synced:
          map['synced'] as int? ?? 0,
      createdAt:
          DateTime.parse(
        map['createdAt'] as String,
      ),
    );
  }

  // Convert to API payload
  Map<String, dynamic> toJson() {
    return {
      'supplierId': supplierId,
      'clearGlassKg': clearGlassKg,
      'colouredGlassKg': colouredGlassKg,
      'condition': condition,
      'collectionDate':
          collectionDate.toIso8601String(),
      'createdAt':
          createdAt.toIso8601String(),
    };
  }
}


// ============================================================
// Collection – Backend API response model
// ============================================================

class Collection {
  final int? id;

  // ADDED: TripProvider local DB 
  final String sessionId;

  final String supplierId;
  final double clearGlassKg;
  final double colouredGlassKg;
  final String condition;
  final DateTime collectionDate;

  // ADDED: TripProvider local DB 
  final int synced;

  final DateTime createdAt;

  Collection({
    this.id,

    // ADDED
    this.sessionId = '1',

    required this.supplierId,
    required this.clearGlassKg,
    required this.colouredGlassKg,
    required this.condition,
    required this.collectionDate,

    // ADDED
    this.synced = 0,

    required this.createdAt,
  });

  // Computed property – total collected
  double get collectedKg =>
      clearGlassKg + colouredGlassKg;

  // Convert API JSON Collection object
  factory Collection.fromJson(
      Map<String, dynamic> json) {
    return Collection(
      id: json['id'] as int?,

      // ADDED
      sessionId:
          json['sessionId']?.toString() ?? '1',

      supplierId:
          json['supplierId']?.toString() ?? '',

      clearGlassKg:
          (json['clearGlassKg'] as num?)
                  ?.toDouble() ??
              0.0,

      colouredGlassKg:
          (json['colouredGlassKg'] as num?)
                  ?.toDouble() ??
              0.0,

      condition:
          json['condition']?.toString() ?? '',

      collectionDate:
          DateTime.tryParse(
                json['collectionDate']
                        ?.toString() ??
                    '',
              ) ??
              DateTime.now(),

      // ADDED
      synced:
          (json['synced'] as num?)?.toInt() ??
              0,

      createdAt:
          DateTime.tryParse(
                json['createdAt']?.toString() ??
                    '',
              ) ??
              DateTime.now(),
    );
  }

  // Convert Collection object JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,

      // ADDED
      'sessionId': sessionId,

      'supplierId': supplierId,
      'clearGlassKg': clearGlassKg,
      'colouredGlassKg': colouredGlassKg,
      'condition': condition,
      'collectionDate':
          collectionDate.toIso8601String(),

      // ADDED
      'synced': synced,

      'createdAt':
          createdAt.toIso8601String(),
    };
  }
}