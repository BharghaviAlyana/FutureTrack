import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';

import '../firebase_config.dart';
import '../utils/firebase_utils.dart';
import 'database_service.dart';

/// Small helper service to load/save user roadmaps and module progress.
class UserRoadmapService {
  /// Load the active roadmap for a user. Returns null if none.
  static Future<Map<String, dynamic>?> loadActiveRoadmap(String uid) async {
    final profSnap = await DatabaseService.instance.ref('profiles/$uid/activeRoadmap').get();
    if (!profSnap.exists || profSnap.value == null) return null;
    final roadmapId = profSnap.value.toString();
    final snap = await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId').get();
    if (!snap.exists || snap.value == null) return null;
    // Use mapFromSnapshot to normalize LinkedHashMap<dynamic,dynamic> shapes returned by the Realtime DB
    return mapFromSnapshot(snap.value);
  }

  /// Save/overwrite a roadmap for user at user_roadmaps/<uid>/<roadmapId>
  static Future<void> saveRoadmap(String uid, Map<String, dynamic> roadmap) async {
    final roadmapId = roadmap['id'] as String;
    await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId').set(roadmap);
    await DatabaseService.instance.ref('profiles/$uid/activeRoadmap').set(roadmapId);
  }

  /// Update module progress and locked state for a user's roadmap.
  static Future<void> updateModuleProgress(String uid, String roadmapId, String moduleId, Map<String, dynamic> moduleState) async {
    // Load roadmap and modules
    final roadmapSnap = await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId').get();
    if (!roadmapSnap.exists || roadmapSnap.value == null) return;
    final roadmap = Map<String, dynamic>.from(roadmapSnap.value as Map);

    List<Map<String, dynamic>> modulesList = [];
    final rawModules = roadmap['modules'];
    if (rawModules is List) {
      modulesList = rawModules.cast<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } else if (rawModules is Map) {
      // convert map of id->module to list
      modulesList = (rawModules as Map).values.map((m) => Map<String, dynamic>.from(m as Map)).toList();
    } else {
      // unknown structure
      return;
    }

    // Find module by id and update it
    var found = false;
    for (var i = 0; i < modulesList.length; i++) {
      if ((modulesList[i]['id'] ?? '').toString() == moduleId) {
        modulesList[i] = {...modulesList[i], ...moduleState};
        found = true;
        break;
      }
    }
    // If not found and modules stored as map-like, try to update by key
    if (!found && rawModules is Map && rawModules.containsKey(moduleId)) {
      final m = Map<String, dynamic>.from(rawModules[moduleId] as Map);
      final updated = {...m, ...moduleState};
      rawModules[moduleId] = updated;
      await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId/modules').set(rawModules);
      return;
    }

    // Recompute locks: default locked except first; unlock next if previous completed
    for (var i = 0; i < modulesList.length; i++) {
      modulesList[i]['locked'] = i == 0 ? false : true;
    }
    for (var i = 1; i < modulesList.length; i++) {
      final prev = modulesList[i - 1];
      final completed = (prev['progress'] ?? 0) >= 100;
      if (completed) modulesList[i]['locked'] = false;
    }

    // Write back modules array
    await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId/modules').set(modulesList);
  }

  /// Save a project submission under user_roadmaps/<uid>/<roadmapId>/submissions/<moduleId>
  static Future<void> submitProject(String uid, String roadmapId, String moduleId, String githubUrl) async {
    final submission = {
      'githubUrl': githubUrl,
      'submittedAt': DateTime.now().toIso8601String(),
      'verified': false,
    };
    await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId/submissions/$moduleId').set(submission);
  }

  /// Mark submission as verified (this should be done by an instructor or automated verification pipeline).
  static Future<void> verifySubmission(String uid, String roadmapId, String moduleId) async {
    await DatabaseService.instance.ref('user_roadmaps/$uid/$roadmapId/submissions/$moduleId/verified').set(true);
  }
}
