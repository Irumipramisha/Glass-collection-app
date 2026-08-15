import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/supplier.dart';
import '../models/collection.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.91.9:5065/api';
  
  // static const String baseUrl = 'http://10.0.2.2:5065/api';

  Future<TripData> getTodayTrip() async {
    final response = await http.get(
      Uri.parse('$baseUrl/trips/today'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return TripData.fromJson(data);
    } else {
      throw Exception('Failed to load trip: ${response.statusCode}');
    }
  }

  Future<List<Collection>> getCollections() async {
    final response = await http.get(
      Uri.parse('$baseUrl/collections'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Collection.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load collections: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> submitCollection(CollectionRecord record) async {
    final data = record.toJson();
    final response = await http.post(
      Uri.parse('$baseUrl/collections'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to submit collection: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> syncCollections(List<CollectionRecord> records) async {
    final List<Map<String, dynamic>> data = records.map((r) => r.toJson()).toList();
    final response = await http.post(
      Uri.parse('$baseUrl/collections/sync'), // <-- me endpoint eka dan controller eke thiyenawa
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to sync collections: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> getTripReport() async {
    final response = await http.get(
      Uri.parse('$baseUrl/report'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get trip report: ${response.statusCode}',);
    }
  }
}