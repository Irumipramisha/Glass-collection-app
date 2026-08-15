import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../models/supplier.dart';
import '../models/collection.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';

class TripProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  TripData? _tripData;
  Supplier? _currentStop;

  bool _isLoading = false;
  String? _error;

  final List<CollectionRecord> _pendingCollections = [];
  List<Collection> _collections = [];

  int _pendingOfflineCount = 0;
  int _syncedCount = 0;

  static const double FIXED_DISTANCE = 85.75; 

  double _totalClearGlassKg = 0.0;
  double _totalColouredGlassKg = 0.0;
  double _totalGlassCollectedKg = 0.0;

  TripData? get tripData => _tripData;
  Supplier? get currentStop => _currentStop;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<CollectionRecord> get pendingCollections => List.unmodifiable(_pendingCollections);
  List<Collection> get collections => List.unmodifiable(_collections);
  int get pendingOfflineCount => _pendingOfflineCount;
  int get syncedCount => _syncedCount;

  double get routeDistanceForTodayScreen => FIXED_DISTANCE;
  double get routeDistanceForSummaryScreen => FIXED_DISTANCE;
  double get totalRouteDistance => FIXED_DISTANCE;

  double get remainingRouteDistance {
    if (_tripData == null || _tripData!.stops.isEmpty) {
      return FIXED_DISTANCE;
    }
    double completedDistance = 0.0;
    for (var supplier in _tripData!.stops) {
      final status = supplier.status.toLowerCase();
      if (status == 'completed' || status == 'collected') {
        completedDistance += supplier.distanceFromPrevious;
      }
    }
    double remaining = FIXED_DISTANCE - completedDistance;
    return remaining < 0? 0.0 : remaining;
  }

  double get totalClearGlassKg => _totalClearGlassKg;
  double get totalColouredGlassKg => _totalColouredGlassKg;
  double get totalGlassCollectedKg => _totalGlassCollectedKg;

  Future<void> loadTodayTrip() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      TripData? localTrip = await _dbHelper.getLastTripData();
      if (localTrip!= null) {
        _tripData = TripData(
          sessionId: localTrip.sessionId,
          totalDistance: FIXED_DISTANCE,
          remainingStops: localTrip.remainingStops,
          stops: localTrip.stops,
        );
        await fetchCollections();
        await loadSyncStatus();
        _updateCurrentStop();
        _recalculateTotals();
        debugPrint("✅ Loaded trip from Local DB");
      }
      
      bool isOnline = await _checkInternet();
      if (isOnline) {
        TripData? apiTrip = await _apiService.getTodayTrip();
        if(apiTrip != null){
          _tripData = TripData(
            sessionId: apiTrip.sessionId,
            totalDistance: FIXED_DISTANCE,
            remainingStops: apiTrip.remainingStops,
            stops: apiTrip.stops,
          );
          await _dbHelper.saveTripData(_tripData!);
        }
        await fetchCollections();
        await loadSyncStatus();
        _updateCurrentStop();
        _recalculateTotals();
        debugPrint("✅ Loaded trip from API and saved locally");
      } else {
        if (localTrip == null) {
          _error = "No internet and no local data. Please connect to internet once.";
        } else {
          _error = "Offline Mode: Showing last saved data";
        }
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('❌ loadTodayTrip error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetTrip() async {
    try {
      _isLoading = true;
      notifyListeners();
      await _dbHelper.resetTripForNewDay();
      _pendingCollections.clear();
      _collections.clear();
      _totalClearGlassKg = 0.0;
      _totalColouredGlassKg = 0.0;
      _totalGlassCollectedKg = 0.0;
      _pendingOfflineCount = 0;
      _syncedCount = 0;
      await loadTodayTrip();
    } catch (e) {
      _error = e.toString();
      debugPrint("❌ Reset trip error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchCollections() async {
    _collections.clear();
    try {
      bool isOnline = await _checkInternet();
      if (isOnline) {
        final response = await _apiService.getCollections();
        _collections = List<Collection>.from(response);
        debugPrint('✅ Loaded ${_collections.length} collections from API');
      } else {
        final localCollections = await _dbHelper.getCollections();
        _collections = localCollections.map((c) {
          return Collection(
            id: c['id'] as int?,
            sessionId: c['sessionId']?.toString()?? '1',
            supplierId: c['supplierId']?.toString()?? '',
            clearGlassKg: (c['clearGlassKg'] as num?)?.toDouble()?? 0.0,
            colouredGlassKg: (c['colouredGlassKg'] as num?)?.toDouble()?? 0.0,
            condition: c['condition']?.toString()?? 'Good',
            collectionDate: DateTime.tryParse(c['collectionDate']?.toString()?? '')?? DateTime.now(),
            synced: (c['synced'] as num?)?.toInt()?? 0,
            createdAt: DateTime.tryParse(c['createdAt']?.toString()?? '')?? DateTime.now(),
          );
        }).toList();
        debugPrint('✅ Loaded ${_collections.length} collections from Local DB');
      }
      _recalculateTotals();
    } catch (e) {
      debugPrint('❌ Failed to load collections: $e');
      _collections = [];
      _totalClearGlassKg = 0.0;
      _totalColouredGlassKg = 0.0;
      _totalGlassCollectedKg = 0.0;
      notifyListeners();
    }
  }

  // ============================================================
  // RECALCULATE TOTALS - FIXED: DB STATUS RESPECT
  // ============================================================
  void _recalculateTotals() {
    double clearTotal = 0.0;
    double colouredTotal = 0.0;
    final Map<String, double> supplierTotals = {};

    for (final collection in _collections) {
      final clear = collection.clearGlassKg;
      final coloured = collection.colouredGlassKg;
      clearTotal += clear;
      colouredTotal += coloured;
      final supplierId = collection.supplierId.toString();
      supplierTotals[supplierId] = (supplierTotals[supplierId]?? 0.0) + clear + coloured;
    }

    _totalClearGlassKg = clearTotal;
    _totalColouredGlassKg = colouredTotal;
    _totalGlassCollectedKg = _totalClearGlassKg + _totalColouredGlassKg;

    if (_tripData!= null) {
      final updatedStops = _tripData!.stops.map((supplier) {
        final supplierTotal = supplierTotals[supplier.supplierId.toString()]?? 0.0;
        
        
      
        String newStatus = supplier.status;
        if (supplierTotal == 0 && supplier.status.toLowerCase()!= 'next' && supplier.status.toLowerCase()!= 'completed' && supplier.status.toLowerCase()!= 'collected') {
          newStatus = 'Pending';
        }

        return Supplier(
          supplierId: supplier.supplierId,
          name: supplier.name,
          latitude: supplier.latitude,
          longitude: supplier.longitude,
          expectedQuantity: supplier.expectedQuantity,
          stopOrder: supplier.stopOrder,
          status: newStatus, // << DB eke eka thama
          collectedAmount: supplierTotal,
          distanceFromPrevious: supplier.distanceFromPrevious,
        );
      }).toList();

      final remaining = updatedStops.where((supplier) => supplier.status.toLowerCase()!= 'collected' && supplier.status.toLowerCase()!= 'completed').length;

      _tripData = TripData(
        sessionId: _tripData!.sessionId,
        totalDistance: FIXED_DISTANCE,
        remainingStops: remaining,
        stops: updatedStops,
      );
    }
    notifyListeners();
  }

  void completeStop(double distanceToThisSupplier) {
    if (_tripData == null || _currentStop == null) return;
    updateStopStatus(_currentStop!.supplierId, 'Collected');
    debugPrint('🛣️ Supplier Completed: ${_currentStop!.name}');
    advanceToNextStop();
    notifyListeners();
  }

  Future<void> loadSyncStatus() async {
    try {
      _pendingOfflineCount = await _dbHelper.getPendingOfflineCount();
      _syncedCount = await _dbHelper.getSyncedOfflineCount();
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Sync status error: $e');
    }
  }

  void _updateCurrentStop() {
    if (_tripData == null || _tripData!.stops.isEmpty) {
      _currentStop = null;
      return;
    }
    final nextStop = _tripData!.stops.firstWhere(
      (stop) => stop.status.toLowerCase() == 'next',
      orElse: () => _tripData!.stops.firstWhere(
        (stop) => stop.status.toLowerCase()!= 'collected' && stop.status.toLowerCase()!= 'completed',
        orElse: () => _tripData!.stops.last,
      ),
    );
    _currentStop = nextStop;
    notifyListeners();
  }

  Supplier? getNextStop() {
    if (_tripData == null || _tripData!.stops.isEmpty) {
      return null;
    }
    return _tripData!.stops.firstWhere(
      (stop) => stop.status.toLowerCase()!= 'collected' && stop.status.toLowerCase()!= 'completed',
      orElse: () => _tripData!.stops.last,
    );
  }

  void advanceToNextStop() {
    final next = getNextStop();
    if (next!= null && next.status.toLowerCase()!= 'collected' && next.status.toLowerCase()!= 'completed') {
      _currentStop = next;
      notifyListeners();
    }
  }

  void updateStopStatus(String supplierId, String status) {
    if (_tripData == null) return;
    final index = _tripData!.stops.indexWhere((stop) => stop.supplierId.toString() == supplierId.toString());
    if (index == -1) return;
    final oldStop = _tripData!.stops[index];
    _tripData!.stops[index] = Supplier(
      supplierId: oldStop.supplierId,
      name: oldStop.name,
      latitude: oldStop.latitude,
      longitude: oldStop.longitude,
      expectedQuantity: oldStop.expectedQuantity,
      stopOrder: oldStop.stopOrder,
      status: status,
      collectedAmount: oldStop.collectedAmount,
      distanceFromPrevious: oldStop.distanceFromPrevious,
    );
    _updateCurrentStop();
    notifyListeners();
  }

  Future<bool> _checkInternet() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult!= ConnectivityResult.none;
  }

  Future<void> addCollection(CollectionRecord record) async {
    try {
      _isLoading = true;
      notifyListeners();

      bool isOnline = await _checkInternet();

      await fetchCollections();
      final today = DateTime.now().toIso8601String().split('T')[0];

      final existing = _collections.firstWhere(
        (c) => c.supplierId.toString() == record.supplierId.toString()
            && c.collectionDate.toIso8601String().split('T')[0] == today,
        orElse: () => Collection(id: null, sessionId: '', supplierId: '', clearGlassKg: 0, colouredGlassKg: 0, condition: '', collectionDate: DateTime.now(), synced: 0, createdAt: DateTime.now()),
      );

      if(existing.id!= null){
        await _dbHelper.updateCollection(existing.id!, record);
      } else {
        await _dbHelper.insertCollection(record, isOffline:!isOnline);
      }

      // << CRITICAL: DB EKE STATUS UPDATE
      final totalKg = record.clearGlassKg + record.colouredGlassKg;
      await _dbHelper.updateSupplierStatus(int.parse(record.sessionId), record.supplierId, 'completed', totalKg);

      if (isOnline) {
        try {
          await _apiService.submitCollection(record);
          _syncedCount++;
        } catch (apiError) {
          _pendingOfflineCount++;
        }
      } else {
        _pendingOfflineCount++;
      }

      await fetchCollections();
      await loadSyncStatus();
      await loadTodayTrip(); 

    } catch (e) {
      debugPrint('❌ addCollection error: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> syncPendingCollections() async {
    try {
      final unsynced = await _dbHelper.getUnsyncedCollections();
      if (unsynced.isEmpty) {
        return {'success': true, 'message': 'No pending collections'};
      }
      final List<CollectionRecord> records = unsynced.map((r) {
        return CollectionRecord(
          id: r['id'] as int?,
          sessionId: r['sessionId'].toString(),
          supplierId: r['supplierId'].toString(),
          clearGlassKg: (r['clearGlassKg'] as num).toDouble(),
          colouredGlassKg: (r['colouredGlassKg'] as num).toDouble(),
          condition: r['condition'].toString(),
          collectionDate: DateTime.parse(r['collectionDate'].toString()),
          synced: (r['synced'] as num?)?.toInt()?? 0,
          createdAt: r['createdAt']!= null? DateTime.tryParse(r['createdAt'].toString()) : DateTime.now(),
        );
      }).toList();
      final result = await _apiService.syncCollections(records);
      for (final record in unsynced) {
        if (record['id']!= null) {
          await _dbHelper.markAsSynced(record['id'] as int);
        }
      }
      _pendingCollections.clear();
      await loadSyncStatus();
      await fetchCollections();
      notifyListeners();
      return result;
    } catch (e) {
      debugPrint('❌ Sync failed: $e');
      throw Exception('Sync failed: $e');
    }
  }

  bool isTripComplete() {
    if (_tripData == null || _tripData!.stops.isEmpty) {
      return false;
    }
    return _tripData!.stops.every((stop) => stop.status.toLowerCase() == 'collected' || stop.status.toLowerCase() == 'completed');
  }

  Future<Map<String, dynamic>> getTripReport() async {
    if (_tripData == null) {
      throw Exception('No trip data available');
    }
    return await _apiService.getTripReport();
  }

  bool isSupplierShort(String supplierId) {
    if (_tripData == null) {
      return false;
    }
    final supplier = _tripData!.stops.firstWhere(
      (s) => s.supplierId.toString() == supplierId.toString(),
      orElse: () => Supplier(supplierId: '', name: '', expectedQuantity: 0, collectedAmount: 0, status: '', distanceFromPrevious: 0, latitude: 0, longitude: 0, stopOrder: 0),
    );
    double expected = supplier.expectedQuantity;
    double collected = supplier.collectedAmount;
    return collected < expected && expected > 0;
  }

  double getShortageAmount(String supplierId) {
    if (_tripData == null) {
      return 0.0;
    }
    final supplier = _tripData!.stops.firstWhere(
      (s) => s.supplierId.toString() == supplierId.toString(),
      orElse: () => Supplier(supplierId: '', name: '', expectedQuantity: 0, collectedAmount: 0, status: '', distanceFromPrevious: 0, latitude: 0, longitude: 0, stopOrder: 0),
    );
    double expected = supplier.expectedQuantity;
    double collected = supplier.collectedAmount;
    double shortage = expected - collected;
    return shortage > 0? shortage : 0.0;
  }
}