import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/trip_provider.dart';
import 'screens/trip_sequence_screen.dart';

Future<void> main() async {
  
  WidgetsFlutterBinding.ensureInitialized();

  final tripProvider = TripProvider();
  
  
  try {
    await tripProvider.loadTodayTrip();
  } catch (e) {
    
    debugPrint('Failed to auto-load trip on startup: $e');
  }

  runApp(
    ChangeNotifierProvider.value(
      value: tripProvider,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Waste Glass Collector',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const TripSequenceScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}