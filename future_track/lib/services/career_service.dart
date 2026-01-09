import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../firebase_config.dart';
import 'database_service.dart';

import '../utils/firebase_utils.dart';
import 'ai_service.dart';

class CareerService {
  /// Fetch all career paths (for search bar)
  static Future<List<Map<String, dynamic>>> fetchAllCareerPaths() async {
    final snapshot = await DatabaseService.instance.ref('career_paths').get();

    if (!snapshot.exists) return [];
    final data = mapFromSnapshot(snapshot.value);

    final out = <Map<String, dynamic>>[];
    data.forEach((k, v) {
      if (v is Map) {
        out.add({'id': k, ...mapFromSnapshot(v)});
      }
    });
    return out;
  }

  /// Generate roadmap dynamically (AI logic placeholder)
  static List<Map<String, dynamic>> generateRoadmap(String careerId) {
    switch (careerId) {

      case 'ai_ml_engineer':
        return _buildSampleModules(['Python Foundations', 'Machine Learning Basics', 'Deep Learning']);

      case 'mobile_app_developer':
        return _buildSampleModules(['Flutter Basics', 'State Management', 'Firebase Integration']);

      case 'web_developer':
        return _buildSampleModules(['Frontend Basics', 'React Development', 'Backend Basics']);

      default:
        return _buildSampleModules(['Programming Foundations']);
    }
  }

  /// Helper to build modules with sample topics/resources for quick demo.
  static List<Map<String, dynamic>> _buildSampleModules(List<String> titles) {
    final now = DateTime.now();
    final roadmapId = 'sample_${now.millisecondsSinceEpoch}';
    final sampleTopics = {
      'Programming Foundations': ['Logic', 'Data Structures', 'Algorithms'],
      'Python Foundations': ['Syntax', 'Loops', 'Functions'],
      'Machine Learning Basics': ['Regression', 'Classification', 'Model Evaluation'],
      'Deep Learning': ['Neural Networks', 'CNN', 'RNN'],
      'Flutter Basics': ['Dart syntax', 'Widgets', 'Layouts'],
      'State Management': ['setState', 'Provider', 'Riverpod'],
      'Firebase Integration': ['Auth', 'Database', 'Storage'],
      'Frontend Basics': ['HTML', 'CSS', 'JavaScript'],
      'React Development': ['Components', 'Hooks', 'Routing'],
      'Backend Basics': ['Node.js', 'REST APIs', 'Databases'],
    };

    final sampleResources = {
      'Logic': [
        {'type': 'doc', 'title': 'Programming Logic Basics', 'url': 'https://www.geeksforgeeks.org/programming-logic/'},
      ],
      'Data Structures': [
        {'type': 'doc', 'title': 'DS Overview', 'url': 'https://www.geeksforgeeks.org/data-structures/'},
      ],
      'Algorithms': [
        {'type': 'doc', 'title': 'Algorithm Basics', 'url': 'https://www.geeksforgeeks.org/fundamentals-of-algorithms/'},
      ],
      'Syntax': [
        {'type': 'doc', 'title': 'Python Syntax', 'url': 'https://docs.python.org/3/tutorial/introduction.html'},
      ],
      'Dart syntax': [
        {'type': 'doc', 'title': 'Dart Language Tour', 'url': 'https://dart.dev/guides/language/language-tour'},
      ],
      'Widgets': [
        {'type': 'doc', 'title': 'Flutter Widgets', 'url': 'https://flutter.dev/docs/development/ui/widgets'},
      ],
      'Layouts': [
        {'type': 'doc', 'title': 'Flutter Layouts', 'url': 'https://flutter.dev/docs/development/ui/layout'},
      ],
    };

    final modules = <Map<String, dynamic>>[];
    for (var i = 0; i < titles.length; i++) {
      final title = titles[i];
      final topics = sampleTopics[title] ?? ['Topic 1', 'Topic 2', 'Topic 3'];
      final topicsList = <Map<String, dynamic>>[];
      for (var j = 0; j < topics.length; j++) {
        final t = topics[j];
        topicsList.add({
          'id': '${roadmapId}_m_${i}_t_$j',
          'title': t,
          'resources': sampleResources[t] ?? [
            {'type': 'doc', 'title': 'Docs', 'url': 'https://www.google.com/search?q=${Uri.encodeComponent(t)}'},
          ],
        });
      }
      modules.add({
        'id': '${roadmapId}_m_$i',
        'title': title,
        'topics': topicsList,
        'miniProject': 'Build a ${title} mini project',
        'projectInstructions': 'Create a small project demonstrating ${title} concepts and push to GitHub. Submit the repo URL.',
        'locked': i == 0 ? false : true,
        'progress': 0,
      });
    }
    return modules;
  }

  /// Save selected career + roadmap
  static Future<void> saveRoadmapForUser(
    String uid,
    String careerId,
    List<Map<String, dynamic>> roadmap,
  ) async {
    await DatabaseService.instance.ref('users/$uid').update({
      'selectedCareer': careerId,
      'roadmap': roadmap,
      'totalStars': 0,
      'streak': 0,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Helper to build a module
  static Map<String, dynamic> _module({
    required String title,
    required List<String> modules,
    required String project,
  }) {
    return {
      'title': title,
      'modules': modules,
      'miniProject': project,
      'completed': false,
      'stars': 0,
    };
  }

  /// Lightweight suggestion generator used when no persisted suggestions exist.
  /// Returns a list of suggestion maps with id/title/description/modules/confidence.
  static Future<List<Map<String, dynamic>>> generateSuggestions(Map<String, dynamic> profile) async {
    final skills = (profile['skills'] as List?)?.map((e) => e.toString().toLowerCase()).toList() ?? [];
    final List<Map<String, dynamic>> paths = [];

    void add(String title, String desc, List<String> modules, double score) {
      paths.add({
        'title': title,
        'description': desc,
        'modules': modules,
        'confidence': score,
      });
    }

    if (skills.any((s) => s.contains('flutter') || s.contains('dart') || s.contains('kotlin') || s.contains('java'))) {
      add('Mobile App Developer', 'Build cross-platform mobile apps using Flutter or native SDKs.', ['Dart & Flutter','State Management','Mobile UX','Firebase'], 0.86);
    }

    if (skills.any((s) => s.contains('html') || s.contains('css') || s.contains('react') || s.contains('javascript'))) {
      add('Frontend Developer', 'Create interactive user interfaces for web applications.', ['HTML & CSS','JavaScript ES6+','React / Vue','Responsive Design'], 0.8);
    }

    if (skills.any((s) => s.contains('python') || s.contains('ml') || s.contains('data'))) {
      add('AI / ML Engineer', 'Work on data pipelines and machine learning models.', ['Python for ML','Data Processing','Modeling & Evaluation','MLOps'], 0.78);
    }

    if (skills.any((s) => s.contains('node') || s.contains('express') || s.contains('firebase') || s.contains('rest'))) {
      add('Backend Developer', 'Develop APIs, databases and server-side logic.', ['Node.js','REST APIs','Databases','Authentication'], 0.74);
    }

    if (paths.isEmpty) {
      add('Software Engineer', 'General engineering foundations to find your area of interest.', ['Programming Basics','Algorithms','Version Control'], 0.6);
    }

    // Add ids and timestamps
    final now = DateTime.now();
    for (var i = 0; i < paths.length; i++) {
      paths[i]['id'] = '${now.millisecondsSinceEpoch}_$i';
      paths[i]['createdAt'] = now.toIso8601String();
    }

    return paths;
  }

  /// Persist generated suggestions under career_suggestions/<uid>
  static Future<void> saveSuggestionsForUser(String uid, List<Map<String, dynamic>> suggestions) async {
    await DatabaseService.instance.careerSuggestions(uid).set({'suggestions': suggestions, 'updatedAt': DateTime.now().toIso8601String()});
  }

  /// Generate a full user-specific roadmap (modules with topics and a mini-project)
  /// and persist it under `user_roadmaps/<uid>/<roadmapId>` so it's generated only once.
  static Future<Map<String, dynamic>> generateAndSaveRoadmapForUser(String uid, Map<String, dynamic> profile) async {
    // For now use local heuristic to pick a base career and then expand into modules
    // Try to use AI service first (if API key provided). If AI fails or is not available
    // fall back to the local heuristic generator.
    Map<String, dynamic>? roadmap;
    try {
      roadmap = await AIService.generateRoadmap(profile);
      // Basic validation: must contain non-empty modules with topics
      final now = DateTime.now();
      final aiRoadmapId = roadmap['id'] ?? 'ai_${now.millisecondsSinceEpoch}';
      bool valid = false;
      if (roadmap is Map && roadmap['modules'] is List) {
        final mods = (roadmap['modules'] as List);
        if (mods.isNotEmpty) {
          // ensure at least one module has topics
          for (final m in mods) {
            if (m is Map && m['topics'] is List && (m['topics'] as List).isNotEmpty) {
              valid = true;
              break;
            }
          }
        }
      }
      if (!valid) {
        debugPrint('AI returned roadmap but shape is unexpected (missing modules/topics). Will fall back.');
        try {
          await DatabaseService.instance.ref('user_roadmaps/$uid/failed_ai/$aiRoadmapId').set(jsonDecode(jsonEncode(roadmap)));
        } catch (e) {
          debugPrint('Failed to persist AI raw roadmap for debugging: $e');
        }
        roadmap = null;
      }
    } catch (e) {
      debugPrint('AI roadmap generation failed or not available: $e');
      try {
        final now = DateTime.now();
        await DatabaseService.instance.ref('user_roadmaps/$uid/ai_errors/${now.millisecondsSinceEpoch}').set({'error': e.toString(), 'time': now.toIso8601String()});
      } catch (ee) {
        debugPrint('Failed to persist AI error: $ee');
      }
    }

    // If AI didn't produce a roadmap, build a local one
    if (roadmap == null) {
      // local heuristic to pick a base career and then expand into modules
      final suggestions = await generateSuggestions(profile);
      final base = suggestions.isNotEmpty ? suggestions.first : {'title': 'Software Engineer'};

      // Build a roadmap id
      final now = DateTime.now();
      final roadmapId = 'roadmap_${now.millisecondsSinceEpoch}';

      // Create modules: for each suggested module title create topics and a mini-project
      final List<Map<String, dynamic>> modules = [];
      final sampleTopics = <String, List<String>>{
        'Dart & Flutter': ['Dart syntax', 'Widgets', 'State management', 'Layouts'],
        'State Management': ['setState', 'Provider', 'Riverpod'],
        'Mobile UX': ['Design basics', 'Navigation patterns'],
        'Firebase': ['Auth', 'Database', 'Storage'],
        'HTML & CSS': ['HTML5', 'CSS3', 'Flexbox', 'Grid'],
        'JavaScript ES6+': ['Variables', 'Promises', 'Async/Await', 'Fetch API'],
        'React / Vue': ['Components', 'Hooks/Composition', 'Routing'],
        'Python for ML': ['Numpy', 'Pandas', 'Data visualization'],
      };

      // Sample resources for some common topics so the UI shows links/examples
      final sampleResources = <String, List<Map<String, String>>>{
        'Dart syntax': [
          {'type': 'doc', 'title': 'Dart Language Tour', 'url': 'https://dart.dev/guides/language/language-tour'},
          {'type': 'tutorial', 'title': 'Dart by Example', 'url': 'https://www.geeksforgeeks.org/dart-programming-language/'},
          {'type': 'video', 'title': 'Dart Basics - YouTube', 'url': 'https://www.youtube.com/results?search_query=Dart+language+basics'},
        ],
        'Widgets': [
          {'type': 'doc', 'title': 'Flutter Widgets', 'url': 'https://flutter.dev/docs/development/ui/widgets'},
          {'type': 'tutorial', 'title': 'Build layouts in Flutter', 'url': 'https://flutter.dev/docs/development/ui/layout'},
          {'type': 'video', 'title': 'Flutter Widgets - YouTube', 'url': 'https://www.youtube.com/results?search_query=flutter+widgets+tutorial'},
        ],
        'State management': [
          {'type': 'doc', 'title': 'State management - Flutter', 'url': 'https://flutter.dev/docs/development/data-and-backend/state-mgmt/intro'},
          {'type': 'tutorial', 'title': 'Provider package', 'url': 'https://pub.dev/packages/provider'},
          {'type': 'video', 'title': 'Flutter State Management', 'url': 'https://www.youtube.com/results?search_query=flutter+state+management'},
        ],
        'Layouts': [
          {'type': 'doc', 'title': 'Flutter Layouts', 'url': 'https://flutter.dev/docs/development/ui/layout'},
          {'type': 'tutorial', 'title': 'Understanding Flex and Expanded', 'url': 'https://flutter.dev/docs/development/ui/layout/constraints'},
        ],
        'setState': [
          {'type': 'doc', 'title': 'setState docs', 'url': 'https://api.flutter.dev/flutter/widgets/State/setState.html'},
        ],
        'Provider': [
          {'type': 'doc', 'title': 'Provider package docs', 'url': 'https://pub.dev/packages/provider'},
        ],
        'Riverpod': [
          {'type': 'doc', 'title': 'Riverpod docs', 'url': 'https://riverpod.dev/'},
        ],
        'Neural Networks': [
          {'type': 'doc', 'title': 'Neural networks (Wikipedia)', 'url': 'https://en.wikipedia.org/wiki/Artificial_neural_network'},
        ],
        'Numpy': [
          {'type': 'doc', 'title': 'NumPy documentation', 'url': 'https://numpy.org/doc/'},
        ],
        'Pandas': [
          {'type': 'doc', 'title': 'Pandas documentation', 'url': 'https://pandas.pydata.org/docs/'},
        ],
      };

      // Use modules from suggestion if present
      final suggestedModules = (base['modules'] as List?)?.cast<String>() ?? ['Programming Basics', 'Fundamentals'];

      for (var i = 0; i < suggestedModules.length; i++) {
        final title = suggestedModules[i];
        final topics = sampleTopics[title] ?? [
          '$title - Topic 1',
          '$title - Topic 2',
          '$title - Topic 3',
        ];

        modules.add({
          'id': '${roadmapId}_m_$i',
          'title': title,
          'topics': topics.map((t) {
            final topicId = '${roadmapId}_m_${i}_t_${topics.indexOf(t)}';
            // attach sample resources when available
            final resources = sampleResources[t] ?? [
              {'type': 'doc', 'title': 'Official docs', 'url': 'https://www.google.com/search?q=${Uri.encodeComponent(t)}'},
              {'type': 'video', 'title': 'YouTube search', 'url': 'https://www.youtube.com/results?search_query=${Uri.encodeComponent(t)}'},
            ];
            return {'id': topicId, 'title': t, 'resources': resources};
          }).toList(),
          'miniProject': 'Build a ${title} mini project',
          'projectInstructions': 'Create a small project demonstrating ${title} concepts and push to GitHub. Submit the repo URL.',
          'locked': i == 0 ? false : true,
          'progress': 0,
        });
      }

      roadmap = {
        'id': roadmapId,
        'title': base['title'] ?? 'Roadmap',
        'generatedAt': DateTime.now().toIso8601String(),
        'modules': modules,
      };
    }

    // Ensure roadmap has an id
    final roadmapId = roadmap['id'] ?? 'roadmap_${DateTime.now().millisecondsSinceEpoch}';

    // Ensure modules have ids and topics have resource arrays
    final modulesList = (roadmap['modules'] as List).cast<Map>().toList();
    for (var i = 0; i < modulesList.length; i++) {
      final m = Map<String, dynamic>.from(modulesList[i]);
      m['id'] = m['id'] ?? '${roadmapId}_m_$i';
      final topics = (m['topics'] as List?)?.cast<Map>() ?? [];
      for (var j = 0; j < topics.length; j++) {
        final t = Map<String, dynamic>.from(topics[j]);
        t['id'] = t['id'] ?? '${m['id']}_t_$j';
        t['resources'] = (t['resources'] as List?) ?? [];
        topics[j] = t;
      }
      m['topics'] = topics;
      m['locked'] = m['locked'] ?? (i == 0 ? false : true);
      m['progress'] = m['progress'] ?? 0;
      modulesList[i] = m;
    }

    final finalRoadmap = {
      'id': roadmapId,
      'title': roadmap['title'] ?? 'Roadmap',
      'generatedAt': roadmap['generatedAt'] ?? DateTime.now().toIso8601String(),
      'modules': modulesList,
    };

  // Normalize to plain Maps/Lists by encoding/decoding JSON to avoid LinkedHashMap runtime type issues
  final normalized = jsonDecode(jsonEncode(finalRoadmap));
  await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId').set(normalized);
    // Also store pointer to active roadmap
    await DatabaseService.instance.ref('profiles/$uid/activeRoadmap').set(roadmapId);

    return finalRoadmap;
  }
}
