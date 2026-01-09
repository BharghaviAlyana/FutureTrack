import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import 'roadmap_screen.dart';

class CareerPathScreen extends StatefulWidget {
  final String resumeLink;
  final Function(Map<String, dynamic> careerDetails, Map<String, dynamic> userProfile)? onCareerSelected;

  CareerPathScreen({Key? key, required this.resumeLink, this.onCareerSelected}) : super(key: key);

  @override
  State<CareerPathScreen> createState() => _CareerPathScreenState();
}

class _CareerPathScreenState extends State<CareerPathScreen> {
  String? selectedCareerPath;
  String? finalSelectedCareer; // This is the final selection that cannot be changed
  bool isLoading = true;
  bool _disposed = false;
  List<Map<String, dynamic>> suggestedCareers = [];
  Map<String, dynamic>? userProfile;
  String? errorMessage;
  bool hasExistingSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfileAndSuggestCareers();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _loadUserProfileAndSuggestCareers() async {
    try {
      debugPrint("📋 Loading user profile...");
      
      // Get current user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("User not logged in");
      }

      // Load user profile from Firebase
      final profileRef = DatabaseService.instance.userProfile(user.uid);
      final snapshot = await profileRef.get();
      
      if (!snapshot.exists) {
        throw Exception("Profile not found. Please complete your profile first.");
      }

      userProfile = Map<String, dynamic>.from(snapshot.value as Map);
      debugPrint("✅ Profile loaded for: ${userProfile!['firstName']}");

      // Check for existing career suggestions first
      await _checkExistingCareerSuggestions(user.uid);
      
      // Only generate new suggestions if none exist
      if (!hasExistingSuggestions && suggestedCareers.isEmpty) {
        debugPrint("🚀 No existing suggestions found, generating new ones...");
        await _getSuggestedCareerPaths(user.uid);
      } else {
        debugPrint("♻️ Using existing career suggestions, skipping AI generation");
      }
      
    } catch (e) {
      debugPrint("❌ Error loading profile: $e");
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _checkExistingCareerSuggestions(String userId) async {
    try {
      debugPrint("🔍 Checking for existing career suggestions for user: $userId");
      
      // Check if user has made a final career selection first
      final selectionRef = DatabaseService.instance.ref('career_selections/$userId');
      final selectionSnapshot = await selectionRef.get();
      
      if (selectionSnapshot.exists) {
        // User has already made a final selection
        debugPrint("✅ Found final career selection");
        final selectionValue = selectionSnapshot.value;
        Map<String, dynamic> selectionData;
        
        // Handle different types of data from Firebase
        if (selectionValue is Map) {
          selectionData = Map<String, dynamic>.from(selectionValue);
        } else {
          debugPrint("⚠️ Unexpected selection data type: ${selectionValue.runtimeType}");
          return;
        }
        
        finalSelectedCareer = selectionData['selectedCareer'];
        
        // Safely parse suggested careers
        if (selectionData['suggestedCareers'] is List) {
          suggestedCareers = List<Map<String, dynamic>>.from(
            (selectionData['suggestedCareers'] as List).map((item) => 
              item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{}
            )
          );
        } else {
          suggestedCareers = [];
        }
        
        selectedCareerPath = finalSelectedCareer;
        hasExistingSuggestions = true;
        
        setState(() {
          isLoading = false;
        });
        
        debugPrint("✅ Loaded final career selection: $finalSelectedCareer with ${suggestedCareers.length} suggestions");
        return;
      }
      
      // Check if user has existing career suggestions
      final suggestionsRef = DatabaseService.instance.careerSuggestions(userId);
      final suggestionsSnapshot = await suggestionsRef.get();
      
      if (suggestionsSnapshot.exists) {
        // User has suggestions but hasn't made final selection
        debugPrint("✅ Found existing career suggestions");
        final suggestionsValue = suggestionsSnapshot.value;
        Map<String, dynamic> suggestionsData;
        
        // Handle different types of data from Firebase
        if (suggestionsValue is Map) {
          suggestionsData = Map<String, dynamic>.from(suggestionsValue);
        } else {
          debugPrint("⚠️ Unexpected suggestions data type: ${suggestionsValue.runtimeType}");
          return;
        }
        
        // Safely parse suggested careers
        if (suggestionsData['suggestedCareers'] is List) {
          suggestedCareers = List<Map<String, dynamic>>.from(
            (suggestionsData['suggestedCareers'] as List).map((item) => 
              item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{}
            )
          );
        } else {
          suggestedCareers = [];
        }
        
        hasExistingSuggestions = true;
        
        setState(() {
          isLoading = false;
        });
        
        debugPrint("✅ Loaded ${suggestedCareers.length} existing career suggestions");
      } else {
        debugPrint("ℹ️ No existing career suggestions found, will generate new ones");
      }
      
    } catch (e) {
      debugPrint("❌ Error checking existing suggestions: $e");
      // Continue with generating new suggestions
    }
  }

  Future<void> _getSuggestedCareerPaths(String userId) async {
    try {
      debugPrint("🤖 Getting personalized career suggestions...");
      
      // Use platform-aware URL
      final baseUrl = kIsWeb ? "http://127.0.0.1:5001" : "http://10.0.2.2:5001";
      final url = "$baseUrl/suggest-careers";
      
      debugPrint("🔗 Connecting to AI server at: $url");
      
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userProfile": userProfile,
        }),
      ).timeout(Duration(seconds: 10)); // Reduced timeout to 10 seconds

      debugPrint("📡 AI server response status: ${response.statusCode}");
      
      if (response.statusCode != 200) {
        debugPrint("❌ AI server error: ${response.statusCode} - ${response.body}");
        throw Exception("AI server returned status ${response.statusCode}");
      }

      final decoded = jsonDecode(response.body);
      
      if (decoded["result"] == null) {
        throw Exception("AI server returned null result");
      }
      
      final aiResult = jsonDecode(decoded["result"]);
      final careers = List<Map<String, dynamic>>.from(aiResult["careers"] ?? []);

      if (careers.isEmpty) {
        throw Exception("AI server returned empty career suggestions");
      }

      // Save suggested careers to Firebase for persistence
      final suggestionsRef = DatabaseService.instance.careerSuggestions(userId);
      await suggestionsRef.set({
        'suggestedCareers': careers,
        'generatedAt': DateTime.now().toIso8601String(),
        'userProfile': userProfile,
      });

      setState(() {
        suggestedCareers = careers;
        isLoading = false;
      });

      debugPrint("✅ Generated and saved ${suggestedCareers.length} personalized career suggestions");
      
    } catch (e) {
      debugPrint("❌ Error getting career suggestions: $e");
      
      // Check if it's a connectivity issue
      String errorMessage = "Failed to generate career suggestions.";
      if (e.toString().contains("Failed to connect") || 
          e.toString().contains("Connection refused") ||
          e.toString().contains("TimeoutException")) {
        errorMessage = "AI server is not available. Please make sure the backend server is running on port 5001.";
      } else if (e.toString().contains("FormatException")) {
        errorMessage = "AI server returned invalid response format.";
      }
      
      // As a fallback, create basic career suggestions based on user profile
      debugPrint("🔄 Creating fallback career suggestions...");
      await _createFallbackCareerSuggestions(userId);
    }
  }

  Future<void> _createFallbackCareerSuggestions(String userId) async {
    try {
      // Get user's education field for relevant suggestions
      final education = userProfile?['education']?['college']?['branchOrStudy']?.toString() ?? '';
      final skills = List<String>.from(userProfile?['skills'] ?? []);
      
      List<Map<String, dynamic>> fallbackCareers = [];
      
      // Create relevant suggestions based on education field
      if (education.toLowerCase().contains('computer') || 
          education.toLowerCase().contains('it') ||
          education.toLowerCase().contains('software')) {
        fallbackCareers = [
          {
            "title": "Software Developer",
            "description": "Build applications and systems using programming languages. Perfect match for your $education background.",
            "match": 90,
            "growth": "High Growth",
            "averageSalary": "\$70,000 - \$120,000",
            "reasons": [
              "Strong alignment with $education education",
              "High demand in current job market",
              "Excellent growth opportunities"
            ]
          },
          {
            "title": "Full Stack Developer",
            "description": "Work on both frontend and backend development. Great fit for your technical education background.",
            "match": 85,
            "growth": "High Growth",
            "averageSalary": "\$75,000 - \$130,000",
            "reasons": [
              "Matches your educational background",
              "Versatile role with good prospects"
            ]
          },
          {
            "title": "Data Analyst",
            "description": "Analyze and interpret data to help businesses make informed decisions.",
            "match": 80,
            "growth": "High Growth",
            "averageSalary": "\$60,000 - \$100,000",
            "reasons": [
              "Growing field with strong demand",
              "Good fit for analytical skills"
            ]
          }
        ];
      } else if (education.toLowerCase().contains('business') ||
                 education.toLowerCase().contains('management')) {
        fallbackCareers = [
          {
            "title": "Business Analyst",
            "description": "Bridge the gap between business needs and technical solutions.",
            "match": 85,
            "growth": "Moderate Growth",
            "averageSalary": "\$65,000 - \$110,000",
            "reasons": [
              "Perfect match for business education",
              "Strong analytical component"
            ]
          },
          {
            "title": "Project Manager",
            "description": "Lead and coordinate projects across different teams and departments.",
            "match": 80,
            "growth": "Moderate Growth",
            "averageSalary": "\$70,000 - \$120,000",
            "reasons": [
              "Leverages business management skills",
              "Leadership opportunities"
            ]
          }
        ];
      } else {
        // Generic suggestions for any field
        fallbackCareers = [
          {
            "title": "Technology Consultant",
            "description": "Help businesses implement and optimize technology solutions.",
            "match": 75,
            "growth": "High Growth",
            "averageSalary": "\$80,000 - \$140,000",
            "reasons": [
              "Combines technical and business skills",
              "Fast-growing field"
            ]
          },
          {
            "title": "Digital Marketing Specialist",
            "description": "Create and manage online marketing campaigns for businesses.",
            "match": 70,
            "growth": "High Growth",
            "averageSalary": "\$50,000 - \$85,000",
            "reasons": [
              "Growing digital economy",
              "Creative and analytical work"
            ]
          }
        ];
      }

      // Save fallback suggestions to Firebase
      final suggestionsRef = DatabaseService.instance.careerSuggestions(userId);
      await suggestionsRef.set({
        'suggestedCareers': fallbackCareers,
        'generatedAt': DateTime.now().toIso8601String(),
        'userProfile': userProfile,
        'fallback': true,
      });

      setState(() {
        suggestedCareers = fallbackCareers;
        isLoading = false;
      });

      debugPrint("✅ Created ${fallbackCareers.length} fallback career suggestions");
      
    } catch (e) {
      debugPrint("❌ Error creating fallback suggestions: $e");
      setState(() {
        errorMessage = "Unable to generate career suggestions. Please try again.";
        isLoading = false;
      });
    }
  }

  Future<void> _saveFinalCareerSelection() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || selectedCareerPath == null) return;

      debugPrint("💾 Saving final career selection: $selectedCareerPath");

      // Find the full career details for the selected career
      Map<String, dynamic>? finalCareerDetails;
      for (final career in suggestedCareers) {
        if (career['title'] == selectedCareerPath) {
          finalCareerDetails = career;
          break;
        }
      }

      debugPrint("💾 Final career details: $finalCareerDetails");

      // Save the final selection to Firebase
      final selectionRef = DatabaseService.instance.ref('career_selections/${user.uid}');
      await selectionRef.set({
        'selectedCareer': selectedCareerPath,
        'finalCareer': finalCareerDetails, // Add the complete career details
        'selectedAt': DateTime.now().toIso8601String(),
        'suggestedCareers': suggestedCareers, // Keep the original suggestions
        'userProfile': userProfile,
      });

      setState(() {
        finalSelectedCareer = selectedCareerPath;
      });

      debugPrint("✅ Final career selection saved successfully");

    } catch (e) {
      debugPrint("❌ Error saving final career selection: $e");
      // Show error to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving selection: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0B1220),
      child: isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    "Analyzing your profile...",
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "AI is generating personalized career suggestions based on your education, skills, and interests",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.red, size: 64),
                      const SizedBox(height: 16),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            errorMessage = null;
                            isLoading = true;
                          });
                          _loadUserProfileAndSuggestCareers();
                        },
                        child: const Text("Try Again"),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Page Title
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      child: const Text(
                        "Your Personalized Career Paths",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    
                    // Header with user info
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111A2E),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hi ${userProfile?['firstName']} ${userProfile?['lastName']}! 👋",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            finalSelectedCareer != null
                                ? "🎯 You have selected $finalSelectedCareer as your career path. This is your final choice and cannot be changed."
                                : "Based on your education in ${userProfile?['education']?['college']?['branchOrStudy'] ?? 'your field'}, your skills, and interests, here are AI-recommended career paths tailored for you:",
                            style: TextStyle(
                              fontSize: 14,
                              color: finalSelectedCareer != null ? Colors.orange : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Career suggestions list
                    Expanded(
                      child: suggestedCareers.isEmpty
                          ? const Center(
                              child: Text(
                                "No career suggestions available",
                                style: TextStyle(color: Colors.white, fontSize: 16),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: suggestedCareers.length,
                              itemBuilder: (context, index) {
                                final career = suggestedCareers[index];
                                final isSelected = selectedCareerPath == career["title"];
                                
                                return Card(
                                  color: const Color(0xFF111A2E),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isSelected ? Colors.blue : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: RadioListTile<String>(
                                    title: Text(
                                      career["title"] ?? "Unknown Career",
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 8),
                                        Text(
                                          career["description"] ?? "",
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.blue.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                "Match: ${career['match']}%",
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.blue,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.green.withOpacity(0.2),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                career["growth"] ?? "Growing",
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (career["averageSalary"] != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            "💰 ${career['averageSalary']}",
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.green,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    value: career["title"],
                                    groupValue: selectedCareerPath,
                                    onChanged: finalSelectedCareer != null ? null : (value) {
                                      setState(() {
                                        selectedCareerPath = value;
                                      });
                                    },
                                    activeColor: Colors.blue,
                                    controlAffinity: ListTileControlAffinity.trailing,
                                  ),
                                );
                              },
                            ),
                    ),

                    // Action buttons
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Confirm Selection Button (only show if no final selection)
                          if (finalSelectedCareer == null && selectedCareerPath != null)
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () async {
                                  await _saveFinalCareerSelection();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  "Confirm $selectedCareerPath as Final Choice",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          
                          // Generate Roadmap Button
                          if (finalSelectedCareer == null && selectedCareerPath != null)
                            const SizedBox(height: 12),
                          
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: selectedCareerPath != null
                                  ? () {
                                      final selectedCareer = suggestedCareers.firstWhere(
                                        (career) => career["title"] == selectedCareerPath,
                                      );

                                      // Use callback to switch to roadmap view in dashboard
                                      if (widget.onCareerSelected != null && userProfile != null) {
                                        widget.onCareerSelected!(selectedCareer, userProfile!);
                                      } else {
                                        // Fallback to navigation if callback not available
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => RoadmapScreen(
                                              selectedCareer: selectedCareer["title"],
                                              resumeLink: userProfile?["resumeLink"] ?? widget.resumeLink,
                                              userProfile: userProfile,
                                              careerDetails: selectedCareer,
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: finalSelectedCareer != null ? Colors.green : Colors.blue,
                                disabledBackgroundColor: Colors.grey,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                selectedCareerPath != null
                                    ? finalSelectedCareer != null
                                        ? "Continue with $selectedCareerPath Roadmap"
                                        : "Generate Roadmap for $selectedCareerPath"
                                    : "Select a Career Path First",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
