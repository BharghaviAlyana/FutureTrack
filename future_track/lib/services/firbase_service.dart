import 'package:firebase_database/firebase_database.dart';
import 'database_service.dart';

class FirebaseService {
  static Future<void> saveCareerRoadmap(
      String career, String roadmap) async {
    final db = DatabaseService.instance.ref("careerSelections");
    await db.push().set({
      "career": career,
      "roadmap": roadmap,
      "timestamp": DateTime.now().toIso8601String(),
    });
  }
}
