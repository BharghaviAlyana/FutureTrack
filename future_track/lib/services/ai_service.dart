import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static Future<Map<String, dynamic>> generateRoadmap(
      Map<String, dynamic> profile) async {

    return {
      'id': 'ai_roadmap_1',
      'title': 'AI Generated Roadmap',
      'modules': [
        {
          'id': 'm1',
          'title': 'Basics',
          'topics': [
            {
              'id': 't1',
              'title': 'Intro',
              'resources': []
            }
          ],
          'locked': false,
          'progress': 0,
        }
      ]
    };
  }
}
