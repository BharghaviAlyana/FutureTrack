import 'package:firebase_database/firebase_database.dart';
import 'database_service.dart';

class FirebaseService {
  // Save user profile and career suggestions
  static Future<String?> saveCareerSuggestions({
    required Map<String, dynamic> userProfile,
    required List<dynamic> suggestedCareers,
  }) async {
    try {
      final recordRef = DatabaseService.instance.ref("careerSuggestions").push();
      await recordRef.set({
        "userProfile": userProfile,
        "suggestedCareers": suggestedCareers,
        "status": "suggested",
        "createdAt": DateTime.now().toIso8601String(),
        "userId": userProfile["email"] ?? "anonymous_${DateTime.now().millisecondsSinceEpoch}",
      });
      
      return recordRef.key; // Return the record ID for future updates
    } catch (e) {
      print("❌ Error saving career suggestions: $e");
      return null;
    }
  }
  
  // Save career selection immediately when user selects it
  static Future<String?> saveCareerSelection(String career) async {
    try {
      final recordRef = DatabaseService.instance.ref("userRoadmaps").push();
      await recordRef.set({
        "career": career,
        "status": "generating",
        "createdAt": DateTime.now().toIso8601String(),
        "userId": "user_${DateTime.now().millisecondsSinceEpoch}",
      });
      
      return recordRef.key; // Return the record ID for future updates
    } catch (e) {
      print("❌ Error saving career selection: $e");
      return null;
    }
  }
  
  // Update roadmap with complete AI-generated data
  static Future<bool> saveCompleteRoadmap({
    required String? recordId,
    required String career,
    required Map<String, dynamic> aiResult,
  }) async {
    try {
      final roadmapData = {
        "career": career,
        "status": "completed",
        "createdAt": DateTime.now().toIso8601String(),
        "completedAt": DateTime.now().toIso8601String(),
        "userId": "user_${DateTime.now().millisecondsSinceEpoch}",
        "overview": aiResult["overview"] ?? "Career roadmap for $career",
        "modules": aiResult["modules"] ?? [],
        "careerPath": aiResult["careerPath"] ?? career,
      };
      
      if (recordId != null) {
        // Update existing record
        await DatabaseService.instance.ref("userRoadmaps").child(recordId).update(roadmapData);
      } else {
        // Create new record if ID is missing
        await DatabaseService.instance.ref("userRoadmaps").push().set(roadmapData);
      }
      
      return true;
    } catch (e) {
      print("❌ Error saving roadmap: $e");
      return false;
    }
  }
  
  // Update roadmap status (generating, completed, error)
  static Future<bool> updateRoadmapStatus({
    required String? recordId,
    required String status,
    String? error,
  }) async {
    try {
      if (recordId == null) return false;
      
      final updates = {
        "status": status,
        "updatedAt": DateTime.now().toIso8601String(),
      };
      
      if (error != null) {
        updates["error"] = error;
      }
      
      await DatabaseService.instance.ref("userRoadmaps").child(recordId).update(updates);
      return true;
    } catch (e) {
      print("❌ Error updating roadmap status: $e");
      return false;
    }
  }
  
  // Get user's roadmap history
  static Future<List<Map<String, dynamic>>> getUserRoadmaps(String userId) async {
    try {
      final snapshot = await DatabaseService.instance.ref("userRoadmaps").orderByChild("userId").equalTo(userId).get();
      
      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return data.values.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      
      return [];
    } catch (e) {
      print("❌ Error fetching roadmaps: $e");
      return [];
    }
  }
  
  // Listen to real-time roadmap updates
  static Stream<DatabaseEvent> listenToRoadmapUpdates(String recordId) {
    return DatabaseService.instance.ref("userRoadmaps").child(recordId).onValue;
  }
}