import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import 'roadmap_screen.dart';

class CareerPathScreen extends StatefulWidget {
  final String resumeLink;
  final Function(Map<String, dynamic> careerDetails, Map<String, dynamic> userProfile)? onCareerSelected;

  const CareerPathScreen({Key? key, required this.resumeLink, this.onCareerSelected}) : super(key: key);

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
      
      // Always regenerate suggestions from latest profile unless user already finalized.
      if (finalSelectedCareer == null) {
        debugPrint("🚀 Generating profile-matched career suggestions...");
        await _getSuggestedCareerPaths(user.uid);
      } else {
        debugPrint("♻️ Final career already selected, reusing stored suggestions");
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
      
      // Add debug logs to verify data retrieval and UI update
      if (suggestionsSnapshot.exists) {
        debugPrint("✅ Found existing career suggestions in Firebase");
        final suggestionsValue = suggestionsSnapshot.value;
        Map<String, dynamic> suggestionsData;

        if (suggestionsValue is Map) {
          suggestionsData = Map<String, dynamic>.from(suggestionsValue);
          debugPrint("📋 Suggestions data: ${suggestionsData}");

          if (suggestionsData['suggestedCareers'] is List) {
            suggestedCareers = List<Map<String, dynamic>>.from(
              (suggestionsData['suggestedCareers'] as List).map((item) =>
                item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{}
              )
            );
            debugPrint("✅ Parsed ${suggestedCareers.length} career suggestions");
          } else {
            debugPrint("⚠️ No valid career suggestions found in Firebase");
            suggestedCareers = [];
          }
        } else {
          debugPrint("⚠️ Unexpected suggestions data type: ${suggestionsValue.runtimeType}");
          suggestedCareers = [];
        }

        hasExistingSuggestions = suggestedCareers.isNotEmpty;
        setState(() {
          isLoading = false;
        });
      } else {
        debugPrint("ℹ️ No existing career suggestions found in Firebase");
      }
      
    } catch (e) {
      debugPrint("❌ Error checking existing suggestions: $e");
      // Continue with generating new suggestions
    }
  }

  Future<void> _getSuggestedCareerPaths(String userId) async {
    try {
      debugPrint("🧠 Matching careers from profile...");

      if (userProfile == null || userProfile!.isEmpty) {
        debugPrint("⚠️ User profile is empty. Cannot generate career suggestions.");
        setState(() {
          errorMessage = "User profile is incomplete. Please update your profile.";
          isLoading = false;
        });
        return;
      }

      final careers = _generateMatchedCareerSuggestions(userProfile!);

      // Save suggested careers to Firebase for persistence
      final suggestionsRef = DatabaseService.instance.careerSuggestions(userId);
      await suggestionsRef.set({
        'suggestedCareers': careers,
        'generatedAt': DateTime.now().toIso8601String(),
        'userProfile': userProfile,
        'generatedBy': 'profile_matcher_v1',
      });

      setState(() {
        suggestedCareers = careers;
        isLoading = false;
      });

      debugPrint("✅ Generated and saved ${suggestedCareers.length} matched career suggestions");
      
    } catch (e) {
      debugPrint("❌ Error getting career suggestions: $e");
      setState(() {
        suggestedCareers = [];
        isLoading = false;
        errorMessage = "Unable to generate career suggestions right now.";
      });
    }
  }

  List<Map<String, dynamic>> _generateMatchedCareerSuggestions(
      Map<String, dynamic> profile) {
    final education = (profile['education']?['college']?['branchOrStudy'] ?? '')
        .toString()
        .toLowerCase();
    final skills = (profile['skills'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        [];
    final interests = (profile['interests'] as List?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ??
        [];
    final profileText = '$education ${skills.join(" ")} ${interests.join(" ")}';

    final catalog = _careerCatalog();
    final scored = <Map<String, dynamic>>[];

    for (final career in catalog) {
      final keywords = (career['keywords'] as List<String>);
      final matched = keywords.where((k) => profileText.contains(k)).toList();

      if (matched.isEmpty) continue; // show only matched careers

      final base = 55;
      final bonus = (matched.length * 8).clamp(0, 35);
      final match = (base + bonus).clamp(55, 95);

      scored.add({
        'title': career['title'],
        'description': career['description'],
        'growth': career['growth'],
        'averageSalary': career['averageSalary'],
        'match': match,
        'reasons': [
          'Matched skills/interests: ${matched.take(3).join(", ")}',
        ],
      });
    }

    scored.sort((a, b) => (b['match'] as int).compareTo(a['match'] as int));
    return scored.take(7).toList(); // personalized subset; differs by user
  }

  List<Map<String, dynamic>> _careerCatalog() {
    return [
      {
        'title': 'Full Stack Developer',
        'description':
            'Combines front-end and back-end development skills to build complete web applications.',
        'growth': 'High Growth',
        'averageSalary': '\$75,000 - \$130,000',
        'keywords': ['full stack', 'react', 'node', 'express', 'api', 'javascript', 'web']
      },
      {
        'title': 'Data Scientist',
        'description':
            'Focuses on analyzing and interpreting complex data to provide actionable insights.',
        'growth': 'High Growth',
        'averageSalary': '\$90,000 - \$160,000',
        'keywords': ['data', 'python', 'statistics', 'pandas', 'analytics', 'sql']
      },
      {
        'title': 'Cybersecurity Specialist',
        'description':
            'Protects systems, networks, and data from cyber threats and vulnerabilities.',
        'growth': 'High Growth',
        'averageSalary': '\$85,000 - \$150,000',
        'keywords': ['security', 'cyber', 'network', 'ethical hacking', 'siem', 'soc']
      },
      {
        'title': 'Cloud Solutions Architect',
        'description':
            'Designs and manages cloud computing solutions for businesses.',
        'growth': 'High Growth',
        'averageSalary': '\$110,000 - \$180,000',
        'keywords': ['cloud', 'aws', 'azure', 'gcp', 'architecture', 'devops']
      },
      {
        'title': 'Artificial Intelligence Engineer',
        'description':
            'Develops AI models and systems to solve real-world problems.',
        'growth': 'High Growth',
        'averageSalary': '\$100,000 - \$175,000',
        'keywords': ['ai', 'artificial intelligence', 'nlp', 'llm', 'deep learning', 'python']
      },
      {
        'title': 'Digital Marketing Specialist',
        'description':
            'Uses digital platforms to promote products and services effectively.',
        'growth': 'High Growth',
        'averageSalary': '\$50,000 - \$90,000',
        'keywords': ['marketing', 'seo', 'sem', 'content', 'social media', 'analytics']
      },
      {
        'title': 'UI/UX Designer',
        'description':
            'Designs user-friendly and visually appealing interfaces for digital products.',
        'growth': 'Moderate Growth',
        'averageSalary': '\$65,000 - \$120,000',
        'keywords': ['ui', 'ux', 'figma', 'design', 'wireframe', 'prototype']
      },
      {
        'title': 'Mobile App Developer',
        'description':
            'Specializes in creating applications for mobile platforms like iOS and Android.',
        'growth': 'High Growth',
        'averageSalary': '\$80,000 - \$140,000',
        'keywords': ['mobile', 'android', 'ios', 'flutter', 'react native', 'kotlin', 'swift']
      },
      {
        'title': 'DevOps Engineer',
        'description':
            'Focuses on automating and streamlining software development and IT operations.',
        'growth': 'High Growth',
        'averageSalary': '\$95,000 - \$160,000',
        'keywords': ['devops', 'docker', 'kubernetes', 'ci/cd', 'jenkins', 'terraform']
      },
      {
        'title': 'Game Developer',
        'description':
            'Designs and develops video games for various platforms.',
        'growth': 'Moderate Growth',
        'averageSalary': '\$65,000 - \$125,000',
        'keywords': ['game', 'unity', 'unreal', 'c#', 'graphics', 'gameplay']
      },
      {
        'title': 'Product Manager',
        'description':
            'Oversees the development and delivery of products, ensuring they meet user needs.',
        'growth': 'High Growth',
        'averageSalary': '\$95,000 - \$170,000',
        'keywords': ['product', 'roadmap', 'stakeholder', 'agile', 'scrum', 'strategy']
      },
      {
        'title': 'Machine Learning Engineer',
        'description':
            'Builds and deploys machine learning models for predictive analytics and automation.',
        'growth': 'High Growth',
        'averageSalary': '\$105,000 - \$180,000',
        'keywords': ['machine learning', 'ml', 'tensorflow', 'pytorch', 'model', 'python']
      },
      {
        'title': 'Blockchain Developer',
        'description':
            'Specializes in creating decentralized applications and blockchain-based solutions.',
        'growth': 'Moderate Growth',
        'averageSalary': '\$90,000 - \$170,000',
        'keywords': ['blockchain', 'solidity', 'ethereum', 'web3', 'smart contract']
      },
      {
        'title': 'Business Analyst',
        'description':
            'Bridges the gap between business needs and technical solutions.',
        'growth': 'Moderate Growth',
        'averageSalary': '\$65,000 - \$115,000',
        'keywords': ['business', 'analysis', 'requirements', 'process', 'stakeholder', 'sql']
      },
      {
        'title': 'Software Quality Assurance Engineer',
        'description':
            'Ensures software quality through testing and validation processes.',
        'growth': 'Moderate Growth',
        'averageSalary': '\$70,000 - \$120,000',
        'keywords': ['qa', 'testing', 'automation', 'selenium', 'cypress', 'quality']
      },
    ];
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
                        color: Colors.blue, // Added missing color value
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
                                        if (career["reasons"] is List &&
                                            (career["reasons"] as List).isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          const Text(
                                            "Why this matches you",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white70,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          ...(career["reasons"] as List)
                                              .take(2)
                                              .map<Widget>((reason) => Padding(
                                                    padding: const EdgeInsets.only(bottom: 4),
                                                    child: Text(
                                                      "• ${reason.toString()}",
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.white60,
                                                      ),
                                                    ),
                                                  ))
                                              .toList(),
                                        ],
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
                                              careerPath: selectedCareer["title"],
                                              resumeLink: userProfile?["resumeLink"] ?? widget.resumeLink,
                                              userProfile: userProfile ?? {},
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
