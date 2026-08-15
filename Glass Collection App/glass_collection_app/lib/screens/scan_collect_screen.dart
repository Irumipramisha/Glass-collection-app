import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/supplier.dart';
import '../models/collection.dart';
import '../providers/trip_provider.dart';

class ScanCollectScreen extends StatefulWidget {
  final Supplier supplier;
  const ScanCollectScreen({super.key, required this.supplier});

  @override
  State<ScanCollectScreen> createState() => _ScanCollectScreenState();
}

class _ScanCollectScreenState extends State<ScanCollectScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isScanning = true;
  bool _isFormUnlocked = false;
  String _scannedId = '';
  String? _errorMessage;
  final TextEditingController _clearGlassController = TextEditingController();
  final TextEditingController _colouredGlassController = TextEditingController();
  String _selectedCondition = 'Good';
  bool _isSubmitting = false;
  final List<String> _conditions = ['Good', 'Fair', 'Poor'];

  @override
  void dispose() {
    _scannerController.dispose();
    _clearGlassController.dispose();
    _colouredGlassController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Collect: ${widget.supplier.name}'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () async {
              setState(() {
                _isScanning = true;
                _isFormUnlocked = false;
                _scannedId = '';
                _errorMessage = null;
              });
              await _scannerController.start();
            },
          ),
        ],
      ),
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildSupplierInfoCard(),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: _isFormUnlocked? _buildCollectionForm() : _buildBarcodeScanner(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupplierInfoCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.supplier.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
                  child: Text('Stop #${widget.supplier.stopOrder + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Expected: ${widget.supplier.expectedQuantity} kg'),
            Text('Supplier ID: ${widget.supplier.supplierId}'),
            if (_errorMessage!= null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
            if (_isFormUnlocked) const Padding(padding: EdgeInsets.only(top: 8), child: Text('✅ Supplier verified! Enter collection details.', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
          ],
        ),
      ),
    );
  }

  Widget _buildBarcodeScanner() {
    return Column(
      children: [
        if (_isScanning)
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) async {
                    final List<Barcode> barcodes = capture.barcodes;
                    for (final barcode in barcodes) {
                      final rawValue = barcode.rawValue;
                      if (rawValue!= null) {
                        await _scannerController.stop();
                        _handleBarcodeScan(rawValue);
                        break;
                      }
                    }
                  },
                ),
                Center(child: Container(width: 250, height: 250, decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 4), borderRadius: BorderRadius.circular(8)), child: const Center(child: Icon(Icons.qr_code_scanner, color: Colors.white70, size: 60)))),
                const Positioned(bottom: 20, left: 0, right: 0, child: Center(child: Text('Scan supplier barcode', style: TextStyle(color: Colors.white)))),
              ],
            ),
          ),
        if (!_isScanning &&!_isFormUnlocked)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.orange),
                const SizedBox(height: 16),
                const Text('No barcode detected or wrong barcode', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: () async { setState(() { _isScanning = true; }); await _scannerController.start(); }, child: const Text('Scan Again')),
              ],
            ),
          ),
      ],
    );
  }

  void _handleBarcodeScan(String scannedValue) {
    final extractedId = scannedValue.trim();
    setState(() { _isScanning = false; _scannedId = extractedId; });
    if (extractedId == widget.supplier.supplierId.toString()) {
      setState(() { _isFormUnlocked = true; _errorMessage = null; });
    } else {
      setState(() { _isFormUnlocked = false; _errorMessage = '❌ Wrong supplier! Expected: ${widget.supplier.supplierId}, Got: $extractedId'; });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Wrong supplier barcode! Expected: ${widget.supplier.supplierId}'), backgroundColor: Colors.red));
    }
  }

  Widget _buildCollectionForm() {
    return Form(
      key: _formKey,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Enter Collection Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(controller: _clearGlassController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Clear Glass (kg)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.water_drop)), enabled:!_isSubmitting, validator: (value) { if (value == null || value.isEmpty) return 'Please enter a value'; final double? val = double.tryParse(value); if (val == null || val < 0) return 'Enter a non-negative number'; return null; }),
            const SizedBox(height: 12),
            TextFormField(controller: _colouredGlassController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Coloured Glass (kg)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.palette)), enabled:!_isSubmitting, validator: (value) { if (value == null || value.isEmpty) return 'Please enter a value'; final double? val = double.tryParse(value); if (val == null || val < 0) return 'Enter a non-negative number'; return null; }),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: _selectedCondition, decoration: const InputDecoration(labelText: 'Condition', border: OutlineInputBorder(), prefixIcon: Icon(Icons.assessment)), items: _conditions.map((condition) { return DropdownMenuItem(value: condition, child: Text(condition)); }).toList(), onChanged: _isSubmitting? null : (value) { if (value!= null) { setState(() { _selectedCondition = value; }); } }),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _isSubmitting? null : _submitCollection, style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)), child: _isSubmitting? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Confirm Collection', style: TextStyle(fontSize: 16))),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Future<bool> _checkInternet() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult!= ConnectivityResult.none;
  }

  Future<void> _submitCollection() async {
    if (!_formKey.currentState!.validate()) return;
    final clearGlass = double.tryParse(_clearGlassController.text)?? 0.0;
    final colouredGlass = double.tryParse(_colouredGlassController.text)?? 0.0;
    final totalWeight = clearGlass + colouredGlass;
    setState(() { _isSubmitting = true; });

    try {
      final provider = Provider.of<TripProvider>(context, listen: false);
      const String sessionId = '1';
      final DateTime now = DateTime.now();
      final String collectionDateStr = now.toUtc().toIso8601String();

      bool isOnline = await _checkInternet();

      final record = CollectionRecord(
        sessionId: sessionId,
        supplierId: widget.supplier.supplierId.toString(),
        clearGlassKg: clearGlass,
        colouredGlassKg: colouredGlass,
        condition: _selectedCondition,
        collectionDate: DateTime.parse(collectionDateStr),
        synced: isOnline? 1 : 0,
        createdAt: now,
      );

      
      await provider.addCollection(record);
      provider.completeStop(widget.supplier.distanceFromPrevious);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isOnline? 'Collection submitted successfully!' : 'Collection saved offline!'), backgroundColor: Colors.green));
      _clearGlassController.clear();
      _colouredGlassController.clear();
      setState(() { _selectedCondition = 'Good'; });
      Navigator.pop(context, true);

    } catch (e) {
      debugPrint('❌ Submit Collection Error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Something went wrong: $e')));
    } finally {
      if (mounted) { setState(() { _isSubmitting = false; }); }
    }
  }
}