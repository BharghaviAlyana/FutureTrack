import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ApiService {
  static String get baseUrl {
    // Use localhost for web, emulator IP for Android
    if (kIsWeb) {
      return "http://127.0.0.1:5001";
    } else {
      return "http://10.0.2.2:5001"; // Android emulator
    }
  }

  static Future<String> getRoadmap(String career) async {
    final response = await http.post(
      Uri.parse("$baseUrl/generate-roadmap"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"career": career}),
    );

    final data = jsonDecode(response.body);
    return data["roadmap"];
  }
}
