import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trip_provider.dart';
import '../models/supplier.dart';

class SummarySyncScreen extends StatefulWidget {
  const SummarySyncScreen({super.key});

  @override
  State<SummarySyncScreen> createState() =>
      _SummarySyncScreenState();
}

class _SummarySyncScreenState
    extends State<SummarySyncScreen> {
  bool _isSyncing = false;
  Map<String, dynamic>? _reportData;
  bool _isLoadingReport = false;
  String? _reportError;

  static const double FIXED_ROUTE_DISTANCE = 85.75; 

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      .addPostFrameCallback((_) async {
      final provider =
          Provider.of<TripProvider>(
        context,
        listen: false,
      );
      await provider.loadTodayTrip();
      await provider.loadSyncStatus();
      await _fetchTripReport();
    });
  }

  Future<void> _fetchTripReport() async {
    if (!mounted) return;
    setState(() {
      _isLoadingReport = true;
      _reportError = null;
    });
    try {
      final provider =
          Provider.of<TripProvider>(
        context,
        listen: false,
      );
      final report =
          await provider.getTripReport();
      if (!mounted) return;
      setState(() {
        _reportData = report;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reportError = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoadingReport = false;
      });
    }
  }

  Future<void> _handleSync() async {
    if (!mounted) return;
    setState(() {
      _isSyncing = true;
    });
    try {
      final provider =
          Provider.of<TripProvider>(
        context,
        listen: false,
      );
      final result =
          await provider.syncPendingCollections();
      await provider.loadSyncStatus();
      await provider.loadTodayTrip();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
      .showSnackBar(
        SnackBar(
          content: Text(
            result['message']??
                'Sync completed successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      await _fetchTripReport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
      .showSnackBar(
        SnackBar(
          content: Text('Sync failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSyncing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TripProvider>(
      builder: (
        context,
        provider,
        child,
      ) {
        final pendingCount =
            provider.pendingOfflineCount;
        final isComplete =
            provider.isTripComplete();
        final suppliers =
            provider.tripData?.stops??
                <Supplier>[];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Summary & Sync'),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () async {
                  await provider.loadTodayTrip();
                  await provider.loadSyncStatus();
                  await _fetchTripReport();
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  // 1. SYNC STATUS
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding:
                          const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.cloud_sync,
                                  size: 32,
                                  color: Colors.blue),
                              SizedBox(width: 12),
                              Text('Sync Status',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight:
                                          FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                  .spaceBetween,
                            children: [
                              const Text(
                                  'Pending Offline Records:',
                                  style:
                                      TextStyle(fontSize: 16)),
                              Chip(
                                label: Text('$pendingCount',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight:
                                            FontWeight.bold)),
                                backgroundColor:
                                    pendingCount > 0
                                      ? Colors.orange
                                        : Colors.green,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: (_isSyncing ||
                                    pendingCount == 0)
                              ? null
                                : _handleSync,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets
                                .symmetric(
                                      vertical: 12,
                                      horizontal: 24),
                            ),
                            icon: _isSyncing
                              ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child:
                                        CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync),
                            label: Text(_isSyncing
                              ? 'Syncing...'
                                : 'Sync Pending Data'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. TRIP STATUS
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12)),
                    child: Padding(
                      padding:
                          const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                  isComplete
                                    ? Icons.check_circle
                                      : Icons.pending,
                                  size: 32,
                                  color: isComplete
                                    ? Colors.green
                                      : Colors.orange),
                              const SizedBox(width: 12),
                              const Text('Trip Status',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight:
                                          FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 24),
                          Text(
                            isComplete
                              ? '🎉 All stops completed!'
                                : '📍 Trip in progress (${suppliers.where((s) => s.status.toLowerCase() == 'completed' || s.status.toLowerCase() == 'collected').length}/${suppliers.length} completed)',
                            style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey[800],
                                fontWeight: FontWeight.w500),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. TRIP TOTALS
                  const Text('Trip Totals & Metrics',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green)),
                  const SizedBox(height: 8),
                  _buildReportSection(provider),
                  const SizedBox(height: 16),

                  // 4. SUPPLIER SUMMARY
                  const Text(
                      'Per-Supplier Collection Summary',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green)),
                  const SizedBox(height: 8),
                  _buildSupplierSummaryList(provider),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReportSection(TripProvider provider) {
    if (_isLoadingReport) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator()));
    }

    final double clearGlass =
        provider.totalClearGlassKg;
    final double colouredGlass =
        provider.totalColouredGlassKg;
    final double totalWeight =
        provider.totalGlassCollectedKg;

    
    final double totalDistance = FIXED_ROUTE_DISTANCE;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildReportRow('Total Glass Collected:',
                '${totalWeight.toStringAsFixed(1)} kg'),
            _buildReportRow('Clear Glass Collected:',
                '${clearGlass.toStringAsFixed(1)} kg'),
            _buildReportRow('Coloured Glass Collected:',
                '${colouredGlass.toStringAsFixed(1)} kg'),
            _buildReportRow('Route Distance:',
                '${totalDistance.toStringAsFixed(2)} km'), // << 85.75
          ],
        ),
      ),
    );
  }

  
  Widget _buildSupplierSummaryList(TripProvider provider) {
    final suppliers =
        provider.tripData?.stops?? <Supplier>[];

    if (suppliers.isEmpty) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No supplier data available',
                  textAlign: TextAlign.center)));
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: suppliers.length,
      itemBuilder: (context, index) {
        final supplier = suppliers[index];
        final double collectedKg = supplier.collectedAmount;
        final double expectedKg = supplier.expectedQuantity;

        final bool isShort =
            provider.isSupplierShort(
                supplier.supplierId.toString());

        final String status = supplier.status.toLowerCase();
        final bool isPending = status == 'pending';
        final bool isCollected = status == 'collected' || status == 'completed';
        final bool showShortage =!isPending && collectedKg < expectedKg;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 2,
          color: showShortage
            ? Colors.red.shade50
              : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. LEFT: ICON
                CircleAvatar(
                  radius: 20,
                  backgroundColor: isPending
                    ? Colors.orange
                      : (collectedKg >= expectedKg
                        ? Colors.green
                          : Colors.red),
                  child: Icon(
                    isPending
                      ? Icons.pending
                        : (collectedKg >= expectedKg
                          ? Icons.check
                            : Icons.warning),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // 2. MIDDLE: NAME + DETAILS
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(supplier.name,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: showShortage
                                ? Colors.red.shade800
                                  : Colors.black)),
                      const SizedBox(height: 4),
                      Text('Expected: ${expectedKg.toStringAsFixed(1)} kg',
                          style: TextStyle(color: showShortage? Colors.red.shade700 : Colors.grey[700])),
                      Text('Collected: ${collectedKg.toStringAsFixed(1)} kg',
                          style: TextStyle(color: showShortage? Colors.red.shade700 : Colors.grey[700])),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // 3. RIGHT: STATUS BADGE 
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (isCollected)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'COLLECTED',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    if (isPending)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'PENDING',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReportRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500))),
          Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.green)),
        ],
      ),
    );
  }
}