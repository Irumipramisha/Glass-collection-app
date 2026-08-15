import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/trip_provider.dart';

class TripReportScreen extends StatefulWidget {
  const TripReportScreen({super.key});

  @override
  State<TripReportScreen> createState() => _TripReportScreenState();
}

class _TripReportScreenState extends State<TripReportScreen> {
  Map<String, dynamic>? _reportData;
  bool _isLoading = true;
  bool _isSyncing = false;
  String? _syncMessage;

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final provider = Provider.of<TripProvider>(context, listen: false);
      final report = await provider.getTripReport();
      setState(() {
        _reportData = report;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading report: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _syncToServer() async {
    setState(() {
      _isSyncing = true;
      _syncMessage = null;
    });

    try {
      final provider = Provider.of<TripProvider>(context, listen: false);
      final result = await provider.syncPendingCollections();
      
      setState(() {
        _isSyncing = false;
        _syncMessage = '✅ Sync successful! ${result['synced']} records synced.';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_syncMessage!),
          backgroundColor: Colors.green,
        ),
      );
      
      _loadReport();
    } catch (e) {
      setState(() {
        _isSyncing = false;
        _syncMessage = '❌ Sync failed: $e';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_syncMessage!),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Report'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReport,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _reportData == null
              ? const Center(child: Text('No report data available'))
              : _buildReportContent(),
    );
  }

  Widget _buildReportContent() {
    final stops = _reportData!['stops'] as List;
    final totalCollected = _reportData!['totalCollected'] ?? 0.0;
    final totalDistance = _reportData!['totalDistance'] ?? 0.0;
    final startTime = _reportData!['startTime'] != null 
        ? DateTime.parse(_reportData!['startTime']) 
        : null;
    final endTime = _reportData!['endTime'] != null 
        ? DateTime.parse(_reportData!['endTime']) 
        : null;
    
    Duration? duration;
    if (startTime != null && endTime != null) {
      duration = endTime.difference(startTime);
    }

    return Column(
      children: [
        // Summary Cards
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        'Total Collected',
                        '${totalCollected.toStringAsFixed(1)} kg',
                        Colors.green,
                      ),
                      _buildSummaryItem(
                        'Total Distance',
                        '${totalDistance.toStringAsFixed(2)} km',
                        Colors.blue,
                      ),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        'Total Stops',
                        '${stops.length}',
                        Colors.orange,
                      ),
                      _buildSummaryItem(
                        'Duration',
                        duration != null 
                            ? '${duration.inHours}h ${duration.inMinutes.remainder(60)}m' 
                            : 'N/A',
                        Colors.purple,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // Sync status
        if (_syncMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _syncMessage!.contains('✅') ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _syncMessage!,
                style: TextStyle(
                  color: _syncMessage!.contains('✅') ? Colors.green.shade800 : Colors.red.shade800,
                ),
              ),
            ),
          ),

        // Stops list
        Expanded(
          child: ListView.builder(
            itemCount: stops.length,
            itemBuilder: (context, index) {
              final stop = stops[index];
              final isShortfall = stop['isShortfall'] ?? false;
              final expected = (stop['expectedQuantity'] ?? 0.0).toDouble();
              final collected = (stop['collectedQuantity'] ?? 0.0).toDouble();

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: isShortfall ? Colors.red : Colors.green,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(stop['name'] ?? 'Unknown'),
                subtitle: Text(
                  'Expected: ${expected.toStringAsFixed(1)}kg • Collected: ${collected.toStringAsFixed(1)}kg',
                ),
                trailing: isShortfall
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '⚠️ Shortfall',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '✓ Complete',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
              );
            },
          ),
        ),

        // Sync Button
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSyncing ? null : _syncToServer,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSyncing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Sync to Server', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}