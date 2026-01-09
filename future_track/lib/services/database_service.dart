import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_config.dart';

/// Singleton service for Firebase Realtime Database operations
class DatabaseService {
  static DatabaseService? _instance;
  static FirebaseDatabase? _database;
  
  // Private constructor
  DatabaseService._() {
    // Initialize database only once in constructor
    if (_database == null) {
      _database = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: kFirebaseDatabaseUrl,
      );
    }
  }

  /// Get the singleton instance
  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  /// Get the Firebase Database instance (singleton)
  static FirebaseDatabase get database {
    if (_database == null) {
      throw Exception('Database not properly initialized');
    }
    return _database!;
  }

  /// Get a reference to a specific path
  DatabaseReference ref(String path) {
    return database.ref(path);
  }

  /// Get user profile reference
  DatabaseReference userProfile(String userId) {
    return ref('profiles/$userId');
  }

  /// Get career suggestions reference
  DatabaseReference careerSuggestions(String userId) {
    return ref('career_suggestions/$userId');
  }

  /// Get roadmap reference
  DatabaseReference roadmaps(String userId) {
    return ref('roadmaps/$userId');
  }
}