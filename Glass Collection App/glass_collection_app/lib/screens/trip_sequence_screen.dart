import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trip_provider.dart';
import '../screens/scan_collect_screen.dart';
import '../screens/summary_sync_screen.dart';
import '../models/supplier.dart';

class TripSequenceScreen extends StatefulWidget {
  const TripSequenceScreen({super.key});

  @override
  State<TripSequenceScreen> createState() => _TripSequenceScreenState();
}

class _TripSequenceScreenState extends State<TripSequenceScreen> {

  static const double FIXED_TOTAL_DISTANCE = 85.75; 

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TripProvider>(context, listen: false).loadTodayTrip();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's Route"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_sync),
            tooltip: 'Sync & Summary',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SummarySyncScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<TripProvider>(context, listen: false).loadTodayTrip();
            },
          ),
        ],
      ),
      body: Consumer<TripProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.tripData == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('Error: ${provider.error}', style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: () { provider.loadTodayTrip(); }, child: const Text('Retry')),
                  ],
                ),
              ),
            );
          }

          final tripData = provider.tripData!;
          final bool isComplete = provider.isTripComplete();
          final bool isOffline = provider.error?.contains("Offline Mode") == true;

          final int remainingStopsCount = tripData.stops.where((supplier) {
            final String status = supplier.status.toLowerCase();
            return status!= 'completed' && status!= 'collected';
          }).length;

        
          final double displayDistance = FIXED_TOTAL_DISTANCE;

          return Column(
            children: [
              if (isOffline)
                Container(
                  width: double.infinity,
                  color: Colors.orange.shade100,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, color: Colors.orange.shade800, size: 18),
                      const SizedBox(width: 8),
                      Text("Offline Mode: Showing saved data", style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),

              Card(
                margin: const EdgeInsets.all(16),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Total Distance'), // << Name wenas kala
                          const SizedBox(height: 5),
                          Text(
                            '${displayDistance.toStringAsFixed(2)} km', // << 85.75 penawa
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Remaining Stops'),
                          const SizedBox(height: 5),
                          Text(
                            '$remainingStopsCount',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Total Stops'),
                          const SizedBox(height: 5),
                          Text(
                            '${tripData.stops.length}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: tripData.stops.length,
                  itemBuilder: (context, index) {
                    final Supplier stop = tripData.stops[index];
                    return _buildStopTile(stop, index + 1, provider);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isComplete
                     ? () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const SummarySyncScreen()));
                          }
                        : () async {
                            final Supplier? nextStop = provider.getNextStop();
                            if (nextStop!= null && nextStop.status.toLowerCase()!= 'collected' && nextStop.status.toLowerCase()!= 'completed') {
                              final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => ScanCollectScreen(supplier: nextStop)));
                              if (result == true && context.mounted) {
                                await provider.loadTodayTrip();
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isComplete? Colors.blue : Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      isComplete? '📊 View Summary & Sync' : '🔍 Scan Next Stop (${provider.currentStop?.name?? ''})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStopTile(Supplier stop, int number, TripProvider provider) {
    Color statusColor;
    String statusText;
    final String currentStatus = stop.status.toLowerCase();

    if (currentStatus == 'collected' || currentStatus == 'completed') {
      statusColor = Colors.green;
      statusText = '✓ Completed';
    } else if (currentStatus == 'next') {
      statusColor = Colors.blue;
      statusText = '▶ Next';
    } else {
      statusColor = Colors.grey;
      statusText = '⏳ Pending';
    }

    final double collectedKg = stop.collectedAmount;

    return ListTile(
      onTap: () async {
        final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => ScanCollectScreen(supplier: stop)));
        if (result == true && mounted) {
          await Provider.of<TripProvider>(context, listen: false).loadTodayTrip();
        }
      },
      leading: CircleAvatar(backgroundColor: statusColor, child: Text('$number', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      title: Text(stop.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Text('Expected: ${stop.expectedQuantity.toStringAsFixed(1)} kg\nCollected: ${collectedKg.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 14)),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(5)),
        child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}