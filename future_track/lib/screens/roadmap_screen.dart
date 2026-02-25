import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'smart_planner_screen.dart';

class RoadmapScreen extends StatefulWidget {
  final String careerPath;
  final String resumeLink;
  final Map<String, dynamic> userProfile;
  final Map<String, dynamic> careerDetails;

  const RoadmapScreen({
    Key? key,
    required this.careerPath,
    required this.resumeLink,
    required this.userProfile,
    required this.careerDetails,
  }) : super(key: key);

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  bool isLoading = true;
  Map<String, dynamic>? roadmapData;
  String? errorMessage;
  Map<String, bool> expandedModules = {};
  Map<String, dynamic> progressData = {};
  Map<String, TextEditingController> projectControllers = {};

  @override
  void initState() {
    super.initState();
    _loadOrGenerateRoadmap();
  }

  @override
  void dispose() {
    // Dispose all text controllers
    for (var controller in projectControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadOrGenerateRoadmap() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      debugPrint("🔍 Checking for existing roadmap for: ${widget.careerPath}");

      // Check if roadmap exists in Firebase
      final roadmapRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('roadmaps')
          .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

      final snapshot = await roadmapRef.get();

      if (snapshot.exists) {
        final existingRoadmap = snapshot.data()!;
        if (_isFullStackCareer(widget.careerPath) &&
            !_isCuratedFullStackRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy full-stack roadmap with curated phase template");
          await _createOrUpdateFullStackRoadmap(user.uid);
          return;
        }
        if (_isDataScientistCareer(widget.careerPath) &&
            !_isCuratedDataScientistRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy data-scientist roadmap with curated phase template");
          await _createOrUpdateDataScientistRoadmap(user.uid);
          return;
        }
        if (_isCybersecurityCareer(widget.careerPath) &&
            !_isCuratedCybersecurityRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy cybersecurity roadmap with curated phase template");
          await _createOrUpdateCybersecurityRoadmap(user.uid);
          return;
        }
        if (_isCloudArchitectCareer(widget.careerPath) &&
            !_isCuratedCloudArchitectRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy cloud-architect roadmap with curated phase template");
          await _createOrUpdateCloudArchitectRoadmap(user.uid);
          return;
        }
        if (_isAIEngineerCareer(widget.careerPath) &&
            !_isCuratedAIEngineerRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy AI-engineer roadmap with curated phase template");
          await _createOrUpdateAIEngineerRoadmap(user.uid);
          return;
        }
        if (_isDigitalMarketingCareer(widget.careerPath) &&
            !_isCuratedDigitalMarketingRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy digital-marketing roadmap with curated phase template");
          await _createOrUpdateDigitalMarketingRoadmap(user.uid);
          return;
        }
        if (_isUiUxDesignerCareer(widget.careerPath) &&
            !_isCuratedUiUxRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy UI/UX roadmap with curated phase template");
          await _createOrUpdateUiUxRoadmap(user.uid);
          return;
        }
        if (_isMobileDeveloperCareer(widget.careerPath) &&
            !_isCuratedMobileDeveloperRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy mobile roadmap with curated phase template");
          await _createOrUpdateMobileDeveloperRoadmap(user.uid);
          return;
        }
        if (_isDevOpsCareer(widget.careerPath) &&
            !_isCuratedDevOpsRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy DevOps roadmap with curated phase template");
          await _createOrUpdateDevOpsRoadmap(user.uid);
          return;
        }
        if (_isGameDeveloperCareer(widget.careerPath) &&
            !_isCuratedGameDeveloperRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy game-developer roadmap with curated phase template");
          await _createOrUpdateGameDeveloperRoadmap(user.uid);
          return;
        }
        if (_isProductManagerCareer(widget.careerPath) &&
            !_isCuratedProductManagerRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy product-manager roadmap with curated phase template");
          await _createOrUpdateProductManagerRoadmap(user.uid);
          return;
        }
        if (_isMachineLearningEngineerCareer(widget.careerPath) &&
            !_isCuratedMachineLearningEngineerRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy ML-engineer roadmap with curated phase template");
          await _createOrUpdateMachineLearningEngineerRoadmap(user.uid);
          return;
        }
        if (_isBlockchainDeveloperCareer(widget.careerPath) &&
            !_isCuratedBlockchainDeveloperRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy blockchain roadmap with curated phase template");
          await _createOrUpdateBlockchainDeveloperRoadmap(user.uid);
          return;
        }
        if (_isBusinessAnalystCareer(widget.careerPath) &&
            !_isCuratedBusinessAnalystRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy business-analyst roadmap with curated phase template");
          await _createOrUpdateBusinessAnalystRoadmap(user.uid);
          return;
        }
        if (_isQaEngineerCareer(widget.careerPath) &&
            !_isCuratedQaEngineerRoadmap(existingRoadmap)) {
          debugPrint("🔄 Replacing legacy QA roadmap with curated phase template");
          await _createOrUpdateQaEngineerRoadmap(user.uid);
          return;
        }

        debugPrint("✅ Found existing roadmap in Firebase");
        setState(() {
          roadmapData = existingRoadmap;
          _loadProgressData(roadmapData!);
          isLoading = false;
        });
      } else {
        if (_isFullStackCareer(widget.careerPath)) {
          debugPrint("🛣️ Creating curated full-stack roadmap template");
          await _createOrUpdateFullStackRoadmap(user.uid);
        } else if (_isDataScientistCareer(widget.careerPath)) {
          debugPrint("🧪 Creating curated data-scientist roadmap template");
          await _createOrUpdateDataScientistRoadmap(user.uid);
        } else if (_isCybersecurityCareer(widget.careerPath)) {
          debugPrint("🛡️ Creating curated cybersecurity roadmap template");
          await _createOrUpdateCybersecurityRoadmap(user.uid);
        } else if (_isCloudArchitectCareer(widget.careerPath)) {
          debugPrint("☁️ Creating curated cloud-architect roadmap template");
          await _createOrUpdateCloudArchitectRoadmap(user.uid);
        } else if (_isAIEngineerCareer(widget.careerPath)) {
          debugPrint("🤖 Creating curated AI-engineer roadmap template");
          await _createOrUpdateAIEngineerRoadmap(user.uid);
        } else if (_isDigitalMarketingCareer(widget.careerPath)) {
          debugPrint("📣 Creating curated digital-marketing roadmap template");
          await _createOrUpdateDigitalMarketingRoadmap(user.uid);
        } else if (_isUiUxDesignerCareer(widget.careerPath)) {
          debugPrint("🎨 Creating curated UI/UX roadmap template");
          await _createOrUpdateUiUxRoadmap(user.uid);
        } else if (_isMobileDeveloperCareer(widget.careerPath)) {
          debugPrint("📱 Creating curated mobile-developer roadmap template");
          await _createOrUpdateMobileDeveloperRoadmap(user.uid);
        } else if (_isDevOpsCareer(widget.careerPath)) {
          debugPrint("⚙️ Creating curated DevOps roadmap template");
          await _createOrUpdateDevOpsRoadmap(user.uid);
        } else if (_isGameDeveloperCareer(widget.careerPath)) {
          debugPrint("🎮 Creating curated game-developer roadmap template");
          await _createOrUpdateGameDeveloperRoadmap(user.uid);
        } else if (_isProductManagerCareer(widget.careerPath)) {
          debugPrint("📦 Creating curated product-manager roadmap template");
          await _createOrUpdateProductManagerRoadmap(user.uid);
        } else if (_isMachineLearningEngineerCareer(widget.careerPath)) {
          debugPrint("🧠 Creating curated ML-engineer roadmap template");
          await _createOrUpdateMachineLearningEngineerRoadmap(user.uid);
        } else if (_isBlockchainDeveloperCareer(widget.careerPath)) {
          debugPrint("⛓️ Creating curated blockchain roadmap template");
          await _createOrUpdateBlockchainDeveloperRoadmap(user.uid);
        } else if (_isBusinessAnalystCareer(widget.careerPath)) {
          debugPrint("📈 Creating curated business-analyst roadmap template");
          await _createOrUpdateBusinessAnalystRoadmap(user.uid);
        } else if (_isQaEngineerCareer(widget.careerPath)) {
          debugPrint("🧪 Creating curated QA roadmap template");
          await _createOrUpdateQaEngineerRoadmap(user.uid);
        } else {
          debugPrint("🤖 Generating new AI-powered roadmap");
          await _generateRoadmapWithAI(user.uid);
        }
      }
    } catch (e) {
      debugPrint("❌ Error loading roadmap: $e");
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _generateRoadmapWithAI(String userId) async {
    try {
      if (_isFullStackCareer(widget.careerPath)) {
        await _createOrUpdateFullStackRoadmap(userId);
        return;
      }
      if (_isDataScientistCareer(widget.careerPath)) {
        await _createOrUpdateDataScientistRoadmap(userId);
        return;
      }
      if (_isCybersecurityCareer(widget.careerPath)) {
        await _createOrUpdateCybersecurityRoadmap(userId);
        return;
      }
      if (_isCloudArchitectCareer(widget.careerPath)) {
        await _createOrUpdateCloudArchitectRoadmap(userId);
        return;
      }
      if (_isAIEngineerCareer(widget.careerPath)) {
        await _createOrUpdateAIEngineerRoadmap(userId);
        return;
      }
      if (_isDigitalMarketingCareer(widget.careerPath)) {
        await _createOrUpdateDigitalMarketingRoadmap(userId);
        return;
      }
      if (_isUiUxDesignerCareer(widget.careerPath)) {
        await _createOrUpdateUiUxRoadmap(userId);
        return;
      }
      if (_isMobileDeveloperCareer(widget.careerPath)) {
        await _createOrUpdateMobileDeveloperRoadmap(userId);
        return;
      }
      if (_isDevOpsCareer(widget.careerPath)) {
        await _createOrUpdateDevOpsRoadmap(userId);
        return;
      }
      if (_isGameDeveloperCareer(widget.careerPath)) {
        await _createOrUpdateGameDeveloperRoadmap(userId);
        return;
      }
      if (_isProductManagerCareer(widget.careerPath)) {
        await _createOrUpdateProductManagerRoadmap(userId);
        return;
      }
      if (_isMachineLearningEngineerCareer(widget.careerPath)) {
        await _createOrUpdateMachineLearningEngineerRoadmap(userId);
        return;
      }
      if (_isBlockchainDeveloperCareer(widget.careerPath)) {
        await _createOrUpdateBlockchainDeveloperRoadmap(userId);
        return;
      }
      if (_isBusinessAnalystCareer(widget.careerPath)) {
        await _createOrUpdateBusinessAnalystRoadmap(userId);
        return;
      }
      if (_isQaEngineerCareer(widget.careerPath)) {
        await _createOrUpdateQaEngineerRoadmap(userId);
        return;
      }

      // Use platform-aware URL
      final baseUrl = kIsWeb ? "http://127.0.0.1:5001" : "http://10.0.2.2:5001";
      final url = "$baseUrl/generate-roadmap";

      debugPrint("🔗 Connecting to AI server at: $url");

      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "careerPath": widget.careerPath,
          "userProfile": widget.userProfile,
          "careerDetails": widget.careerDetails,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw Exception("AI server returned status ${response.statusCode}");
      }

      final decoded = jsonDecode(response.body);
      
      if (decoded["roadmap"] == null) {
        throw Exception("AI server returned null roadmap");
      }

      final aiRoadmap = decoded["roadmap"];

      // ✅ SAVE AI-GENERATED ROADMAP TO FIREBASE
      final roadmapRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('roadmaps')
          .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

      await roadmapRef.set({
        ...aiRoadmap,
        'generatedAt': FieldValue.serverTimestamp(),
        'careerPath': widget.careerPath,
        'generatedBy': 'AI',
        'userId': userId,
      });

      debugPrint("✅ AI roadmap saved to Firebase successfully");

      setState(() {
        roadmapData = aiRoadmap;
        _loadProgressData(roadmapData!);
        isLoading = false;
      });

      debugPrint("✅ AI roadmap generated and displayed successfully");

    } catch (e) {
      debugPrint("❌ Error generating AI roadmap: $e");
      // Use fallback roadmap structure
      await _createFallbackRoadmap(userId);
    }
  }

  Future<void> _createFallbackRoadmap(String userId) async {
    try {
      debugPrint("🔄 Creating fallback roadmap structure");

      final fallbackRoadmap = _getFallbackRoadmapStructure(widget.careerPath);

      // ✅ SAVE FALLBACK ROADMAP TO FIREBASE
      final roadmapRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('roadmaps')
          .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

      await roadmapRef.set({
        ...fallbackRoadmap,
        'generatedAt': FieldValue.serverTimestamp(),
        'careerPath': widget.careerPath,
        'generatedBy': 'fallback',
        'userId': userId,
        'fallback': true,
      });

      debugPrint("✅ Fallback roadmap saved to Firebase successfully");

      setState(() {
        roadmapData = fallbackRoadmap;
        _loadProgressData(roadmapData!);
        isLoading = false;
      });

      debugPrint("✅ Fallback roadmap created and displayed successfully");

    } catch (e) {
      debugPrint("❌ Error creating fallback roadmap: $e");
      setState(() {
        errorMessage = "Failed to create roadmap. Please try again.";
        isLoading = false;
      });
    }
  }

  Map<String, dynamic> _getFallbackRoadmapStructure(String careerPath) {
    // This creates a basic roadmap structure based on career path
    
    if (_isFullStackCareer(careerPath)) {
      return _getFullStackDeveloperRoadmapTemplate();
    } else if (_isDataScientistCareer(careerPath)) {
      return _getDataScientistRoadmapTemplate();
    } else if (_isCybersecurityCareer(careerPath)) {
      return _getCybersecurityRoadmapTemplate();
    } else if (_isCloudArchitectCareer(careerPath)) {
      return _getCloudArchitectRoadmapTemplate();
    } else if (_isAIEngineerCareer(careerPath)) {
      return _getAIEngineerRoadmapTemplate();
    } else if (_isDigitalMarketingCareer(careerPath)) {
      return _getDigitalMarketingRoadmapTemplate();
    } else if (_isUiUxDesignerCareer(careerPath)) {
      return _getUiUxDesignerRoadmapTemplate();
    } else if (_isMobileDeveloperCareer(careerPath)) {
      return _getMobileDeveloperRoadmapTemplate();
    } else if (_isDevOpsCareer(careerPath)) {
      return _getDevOpsRoadmapTemplate();
    } else if (_isGameDeveloperCareer(careerPath)) {
      return _getGameDeveloperRoadmapTemplate();
    } else if (_isProductManagerCareer(careerPath)) {
      return _getProductManagerRoadmapTemplate();
    } else if (_isMachineLearningEngineerCareer(careerPath)) {
      return _getMachineLearningEngineerRoadmapTemplate();
    } else if (_isBlockchainDeveloperCareer(careerPath)) {
      return _getBlockchainDeveloperRoadmapTemplate();
    } else if (_isBusinessAnalystCareer(careerPath)) {
      return _getBusinessAnalystRoadmapTemplate();
    } else if (_isQaEngineerCareer(careerPath)) {
      return _getQaEngineerRoadmapTemplate();
    } else if (careerPath.toLowerCase().contains('frontend') ||
        careerPath.toLowerCase().contains('web')) {
      return _getWebDevelopmentRoadmap();
    } else if (careerPath.toLowerCase().contains('data')) {
      return _getDataScienceRoadmap();
    } else if (careerPath.toLowerCase().contains('mobile')) {
      return _getMobileDevelopmentRoadmap();
    } else {
      return _getGenericSoftwareRoadmap();
    }
  }

  bool _isFullStackCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('full stack');
  }

  bool _isDataScientistCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('data scientist');
  }

  bool _isCybersecurityCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('cybersecurity specialist');
  }

  bool _isCloudArchitectCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('cloud solutions architect');
  }

  bool _isAIEngineerCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('artificial intelligence engineer') ||
        value.contains('ai engineer');
  }

  bool _isDigitalMarketingCareer(String careerPath) {
    return careerPath.toLowerCase().contains('digital marketing specialist');
  }

  bool _isUiUxDesignerCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('ui/ux designer') || value.contains('ui ux designer');
  }

  bool _isMobileDeveloperCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('mobile app developer') || value.contains('mobile developer');
  }

  bool _isDevOpsCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('devops engineer') || value.contains('devops');
  }

  bool _isGameDeveloperCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('game developer');
  }

  bool _isProductManagerCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('product manager');
  }

  bool _isMachineLearningEngineerCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('machine learning engineer');
  }

  bool _isBlockchainDeveloperCareer(String careerPath) {
    return careerPath.toLowerCase().contains('blockchain developer');
  }

  bool _isBusinessAnalystCareer(String careerPath) {
    return careerPath.toLowerCase().contains('business analyst');
  }

  bool _isQaEngineerCareer(String careerPath) {
    final value = careerPath.toLowerCase();
    return value.contains('quality assurance') ||
        value.contains('qa engineer') ||
        value.contains('software quality assurance engineer');
  }

  bool _isCuratedFullStackRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'full_stack_curated_v2';
  }

  bool _isCuratedDataScientistRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'data_scientist_curated_v1';
  }

  bool _isCuratedCybersecurityRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'cybersecurity_curated_v1';
  }

  bool _isCuratedCloudArchitectRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'cloud_architect_curated_v1';
  }

  bool _isCuratedAIEngineerRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'ai_engineer_curated_v1';
  }

  bool _isCuratedDigitalMarketingRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'digital_marketing_curated_v1';
  }

  bool _isCuratedUiUxRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'ui_ux_curated_v1';
  }

  bool _isCuratedMobileDeveloperRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'mobile_developer_curated_v1';
  }

  bool _isCuratedDevOpsRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'devops_curated_v1';
  }

  bool _isCuratedGameDeveloperRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'game_developer_curated_v1';
  }

  bool _isCuratedProductManagerRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'product_manager_curated_v1';
  }

  bool _isCuratedMachineLearningEngineerRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'ml_engineer_curated_v1';
  }

  bool _isCuratedBlockchainDeveloperRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'blockchain_developer_curated_v1';
  }

  bool _isCuratedBusinessAnalystRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'business_analyst_curated_v1';
  }

  bool _isCuratedQaEngineerRoadmap(Map<String, dynamic> roadmap) {
    return roadmap['templateKey'] == 'qa_engineer_curated_v1';
  }

  Future<void> _createOrUpdateFullStackRoadmap(String userId) async {
    final fullStackRoadmap = _getFullStackDeveloperRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...fullStackRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'full_stack_template_v1',
      'userId': userId,
      'templateKey': 'full_stack_curated_v2',
    });

    setState(() {
      roadmapData = fullStackRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateDataScientistRoadmap(String userId) async {
    final dataScienceRoadmap = _getDataScientistRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...dataScienceRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'data_scientist_template_v1',
      'userId': userId,
      'templateKey': 'data_scientist_curated_v1',
    });

    setState(() {
      roadmapData = dataScienceRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateCybersecurityRoadmap(String userId) async {
    final cybersecurityRoadmap = _getCybersecurityRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...cybersecurityRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'cybersecurity_template_v1',
      'userId': userId,
      'templateKey': 'cybersecurity_curated_v1',
    });

    setState(() {
      roadmapData = cybersecurityRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateCloudArchitectRoadmap(String userId) async {
    final cloudRoadmap = _getCloudArchitectRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...cloudRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'cloud_architect_template_v1',
      'userId': userId,
      'templateKey': 'cloud_architect_curated_v1',
    });

    setState(() {
      roadmapData = cloudRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateAIEngineerRoadmap(String userId) async {
    final aiRoadmap = _getAIEngineerRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...aiRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'ai_engineer_template_v1',
      'userId': userId,
      'templateKey': 'ai_engineer_curated_v1',
    });

    setState(() {
      roadmapData = aiRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateDigitalMarketingRoadmap(String userId) async {
    final dmRoadmap = _getDigitalMarketingRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...dmRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'digital_marketing_template_v1',
      'userId': userId,
      'templateKey': 'digital_marketing_curated_v1',
    });

    setState(() {
      roadmapData = dmRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateUiUxRoadmap(String userId) async {
    final uiUxRoadmap = _getUiUxDesignerRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...uiUxRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'ui_ux_template_v1',
      'userId': userId,
      'templateKey': 'ui_ux_curated_v1',
    });

    setState(() {
      roadmapData = uiUxRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateMobileDeveloperRoadmap(String userId) async {
    final mobileRoadmap = _getMobileDeveloperRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...mobileRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'mobile_developer_template_v1',
      'userId': userId,
      'templateKey': 'mobile_developer_curated_v1',
    });

    setState(() {
      roadmapData = mobileRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateDevOpsRoadmap(String userId) async {
    final devopsRoadmap = _getDevOpsRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...devopsRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'devops_template_v1',
      'userId': userId,
      'templateKey': 'devops_curated_v1',
    });

    setState(() {
      roadmapData = devopsRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateGameDeveloperRoadmap(String userId) async {
    final gameRoadmap = _getGameDeveloperRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...gameRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'game_developer_template_v1',
      'userId': userId,
      'templateKey': 'game_developer_curated_v1',
    });

    setState(() {
      roadmapData = gameRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateProductManagerRoadmap(String userId) async {
    final pmRoadmap = _getProductManagerRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...pmRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'product_manager_template_v1',
      'userId': userId,
      'templateKey': 'product_manager_curated_v1',
    });

    setState(() {
      roadmapData = pmRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateMachineLearningEngineerRoadmap(String userId) async {
    final mlRoadmap = _getMachineLearningEngineerRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...mlRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'ml_engineer_template_v1',
      'userId': userId,
      'templateKey': 'ml_engineer_curated_v1',
    });

    setState(() {
      roadmapData = mlRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateBlockchainDeveloperRoadmap(String userId) async {
    final blockchainRoadmap = _getBlockchainDeveloperRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...blockchainRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'blockchain_template_v1',
      'userId': userId,
      'templateKey': 'blockchain_developer_curated_v1',
    });

    setState(() {
      roadmapData = blockchainRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateBusinessAnalystRoadmap(String userId) async {
    final baRoadmap = _getBusinessAnalystRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...baRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'business_analyst_template_v1',
      'userId': userId,
      'templateKey': 'business_analyst_curated_v1',
    });

    setState(() {
      roadmapData = baRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Future<void> _createOrUpdateQaEngineerRoadmap(String userId) async {
    final qaRoadmap = _getQaEngineerRoadmapTemplate();

    final roadmapRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('roadmaps')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase());

    await roadmapRef.set({
      ...qaRoadmap,
      'generatedAt': FieldValue.serverTimestamp(),
      'careerPath': widget.careerPath,
      'generatedBy': 'qa_engineer_template_v1',
      'userId': userId,
      'templateKey': 'qa_engineer_curated_v1',
    });

    setState(() {
      roadmapData = qaRoadmap;
      _loadProgressData(roadmapData!);
      isLoading = false;
      errorMessage = null;
    });
  }

  Map<String, dynamic> _getFullStackDeveloperRoadmapTemplate() {
    return {
      'title': 'Full Stack Developer',
      'description': 'Structured roadmap for becoming a full-stack developer with project-first progress',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Programming Fundamentals',
          goal: 'Think like a developer',
          topics: [
            _fullStackTopic(
              id: 'prog_basics',
              title: 'Programming Basics',
              estimatedTime: '1-2 weeks',
              details: 'Variables, data types, operators, conditions, loops, and functions.',
              resources: [
                _resource('freeCodeCamp JavaScript Basics', 'article', 'https://www.freecodecamp.org/learn/javascript-algorithms-and-data-structures-v8/'),
                _resource('JavaScript.info Fundamentals', 'article', 'https://javascript.info/first-steps'),
              ],
            ),
            _fullStackTopic(
              id: 'language_track',
              title: 'Choose Main Language (JavaScript Recommended)',
              estimatedTime: '1 week',
              details: 'Use JavaScript as your primary full-stack language (or Python/Java as alternatives).',
              resources: [
                _resource('MDN JavaScript Guide', 'article', 'https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide'),
                _resource('W3Schools JavaScript Tutorial', 'article', 'https://www.w3schools.com/js/'),
              ],
            ),
            _fullStackTopic(
              id: 'fundamentals_projects',
              title: 'Fundamentals Practice Projects',
              estimatedTime: '1 week',
              details: 'Build number guessing game, calculator, and simple CLI scripts.',
              resources: [
                _resource('freeCodeCamp JS Projects', 'article', 'https://www.freecodecamp.org/news/tag/javascript/'),
                _resource('Node.js Getting Started', 'article', 'https://nodejs.org/en/learn/getting-started/introduction-to-nodejs'),
              ],
              checkpoints: [
                _checkpoint('Number Guessing Game'),
                _checkpoint('Calculator'),
                _checkpoint('Basic CLI App'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Frontend Development',
          goal: 'Build responsive websites',
          topics: [
            _fullStackTopic(
              id: 'html_semantics',
              title: 'HTML and Semantic Structure',
              estimatedTime: '1-2 weeks',
              details: 'Semantic tags, forms/inputs, and SEO basics.',
              resources: [
                _resource('MDN HTML', 'article', 'https://developer.mozilla.org/en-US/docs/Web/HTML'),
                _resource('W3Schools HTML', 'article', 'https://www.w3schools.com/html/'),
              ],
            ),
            _fullStackTopic(
              id: 'css_layout',
              title: 'CSS Layout and Responsive Design',
              estimatedTime: '2-3 weeks',
              details: 'Box model, Flexbox, Grid, responsive design, and basic animations.',
              resources: [
                _resource('MDN CSS', 'article', 'https://developer.mozilla.org/en-US/docs/Web/CSS'),
                _resource('CSS Tricks Flexbox Guide', 'article', 'https://css-tricks.com/snippets/css/a-guide-to-flexbox/'),
              ],
            ),
            _fullStackTopic(
              id: 'js_dom_es6',
              title: 'JavaScript Deep Dive',
              estimatedTime: '2-3 weeks',
              details: 'DOM manipulation, events, ES6+, async/await, and Fetch API.',
              resources: [
                _resource('JavaScript.info', 'article', 'https://javascript.info/'),
                _resource('MDN DOM Introduction', 'article', 'https://developer.mozilla.org/en-US/docs/Web/API/Document_Object_Model/Introduction'),
              ],
              checkpoints: [
                _checkpoint('Portfolio Website'),
                _checkpoint('To-Do List'),
                _checkpoint('Weather App'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Frontend Framework',
          goal: 'Build real-world UI',
          topics: [
            _fullStackTopic(
              id: 'react_core',
              title: 'React Core',
              estimatedTime: '2-3 weeks',
              details: 'JSX, components, props, state, hooks, and lifecycle patterns.',
              resources: [
                _resource('React Docs - Learn', 'article', 'https://react.dev/learn'),
                _resource('Scrimba React Course', 'video', 'https://scrimba.com/learn/learnreact'),
              ],
            ),
            _fullStackTopic(
              id: 'react_routing_api',
              title: 'Routing and API Integration',
              estimatedTime: '1-2 weeks',
              details: 'React Router, route guards, data fetching, and loading/error states.',
              resources: [
                _resource('React Router Docs', 'article', 'https://reactrouter.com/en/main'),
                _resource('TanStack Query Docs', 'article', 'https://tanstack.com/query/latest'),
              ],
            ),
            _fullStackTopic(
              id: 'ui_state_tools',
              title: 'UI and State Management Tools',
              estimatedTime: '1 week',
              details: 'Tailwind/Bootstrap and Context or Redux for scalable state.',
              resources: [
                _resource('Tailwind Docs', 'article', 'https://tailwindcss.com/docs'),
                _resource('Redux Toolkit Docs', 'article', 'https://redux-toolkit.js.org/'),
              ],
              checkpoints: [
                _checkpoint('Blog App'),
                _checkpoint('E-commerce Frontend'),
                _checkpoint('Dashboard UI'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Backend Development',
          goal: 'Build APIs and server logic',
          topics: [
            _fullStackTopic(
              id: 'node_express',
              title: 'Node.js and Express Foundations',
              estimatedTime: '2-3 weeks',
              details: 'Project structure, routing, middleware, and REST API fundamentals.',
              resources: [
                _resource('Express Docs', 'article', 'https://expressjs.com/'),
                _resource('Node.js Learn', 'article', 'https://nodejs.org/en/learn'),
              ],
            ),
            _fullStackTopic(
              id: 'api_auth',
              title: 'Authentication and API Security Basics',
              estimatedTime: '1-2 weeks',
              details: 'JWT auth, input validation, role checks, and error handling.',
              resources: [
                _resource('JWT Introduction', 'article', 'https://jwt.io/introduction'),
                _resource('OWASP Top 10', 'article', 'https://owasp.org/www-project-top-ten/'),
              ],
            ),
            _fullStackTopic(
              id: 'backend_projects',
              title: 'Backend Projects',
              estimatedTime: '1 week',
              details: 'Build auth system, CRUD API, and backend for your frontend app.',
              resources: [
                _resource('Postman Learning Center', 'article', 'https://learning.postman.com/'),
                _resource('REST API Design Best Practices', 'article', 'https://restfulapi.net/'),
              ],
              checkpoints: [
                _checkpoint('User Authentication System'),
                _checkpoint('CRUD API'),
                _checkpoint('Backend for Frontend App'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Databases',
          goal: 'Store and manage data',
          topics: [
            _fullStackTopic(
              id: 'sql_basics',
              title: 'SQL Databases',
              estimatedTime: '1-2 weeks',
              details: 'PostgreSQL/MySQL tables, joins, indexing, and query optimization basics.',
              resources: [
                _resource('PostgreSQL Tutorial', 'article', 'https://www.postgresqltutorial.com/'),
                _resource('SQLBolt', 'article', 'https://sqlbolt.com/'),
              ],
            ),
            _fullStackTopic(
              id: 'nosql_mongo',
              title: 'MongoDB and Mongoose',
              estimatedTime: '1-2 weeks',
              details: 'Document modeling, schema design, relations, and indexing.',
              resources: [
                _resource('MongoDB University', 'article', 'https://learn.mongodb.com/'),
                _resource('Mongoose Docs', 'article', 'https://mongoosejs.com/docs/'),
              ],
              checkpoints: [
                _checkpoint('User Database'),
                _checkpoint('Orders and Products Schema'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Authentication and Security',
          goal: 'Secure your applications',
          topics: [
            _fullStackTopic(
              id: 'security_core',
              title: 'JWT, Sessions, and Password Security',
              estimatedTime: '1 week',
              details: 'JWT/sessions, bcrypt hashing, and secure token handling.',
              resources: [
                _resource('Auth0 JWT Best Practices', 'article', 'https://auth0.com/docs/secure/tokens/token-best-practices'),
                _resource('OWASP Authentication Cheat Sheet', 'article', 'https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html'),
              ],
            ),
            _fullStackTopic(
              id: 'security_ops',
              title: 'CORS, Secrets, and Role-Based Access',
              estimatedTime: '1 week',
              details: 'Environment variables, CORS config, RBAC, and secure defaults.',
              resources: [
                _resource('MDN CORS', 'article', 'https://developer.mozilla.org/en-US/docs/Web/HTTP/CORS'),
                _resource('12 Factor App Config', 'article', 'https://12factor.net/config'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'DevOps and Deployment',
          goal: 'Ship apps to production',
          topics: [
            _fullStackTopic(
              id: 'git_ci',
              title: 'Git, GitHub, and CI/CD Basics',
              estimatedTime: '1 week',
              details: 'Branching, pull requests, and basic automated checks with GitHub Actions.',
              resources: [
                _resource('GitHub Actions Docs', 'article', 'https://docs.github.com/en/actions'),
                _resource('Atlassian Git Tutorials', 'article', 'https://www.atlassian.com/git/tutorials'),
              ],
            ),
            _fullStackTopic(
              id: 'deployment_stack',
              title: 'Deployment Stack',
              estimatedTime: '1-2 weeks',
              details: 'Deploy frontend (Vercel/Netlify), backend (Render/Railway), and DB (Atlas).',
              resources: [
                _resource('Vercel Docs', 'article', 'https://vercel.com/docs'),
                _resource('Render Docs', 'article', 'https://render.com/docs'),
                _resource('MongoDB Atlas Docs', 'article', 'https://www.mongodb.com/docs/atlas/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Testing',
          goal: 'Improve quality and reliability',
          topics: [
            _fullStackTopic(
              id: 'unit_testing',
              title: 'Unit and Integration Testing',
              estimatedTime: '1 week',
              details: 'Write unit tests with Jest and integration tests for API routes.',
              resources: [
                _resource('Jest Docs', 'article', 'https://jestjs.io/docs/getting-started'),
                _resource('Testing Library Docs', 'article', 'https://testing-library.com/docs/'),
              ],
            ),
            _fullStackTopic(
              id: 'api_testing',
              title: 'API Testing with Postman',
              estimatedTime: '3-4 days',
              details: 'Create collections, environment variables, and smoke tests for endpoints.',
              resources: [
                _resource('Postman Docs', 'article', 'https://learning.postman.com/docs/introduction/overview/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'System Design (Basic)',
          goal: 'Understand architecture',
          topics: [
            _fullStackTopic(
              id: 'architecture_basics',
              title: 'Architecture Patterns',
              estimatedTime: '4-5 days',
              details: 'Client-server model, MVC, layered architecture, and caching basics.',
              resources: [
                _resource('System Design Primer', 'article', 'https://github.com/donnemartin/system-design-primer'),
                _resource('REST vs GraphQL', 'article', 'https://www.apollographql.com/blog/graphql/basics/graphql-vs-rest/'),
              ],
            ),
            _fullStackTopic(
              id: 'scalability_intro',
              title: 'Scalability and Reliability Basics',
              estimatedTime: '4-5 days',
              details: 'Horizontal scaling, database indexing, queues, and observability basics.',
              resources: [
                _resource('Google SRE Book', 'article', 'https://sre.google/sre-book/table-of-contents/'),
                _resource('AWS Well-Architected', 'article', 'https://aws.amazon.com/architecture/well-architected/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Projects',
          goal: 'Become job-ready',
          topics: [
            _fullStackTopic(
              id: 'capstone_ecommerce',
              title: 'Project 1: Full-Stack E-commerce',
              estimatedTime: '2-3 weeks',
              details: 'Catalog, cart, checkout, auth, and admin dashboard.',
              resources: [
                _resource('Stripe Docs', 'article', 'https://docs.stripe.com/'),
                _resource('Commerce UI Reference', 'article', 'https://github.com/vercel/commerce'),
              ],
            ),
            _fullStackTopic(
              id: 'capstone_social',
              title: 'Project 2: Social Media App',
              estimatedTime: '2-3 weeks',
              details: 'Profiles, posts, feed, likes/comments, and notifications.',
              resources: [
                _resource('Socket.IO Docs', 'article', 'https://socket.io/docs/v4/'),
                _resource('Firebase Cloud Messaging', 'article', 'https://firebase.google.com/docs/cloud-messaging'),
              ],
            ),
            _fullStackTopic(
              id: 'capstone_saas',
              title: 'Project 3: SaaS / AI App',
              estimatedTime: '2-3 weeks',
              details: 'Auth, billing-ready architecture, and production deployment.',
              resources: [
                _resource('OpenAI Platform Docs', 'article', 'https://platform.openai.com/docs/overview'),
                _resource('README Best Practices', 'article', 'https://www.freecodecamp.org/news/how-to-write-a-good-readme-file/'),
              ],
              checkpoints: [
                _checkpoint('Live Demo'),
                _checkpoint('Clean GitHub Commits'),
                _checkpoint('Project README'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'frontend': ['HTML', 'CSS', 'JavaScript', 'React', 'Tailwind CSS'],
        'backend': ['Node.js', 'Express.js'],
        'database': ['MongoDB'],
        'tools': ['Git', 'GitHub', 'Postman'],
        'deployment': ['Vercel', 'Render'],
      },
      'timeline': {
        'basics': '1 month',
        'frontend': '2 months',
        'backendAndDatabase': '2 months',
        'projectsAndDeployment': '1-2 months',
        'total': '6-7 months',
      },
    };
  }

  Map<String, dynamic> _getDataScientistRoadmapTemplate() {
    return {
      'title': 'Data Scientist',
      'description': 'Roadmap to become a Data Scientist in ~6-7 months',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Foundations (Must-Have)',
          goal: 'Think mathematically and programmatically',
          topics: [
            _fullStackTopic(
              id: 'math_stats',
              title: 'Statistics and Probability',
              estimatedTime: '2-3 weeks',
              details: 'Mean/median/mode, variance/std dev, probability and distributions.',
              resources: [
                _resource('Khan Academy Statistics', 'article', 'https://www.khanacademy.org/math/statistics-probability'),
                _resource('StatQuest Statistics Playlist', 'video', 'https://www.youtube.com/@statquest'),
              ],
            ),
            _fullStackTopic(
              id: 'math_linear_calculus',
              title: 'Linear Algebra and Basic Calculus',
              estimatedTime: '1-2 weeks',
              details: 'Vectors, matrices, dot product, and derivative intuition.',
              resources: [
                _resource('Khan Academy Linear Algebra', 'article', 'https://www.khanacademy.org/math/linear-algebra'),
                _resource('3Blue1Brown Essence of Calculus', 'video', 'https://www.youtube.com/playlist?list=PLZHQObOWTQDMsr9K-rj53DwVRMYO3t5Yr'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Programming (Python Core)',
          goal: 'Become fluent in Python for data',
          topics: [
            _fullStackTopic(
              id: 'python_basics',
              title: 'Python Fundamentals',
              estimatedTime: '2-3 weeks',
              details: 'Data structures, functions, OOP, and file handling.',
              resources: [
                _resource('Python Official Tutorial', 'article', 'https://docs.python.org/3/tutorial/'),
                _resource('freeCodeCamp Python', 'video', 'https://www.youtube.com/watch?v=rfscVS0vtbw'),
              ],
            ),
            _fullStackTopic(
              id: 'numpy_pandas',
              title: 'NumPy and Pandas',
              estimatedTime: '1-2 weeks',
              details: 'Array computing and dataframe-based data manipulation.',
              resources: [
                _resource('NumPy Quickstart', 'article', 'https://numpy.org/doc/stable/user/quickstart.html'),
                _resource('Pandas User Guide', 'article', 'https://pandas.pydata.org/docs/user_guide/index.html'),
              ],
              checkpoints: [
                _checkpoint('CSV/Excel Data Cleaning Task'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Data Analysis and Visualization',
          goal: 'Understand and explain data',
          topics: [
            _fullStackTopic(
              id: 'eda_cleaning',
              title: 'EDA and Feature Engineering',
              estimatedTime: '2 weeks',
              details: 'Missing values, outliers, transformations, and exploratory analysis.',
              resources: [
                _resource('Kaggle Data Cleaning', 'article', 'https://www.kaggle.com/learn/data-cleaning'),
                _resource('Kaggle Pandas', 'article', 'https://www.kaggle.com/learn/pandas'),
              ],
            ),
            _fullStackTopic(
              id: 'viz_tools',
              title: 'Visualization with Matplotlib/Seaborn/Plotly',
              estimatedTime: '1 week',
              details: 'Create clear visuals and communicate insights.',
              resources: [
                _resource('Matplotlib Tutorials', 'article', 'https://matplotlib.org/stable/tutorials/index.html'),
                _resource('Seaborn Tutorial', 'article', 'https://seaborn.pydata.org/tutorial.html'),
                _resource('Plotly Python', 'article', 'https://plotly.com/python/'),
              ],
              checkpoints: [
                _checkpoint('Sales Analysis Project'),
                _checkpoint('COVID or Stock Analysis Project'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Machine Learning',
          goal: 'Build predictive models',
          topics: [
            _fullStackTopic(
              id: 'ml_supervised',
              title: 'Supervised Learning',
              estimatedTime: '2 weeks',
              details: 'Linear/logistic regression, decision trees, random forest, SVM.',
              resources: [
                _resource('Scikit-Learn Supervised Learning', 'article', 'https://scikit-learn.org/stable/supervised_learning.html'),
                _resource('StatQuest ML', 'video', 'https://www.youtube.com/@statquest'),
              ],
            ),
            _fullStackTopic(
              id: 'ml_unsupervised',
              title: 'Unsupervised Learning',
              estimatedTime: '1 week',
              details: 'K-means, hierarchical clustering, and PCA.',
              resources: [
                _resource('Scikit-Learn Clustering', 'article', 'https://scikit-learn.org/stable/modules/clustering.html'),
                _resource('Scikit-Learn PCA', 'article', 'https://scikit-learn.org/stable/modules/decomposition.html'),
              ],
              checkpoints: [
                _checkpoint('House Price Prediction'),
                _checkpoint('Customer Churn Prediction'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Advanced ML and AI',
          goal: 'Go beyond basics',
          topics: [
            _fullStackTopic(
              id: 'advanced_ml',
              title: 'Boosting and Model Tuning',
              estimatedTime: '1-2 weeks',
              details: 'XGBoost/LightGBM, hyperparameter tuning, and cross-validation.',
              resources: [
                _resource('XGBoost Docs', 'article', 'https://xgboost.readthedocs.io/en/stable/'),
                _resource('LightGBM Docs', 'article', 'https://lightgbm.readthedocs.io/'),
              ],
            ),
            _fullStackTopic(
              id: 'deep_learning',
              title: 'Deep Learning Foundations',
              estimatedTime: '2 weeks',
              details: 'Neural networks, CNNs, RNNs with TensorFlow or PyTorch.',
              resources: [
                _resource('TensorFlow Tutorials', 'article', 'https://www.tensorflow.org/tutorials'),
                _resource('PyTorch Tutorials', 'article', 'https://pytorch.org/tutorials/'),
              ],
              checkpoints: [
                _checkpoint('Image Classification Project'),
                _checkpoint('Time-Series Forecasting Project'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Data Engineering Basics',
          goal: 'Work with real-world data',
          topics: [
            _fullStackTopic(
              id: 'sql_core',
              title: 'SQL for Data Science',
              estimatedTime: '1-2 weeks',
              details: 'Joins, subqueries, aggregations, and query performance basics.',
              resources: [
                _resource('SQLBolt', 'article', 'https://sqlbolt.com/'),
                _resource('Mode SQL Tutorial', 'article', 'https://mode.com/sql-tutorial/'),
              ],
            ),
            _fullStackTopic(
              id: 'etl_bigdata',
              title: 'ETL and Big Data Intro',
              estimatedTime: '1 week',
              details: 'ETL pipeline concepts and Spark basics.',
              resources: [
                _resource('Spark Quick Start', 'article', 'https://spark.apache.org/docs/latest/quick-start.html'),
                _resource('PostgreSQL Tutorial', 'article', 'https://www.postgresqltutorial.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Deployment and MLOps',
          goal: 'Make models usable',
          topics: [
            _fullStackTopic(
              id: 'serving_models',
              title: 'Model APIs with Flask/FastAPI',
              estimatedTime: '1 week',
              details: 'Expose model inference endpoints and validate requests.',
              resources: [
                _resource('FastAPI Docs', 'article', 'https://fastapi.tiangolo.com/'),
                _resource('Flask Docs', 'article', 'https://flask.palletsprojects.com/'),
              ],
            ),
            _fullStackTopic(
              id: 'mlops_basics',
              title: 'Docker and ML Pipelines',
              estimatedTime: '1 week',
              details: 'Containerize models and design simple training/inference pipelines.',
              resources: [
                _resource('Docker Docs', 'article', 'https://docs.docker.com/'),
                _resource('MLflow Docs', 'article', 'https://mlflow.org/docs/latest/index.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Storytelling and Communication',
          goal: 'Speak business language',
          topics: [
            _fullStackTopic(
              id: 'storytelling',
              title: 'Data Storytelling',
              estimatedTime: '3-4 days',
              details: 'Explain insights clearly for technical and non-technical audiences.',
              resources: [
                _resource('Storytelling with Data', 'article', 'https://www.storytellingwithdata.com/'),
              ],
            ),
            _fullStackTopic(
              id: 'dashboards',
              title: 'Dashboards with Power BI / Tableau',
              estimatedTime: '1 week',
              details: 'Build business dashboards for decision-making.',
              resources: [
                _resource('Microsoft Power BI Learning', 'article', 'https://learn.microsoft.com/en-us/power-bi/'),
                _resource('Tableau Learning', 'article', 'https://www.tableau.com/learn/training'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Become job-ready',
          topics: [
            _fullStackTopic(
              id: 'portfolio_projects',
              title: 'Build 4-5 End-to-End Projects',
              estimatedTime: '6-8 weeks',
              details: 'Complete ML, NLP, computer vision, and dashboard+ML projects.',
              resources: [
                _resource('Kaggle Datasets', 'article', 'https://www.kaggle.com/datasets'),
                _resource('Papers With Code', 'article', 'https://paperswithcode.com/'),
              ],
              checkpoints: [
                _checkpoint('End-to-End ML Project'),
                _checkpoint('NLP Project'),
                _checkpoint('Computer Vision Project'),
                _checkpoint('Dashboard + ML Project'),
                _checkpoint('GitHub Repo + Dataset Link + README'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'language': ['Python'],
        'libraries': ['NumPy', 'Pandas', 'Scikit-Learn'],
        'ml_dl': ['TensorFlow', 'PyTorch'],
        'visualization': ['Matplotlib', 'Seaborn'],
        'database': ['SQL'],
        'deployment': ['Flask', 'Docker'],
      },
      'timeline': {
        'basicsAndPython': '1-2 months',
        'analysisAndML': '2-3 months',
        'advancedMLAndProjects': '2 months',
        'total': '6-7 months',
      },
    };
  }

  Map<String, dynamic> _getCybersecurityRoadmapTemplate() {
    return {
      'title': 'Cybersecurity Specialist',
      'description': 'Roadmap to become a Cybersecurity Specialist with hands-on labs and projects',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'IT and Networking Foundations',
          goal: 'Understand how systems and networks work',
          topics: [
            _fullStackTopic(
              id: 'linux_windows_basics',
              title: 'Operating Systems (Linux + Windows Basics)',
              estimatedTime: '2-3 weeks',
              details: 'Linux file systems, permissions, processes, bash; Windows internals basics.',
              resources: [
                _resource('Linux Journey', 'article', 'https://linuxjourney.com/'),
                _resource('OverTheWire Bandit', 'article', 'https://overthewire.org/wargames/bandit/'),
              ],
            ),
            _fullStackTopic(
              id: 'networking_core',
              title: 'Networking Fundamentals',
              estimatedTime: '2-3 weeks',
              details: 'OSI/TCP-IP, IP/DNS/DHCP, ports/protocols, HTTP/HTTPS, firewalls, NAT.',
              resources: [
                _resource('Cisco Networking Academy', 'article', 'https://www.netacad.com/'),
                _resource('Professor Messer Network+ Playlist', 'video', 'https://www.professormesser.com/network-plus/n10-008/n10-008-video/n10-008-training-course/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Security Fundamentals',
          goal: 'Learn core cybersecurity concepts',
          topics: [
            _fullStackTopic(
              id: 'cia_auth_crypto',
              title: 'CIA Triad, Auth, and Cryptography',
              estimatedTime: '1-2 weeks',
              details: 'Confidentiality/integrity/availability, authentication vs authorization, hashing and encryption.',
              resources: [
                _resource('NIST Cybersecurity Framework', 'article', 'https://www.nist.gov/cyberframework'),
                _resource('Crypto 101', 'article', 'https://www.crypto101.io/'),
              ],
            ),
            _fullStackTopic(
              id: 'threats_attacks',
              title: 'Common Attacks',
              estimatedTime: '1 week',
              details: 'Phishing, malware, DoS/DDoS, and man-in-the-middle attacks.',
              resources: [
                _resource('OWASP Top 10', 'article', 'https://owasp.org/www-project-top-ten/'),
                _resource('CISA Phishing Guidance', 'article', 'https://www.cisa.gov/news-events/news/avoiding-social-engineering-and-phishing-attacks'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Programming for Security',
          goal: 'Automate and analyze attacks',
          topics: [
            _fullStackTopic(
              id: 'python_bash_security',
              title: 'Python and Bash Scripting',
              estimatedTime: '2 weeks',
              details: 'Security automation scripts, regex parsing, and CLI tooling.',
              resources: [
                _resource('Automate the Boring Stuff', 'article', 'https://automatetheboringstuff.com/'),
                _resource('RegexOne', 'article', 'https://regexone.com/'),
              ],
            ),
            _fullStackTopic(
              id: 'security_scripts_projects',
              title: 'Security Scripting Practice',
              estimatedTime: '1 week',
              details: 'Build a port scanner and password-strength checker.',
              resources: [
                _resource('Python socket docs', 'article', 'https://docs.python.org/3/library/socket.html'),
              ],
              checkpoints: [
                _checkpoint('Port Scanner Script'),
                _checkpoint('Password Strength Checker'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Ethical Hacking and Pentesting',
          goal: 'Learn how attacks happen',
          topics: [
            _fullStackTopic(
              id: 'recon_vuln',
              title: 'Recon and Vulnerability Analysis',
              estimatedTime: '2 weeks',
              details: 'Nmap, Whois, DNS enumeration, Nessus/OpenVAS scanning.',
              resources: [
                _resource('Nmap Docs', 'article', 'https://nmap.org/docs.html'),
                _resource('OpenVAS Docs', 'article', 'https://greenbone.github.io/docs/latest/'),
              ],
            ),
            _fullStackTopic(
              id: 'exploitation_post',
              title: 'Exploitation and Post-Exploitation',
              estimatedTime: '2-3 weeks',
              details: 'Metasploit basics, SQLi/XSS/CSRF, privilege escalation, persistence.',
              resources: [
                _resource('Metasploit Unleashed', 'article', 'https://www.offsec.com/metasploit-unleashed/'),
                _resource('OWASP Web Security Testing Guide', 'article', 'https://owasp.org/www-project-web-security-testing-guide/'),
                _resource('TryHackMe', 'article', 'https://tryhackme.com/'),
                _resource('Hack The Box', 'article', 'https://www.hackthebox.com/'),
              ],
              checkpoints: [
                _checkpoint('OWASP Top 10 Lab Notes'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Defensive Security (Blue Team)',
          goal: 'Protect systems',
          topics: [
            _fullStackTopic(
              id: 'siem_ir',
              title: 'SIEM and Incident Response',
              estimatedTime: '2 weeks',
              details: 'Splunk/ELK basics, log analysis, incident triage and response.',
              resources: [
                _resource('Splunk Fundamentals', 'article', 'https://www.splunk.com/en_us/training/free-courses/overview.html'),
                _resource('Elastic Security Docs', 'article', 'https://www.elastic.co/guide/en/security/current/index.html'),
              ],
            ),
            _fullStackTopic(
              id: 'forensics_network_defense',
              title: 'Forensics and Network Defense Tools',
              estimatedTime: '1-2 weeks',
              details: 'Malware analysis basics, digital forensics concepts, Wireshark/Snort/Suricata.',
              resources: [
                _resource('Wireshark Docs', 'article', 'https://www.wireshark.org/docs/'),
                _resource('Snort Docs', 'article', 'https://snort.org/documents'),
                _resource('Suricata Docs', 'article', 'https://docs.suricata.io/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Cloud and Application Security',
          goal: 'Secure modern systems',
          topics: [
            _fullStackTopic(
              id: 'cloud_security',
              title: 'Cloud Security Basics',
              estimatedTime: '1-2 weeks',
              details: 'AWS/Azure/GCP security basics, IAM policies, cloud threat surfaces.',
              resources: [
                _resource('AWS Security Fundamentals', 'article', 'https://aws.amazon.com/security/'),
                _resource('Microsoft Azure Security', 'article', 'https://learn.microsoft.com/en-us/azure/security/'),
              ],
            ),
            _fullStackTopic(
              id: 'app_api_container_security',
              title: 'Web, API, and Container Security',
              estimatedTime: '1-2 weeks',
              details: 'Web app vulnerabilities, API auth/rate limits, and Docker security basics.',
              resources: [
                _resource('OWASP API Security Top 10', 'article', 'https://owasp.org/API-Security/'),
                _resource('Docker Security', 'article', 'https://docs.docker.com/engine/security/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Governance, Risk, and Compliance (GRC)',
          goal: 'Understand policies and laws',
          topics: [
            _fullStackTopic(
              id: 'grc_standards',
              title: 'Security Standards and Regulations',
              estimatedTime: '1 week',
              details: 'ISO 27001, SOC 2, GDPR fundamentals and their practical impact.',
              resources: [
                _resource('ISO 27001 Overview', 'article', 'https://www.iso.org/isoiec-27001-information-security.html'),
                _resource('SOC 2 Overview', 'article', 'https://www.aicpa.org/resources/article/what-is-soc-2'),
                _resource('GDPR Portal', 'article', 'https://gdpr.eu/'),
              ],
            ),
            _fullStackTopic(
              id: 'risk_policy',
              title: 'Risk Assessment and Security Policies',
              estimatedTime: '1 week',
              details: 'Threat modeling, risk registers, and drafting policy controls.',
              resources: [
                _resource('NIST Risk Management Framework', 'article', 'https://csrc.nist.gov/projects/risk-management/about-rmf'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Specialization',
          goal: 'Choose one specialization path',
          topics: [
            _fullStackTopic(
              id: 'red_team_path',
              title: 'Red Team Track',
              estimatedTime: '2-3 weeks',
              details: 'Advanced pentesting, exploit development, bug bounty practice.',
              resources: [
                _resource('PortSwigger Web Security Academy', 'article', 'https://portswigger.net/web-security'),
                _resource('HackerOne Hacktivity', 'article', 'https://hackerone.com/hacktivity'),
              ],
            ),
            _fullStackTopic(
              id: 'blue_team_path',
              title: 'Blue Team Track',
              estimatedTime: '2-3 weeks',
              details: 'SOC analyst workflows, threat hunting, SIEM engineering.',
              resources: [
                _resource('MITRE ATT&CK', 'article', 'https://attack.mitre.org/'),
              ],
            ),
            _fullStackTopic(
              id: 'cloud_security_path',
              title: 'Cloud Security Track',
              estimatedTime: '2-3 weeks',
              details: 'Cloud threat modeling and DevSecOps practices.',
              resources: [
                _resource('OWASP DevSecOps Guideline', 'article', 'https://owasp.org/www-project-devsecops-guideline/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build a portfolio with documented security work',
          topics: [
            _fullStackTopic(
              id: 'cyber_projects',
              title: 'Portfolio Projects and Reports',
              estimatedTime: '4-6 weeks',
              details: 'Create vulnerability assessment report, secure web app, SOC lab, and IR simulation.',
              resources: [
                _resource('TryHackMe Labs', 'article', 'https://tryhackme.com/hacktivities'),
                _resource('Hack The Box Academy', 'article', 'https://academy.hackthebox.com/'),
              ],
              checkpoints: [
                _checkpoint('Vulnerability Assessment Report'),
                _checkpoint('Secure Web App with OWASP Mitigations'),
                _checkpoint('SOC Lab with SIEM'),
                _checkpoint('Incident Response Simulation'),
                _checkpoint('GitHub + Reports + Documentation'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'os': ['Linux (Kali, Ubuntu)'],
        'tools': ['Nmap', 'Metasploit', 'Wireshark', 'Snort', 'Suricata'],
        'languages': ['Python', 'Bash'],
        'platforms': ['TryHackMe', 'Hack The Box'],
        'cloud': ['AWS Security Basics'],
      },
    };
  }

  Map<String, dynamic> _getCloudArchitectRoadmapTemplate() {
    return {
      'title': 'Cloud Solutions Architect',
      'description': 'Roadmap to become a Cloud Solutions Architect with architecture-first projects',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'IT and Cloud Foundations',
          goal: 'Build strong basics',
          topics: [
            _fullStackTopic(
              id: 'os_network_db_basics',
              title: 'Linux, Networking, and Database Basics',
              estimatedTime: '3-4 weeks',
              details:
                  'Linux fundamentals, TCP/IP and OSI, DNS/DHCP/HTTP, firewalls/NAT/VPN, SQL vs NoSQL, ACID, indexing.',
              resources: [
                _resource('Linux Journey', 'article', 'https://linuxjourney.com/'),
                _resource('Cisco Networking Academy', 'article', 'https://www.netacad.com/'),
                _resource('SQLBolt', 'article', 'https://sqlbolt.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Cloud Computing Fundamentals',
          goal: 'Understand how cloud works',
          topics: [
            _fullStackTopic(
              id: 'cloud_models',
              title: 'Cloud Models and Shared Responsibility',
              estimatedTime: '1-2 weeks',
              details:
                  'IaaS/PaaS/SaaS, public/private/hybrid cloud, regions/AZs, and shared responsibility model.',
              resources: [
                _resource('AWS Cloud Practitioner Essentials', 'article', 'https://aws.amazon.com/training/digital/aws-cloud-practitioner-essentials/'),
                _resource('Azure Cloud Concepts', 'article', 'https://learn.microsoft.com/en-us/training/paths/azure-fundamentals-describe-cloud-concepts/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Core Cloud Services',
          goal: 'Master one cloud deeply',
          topics: [
            _fullStackTopic(
              id: 'aws_core_services',
              title: 'AWS Core Services (Recommended First)',
              estimatedTime: '3-4 weeks',
              details: 'EC2, S3, VPC, IAM, RDS, CloudWatch.',
              resources: [
                _resource('AWS Documentation', 'article', 'https://docs.aws.amazon.com/'),
                _resource('AWS Skill Builder', 'article', 'https://explore.skillbuilder.aws/'),
              ],
              checkpoints: [
                _checkpoint('Launch EC2 Instance'),
                _checkpoint('Host Static Site on S3'),
                _checkpoint('Configure IAM Roles'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Cloud Architecture Design',
          goal: 'Design scalable and fault-tolerant systems',
          topics: [
            _fullStackTopic(
              id: 'ha_ft_dr',
              title: 'Scalability, Availability, and Disaster Recovery',
              estimatedTime: '2-3 weeks',
              details:
                  'High availability, auto scaling, load balancing, fault tolerance, and DR strategies.',
              resources: [
                _resource('AWS Well-Architected Framework', 'article', 'https://aws.amazon.com/architecture/well-architected/'),
                _resource('Google Cloud Architecture Framework', 'article', 'https://cloud.google.com/architecture/framework'),
              ],
            ),
            _fullStackTopic(
              id: 'arch_patterns',
              title: 'Architecture Patterns',
              estimatedTime: '1 week',
              details: 'Microservices, serverless, and event-driven architecture.',
              resources: [
                _resource('Martin Fowler Microservices', 'article', 'https://martinfowler.com/microservices/'),
                _resource('AWS Serverless', 'article', 'https://aws.amazon.com/serverless/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Security and Compliance',
          goal: 'Secure cloud systems',
          topics: [
            _fullStackTopic(
              id: 'cloud_security_core',
              title: 'IAM, Encryption, and Network Security',
              estimatedTime: '2 weeks',
              details:
                  'IAM policies, encryption at rest/in transit, security groups, NACLs, and KMS.',
              resources: [
                _resource('AWS IAM Best Practices', 'article', 'https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html'),
                _resource('AWS KMS Docs', 'article', 'https://docs.aws.amazon.com/kms/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'DevOps and Automation',
          goal: 'Automate everything',
          topics: [
            _fullStackTopic(
              id: 'cicd_iac_containers',
              title: 'CI/CD, IaC, and Containers',
              estimatedTime: '3 weeks',
              details:
                  'Git/GitHub, CI/CD pipelines, Terraform/CloudFormation, Docker, and Kubernetes basics.',
              resources: [
                _resource('Terraform Docs', 'article', 'https://developer.hashicorp.com/terraform/docs'),
                _resource('AWS CloudFormation Docs', 'article', 'https://docs.aws.amazon.com/cloudformation/'),
                _resource('Kubernetes Basics', 'article', 'https://kubernetes.io/docs/tutorials/kubernetes-basics/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Advanced Cloud Services',
          goal: 'Build modern architectures',
          topics: [
            _fullStackTopic(
              id: 'serverless_messaging_cdn_cache',
              title: 'Serverless, Messaging, CDN, and Caching',
              estimatedTime: '2 weeks',
              details:
                  'Lambda/API Gateway, SQS/PubSub, EventBridge, CloudFront, Redis/ElastiCache.',
              resources: [
                _resource('AWS Lambda Docs', 'article', 'https://docs.aws.amazon.com/lambda/'),
                _resource('Amazon SQS Docs', 'article', 'https://docs.aws.amazon.com/sqs/'),
                _resource('CloudFront Docs', 'article', 'https://docs.aws.amazon.com/AmazonCloudFront/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Monitoring, Cost, and Optimization',
          goal: 'Design cost-efficient systems',
          topics: [
            _fullStackTopic(
              id: 'monitoring_cost_perf',
              title: 'Observability and Cost Governance',
              estimatedTime: '1-2 weeks',
              details:
                  'Logging/monitoring, cost estimation, budgets, performance optimization, well-architected reviews.',
              resources: [
                _resource('Amazon CloudWatch Docs', 'article', 'https://docs.aws.amazon.com/cloudwatch/'),
                _resource('AWS Cost Management', 'article', 'https://aws.amazon.com/aws-cost-management/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build deployable architecture portfolio',
          topics: [
            _fullStackTopic(
              id: 'cloud_capstones',
              title: 'Cloud Architecture Capstone Projects',
              estimatedTime: '4-6 weeks',
              details:
                  'Scalable web app, serverless REST API, multi-tier architecture, disaster recovery setup.',
              resources: [
                _resource('AWS Architecture Center', 'article', 'https://aws.amazon.com/architecture/'),
                _resource('Diagrams as Code (draw.io/C4 refs)', 'article', 'https://c4model.com/'),
              ],
              checkpoints: [
                _checkpoint('Architecture Diagrams'),
                _checkpoint('GitHub IaC Code'),
                _checkpoint('Cost Breakdown Report'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'cloud': ['AWS'],
        'iac': ['Terraform'],
        'containers': ['Docker', 'Kubernetes'],
        'cicd': ['GitHub Actions'],
        'monitoring': ['CloudWatch'],
        'security': ['IAM', 'KMS'],
      },
    };
  }

  Map<String, dynamic> _getAIEngineerRoadmapTemplate() {
    return {
      'title': 'Artificial Intelligence Engineer',
      'description': 'Complete roadmap from fundamentals to production AI systems',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Strong Foundations',
          goal: 'Build mathematical and programming thinking',
          topics: [
            _fullStackTopic(
              id: 'math_for_ai',
              title: 'Math for AI',
              estimatedTime: '3-4 weeks',
              details: 'Linear algebra, probability/statistics, and calculus intuition for optimization.',
              resources: [
                _resource('Khan Academy Math', 'article', 'https://www.khanacademy.org/'),
                _resource('StatQuest', 'video', 'https://www.youtube.com/@statquest'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Programming (Python Mastery)',
          goal: 'Use Python fluently for AI',
          topics: [
            _fullStackTopic(
              id: 'python_ai_core',
              title: 'Python + Core Data Libraries',
              estimatedTime: '3-4 weeks',
              details: 'Python basics, OOP, error handling, NumPy, Pandas, Matplotlib, Seaborn.',
              resources: [
                _resource('Python Official Tutorial', 'article', 'https://docs.python.org/3/tutorial/'),
                _resource('NumPy Quickstart', 'article', 'https://numpy.org/doc/stable/user/quickstart.html'),
                _resource('Pandas User Guide', 'article', 'https://pandas.pydata.org/docs/user_guide/index.html'),
              ],
              checkpoints: [
                _checkpoint('Data Cleaning Scripts'),
                _checkpoint('Exploratory Data Analysis'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Data Handling and Visualization',
          goal: 'Understand data before AI',
          topics: [
            _fullStackTopic(
              id: 'data_preprocessing',
              title: 'Preprocessing and Feature Engineering',
              estimatedTime: '2 weeks',
              details: 'Missing values, scaling, transformations, and feature engineering.',
              resources: [
                _resource('Kaggle Data Cleaning', 'article', 'https://www.kaggle.com/learn/data-cleaning'),
                _resource('Kaggle Feature Engineering', 'article', 'https://www.kaggle.com/learn/feature-engineering'),
              ],
            ),
            _fullStackTopic(
              id: 'visualization_ai',
              title: 'Visualization with Matplotlib/Seaborn/Plotly',
              estimatedTime: '1 week',
              details: 'Communicate patterns and business insights with charts and dashboards.',
              resources: [
                _resource('Matplotlib Tutorials', 'article', 'https://matplotlib.org/stable/tutorials/index.html'),
                _resource('Seaborn Tutorial', 'article', 'https://seaborn.pydata.org/tutorial.html'),
                _resource('Plotly Python', 'article', 'https://plotly.com/python/'),
              ],
              checkpoints: [
                _checkpoint('Sales Data Analysis'),
                _checkpoint('Real-world Dataset Exploration'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Machine Learning',
          goal: 'Build intelligent models',
          topics: [
            _fullStackTopic(
              id: 'ml_supervised_ai',
              title: 'Supervised Learning',
              estimatedTime: '2 weeks',
              details: 'Linear/logistic regression, trees, random forest, and SVM.',
              resources: [
                _resource('Scikit-learn Supervised Learning', 'article', 'https://scikit-learn.org/stable/supervised_learning.html'),
              ],
            ),
            _fullStackTopic(
              id: 'ml_unsupervised_ai',
              title: 'Unsupervised Learning',
              estimatedTime: '1 week',
              details: 'K-means, hierarchical clustering, and PCA.',
              resources: [
                _resource('Scikit-learn Clustering', 'article', 'https://scikit-learn.org/stable/modules/clustering.html'),
              ],
              checkpoints: [
                _checkpoint('House Price Prediction'),
                _checkpoint('Spam Detection'),
                _checkpoint('Customer Churn Prediction'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Deep Learning',
          goal: 'Build neural-network based AI',
          topics: [
            _fullStackTopic(
              id: 'dl_core',
              title: 'Neural Networks Fundamentals',
              estimatedTime: '2 weeks',
              details: 'Backpropagation, optimization algorithms, activation functions.',
              resources: [
                _resource('Deep Learning Specialization', 'article', 'https://www.coursera.org/specializations/deep-learning'),
              ],
            ),
            _fullStackTopic(
              id: 'dl_models',
              title: 'CNN, RNN/LSTM, Transformers Intro',
              estimatedTime: '2 weeks',
              details: 'Use TensorFlow/PyTorch for vision, sequence, and transformer tasks.',
              resources: [
                _resource('TensorFlow Tutorials', 'article', 'https://www.tensorflow.org/tutorials'),
                _resource('PyTorch Tutorials', 'article', 'https://pytorch.org/tutorials/'),
              ],
              checkpoints: [
                _checkpoint('Image Classification Project'),
                _checkpoint('Face Recognition Project'),
                _checkpoint('Time-series Forecasting Project'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Natural Language Processing (NLP)',
          goal: 'Work with text and language',
          topics: [
            _fullStackTopic(
              id: 'nlp_core',
              title: 'NLP Fundamentals',
              estimatedTime: '1-2 weeks',
              details: 'Text preprocessing, TF-IDF, embeddings, transformers/BERT, LLM basics.',
              resources: [
                _resource('Hugging Face Course', 'article', 'https://huggingface.co/learn/nlp-course/chapter1/1'),
                _resource('spaCy Course', 'article', 'https://course.spacy.io/en/'),
              ],
              checkpoints: [
                _checkpoint('Chatbot Project'),
                _checkpoint('Resume Analyzer'),
                _checkpoint('Sentiment Analysis'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Computer Vision',
          goal: 'Make AI see',
          topics: [
            _fullStackTopic(
              id: 'cv_core',
              title: 'OpenCV and Detection Pipelines',
              estimatedTime: '2 weeks',
              details: 'Image preprocessing, object detection (YOLO), face detection/recognition.',
              resources: [
                _resource('OpenCV Python Tutorials', 'article', 'https://docs.opencv.org/4.x/d6/d00/tutorial_py_root.html'),
                _resource('Ultralytics YOLO Docs', 'article', 'https://docs.ultralytics.com/'),
              ],
              checkpoints: [
                _checkpoint('Smart Surveillance System'),
                _checkpoint('OCR System'),
                _checkpoint('Face Attendance System'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'MLOps and Deployment',
          goal: 'Deploy AI in production',
          topics: [
            _fullStackTopic(
              id: 'mlops_prod',
              title: 'Serving, CI/CD, and Monitoring',
              estimatedTime: '2 weeks',
              details: 'Model APIs with Flask/FastAPI, Dockerization, CI/CD basics, monitoring.',
              resources: [
                _resource('FastAPI Docs', 'article', 'https://fastapi.tiangolo.com/'),
                _resource('Docker Docs', 'article', 'https://docs.docker.com/'),
                _resource('MLflow Docs', 'article', 'https://mlflow.org/docs/latest/index.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Advanced AI Topics',
          goal: 'Explore cutting-edge domains',
          topics: [
            _fullStackTopic(
              id: 'advanced_ai',
              title: 'RL, Generative AI, and AI Ethics',
              estimatedTime: '2 weeks',
              details: 'Reinforcement learning, diffusion/generative models, prompt engineering, bias/ethics.',
              resources: [
                _resource('OpenAI Docs', 'article', 'https://platform.openai.com/docs/overview'),
                _resource('DeepMind x UCL RL Course', 'video', 'https://www.youtube.com/playlist?list=PLqYmG7hTraZCDxZ44o4p3N5Anz3lLRVZF'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build an industry-ready AI portfolio',
          topics: [
            _fullStackTopic(
              id: 'ai_capstones',
              title: '4-6 End-to-End AI Projects',
              estimatedTime: '6-8 weeks',
              details: 'End-to-end ML pipeline, NLP+LLM app, CV system, and deployed AI app.',
              resources: [
                _resource('Kaggle Datasets', 'article', 'https://www.kaggle.com/datasets'),
                _resource('Papers With Code', 'article', 'https://paperswithcode.com/'),
              ],
              checkpoints: [
                _checkpoint('End-to-End ML Pipeline'),
                _checkpoint('NLP + LLM Application'),
                _checkpoint('Computer Vision System'),
                _checkpoint('Deployed AI Web/App Project'),
                _checkpoint('GitHub + Dataset Links + Live Demo + README'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'language': ['Python'],
        'ml': ['Scikit-learn'],
        'dl': ['TensorFlow', 'PyTorch'],
        'nlp': ['Hugging Face'],
        'cv': ['OpenCV'],
        'deployment': ['FastAPI', 'Docker'],
        'cloud': ['AWS', 'GCP'],
      },
    };
  }

  Map<String, dynamic> _getDigitalMarketingRoadmapTemplate() {
    return {
      'title': 'Digital Marketing Specialist',
      'description': 'Roadmap to become industry-ready in digital marketing',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Marketing Fundamentals',
          goal: 'Understand how marketing works',
          topics: [
            _fullStackTopic(
              id: 'marketing_core',
              title: 'Digital Marketing Basics',
              estimatedTime: '2-3 weeks',
              details:
                  'Buyer persona, customer journey, branding basics, funnels (AARRR/TOFU-MOFU-BOFU), KPIs.',
              resources: [
                _resource('HubSpot Academy', 'article', 'https://academy.hubspot.com/'),
                _resource('Google Digital Garage', 'article', 'https://learndigital.withgoogle.com/digitalgarage'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Search Engine Optimization (SEO)',
          goal: 'Rank on Google',
          topics: [
            _fullStackTopic(
              id: 'seo_onpage_offpage',
              title: 'On-Page and Off-Page SEO',
              estimatedTime: '2 weeks',
              details:
                  'Keyword research, meta tags, internal links, backlinks, guest posting, social signals.',
              resources: [
                _resource('Google Search Central SEO Starter Guide', 'article', 'https://developers.google.com/search/docs/fundamentals/seo-starter-guide'),
                _resource('Ahrefs Blog SEO', 'article', 'https://ahrefs.com/blog/'),
              ],
            ),
            _fullStackTopic(
              id: 'seo_technical',
              title: 'Technical SEO',
              estimatedTime: '1 week',
              details: 'Site speed, mobile friendliness, core web vitals, sitemap, robots.txt.',
              resources: [
                _resource('Google Search Console Help', 'article', 'https://support.google.com/webmasters/'),
                _resource('SEMrush SEO Toolkit', 'article', 'https://www.semrush.com/kb/'),
                _resource('Ubersuggest Blog', 'article', 'https://neilpatel.com/blog/'),
              ],
              checkpoints: [
                _checkpoint('SEO Optimize a Blog/Website'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Search Engine Marketing (SEM/PPC)',
          goal: 'Run paid ads',
          topics: [
            _fullStackTopic(
              id: 'sem_core',
              title: 'Google Ads and Conversion Tracking',
              estimatedTime: '2 weeks',
              details: 'Search vs display ads, keyword bidding, ad copywriting, conversion tracking.',
              resources: [
                _resource('Google Ads Help', 'article', 'https://support.google.com/google-ads/'),
                _resource('Google Analytics Academy', 'article', 'https://analytics.google.com/analytics/academy/'),
              ],
              checkpoints: [
                _checkpoint('Dummy Ad Campaign Setup'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Social Media Marketing (SMM)',
          goal: 'Build brand presence',
          topics: [
            _fullStackTopic(
              id: 'smm_strategy',
              title: 'Platform and Content Strategy',
              estimatedTime: '2 weeks',
              details:
                  'Instagram/Facebook/LinkedIn/X strategy, hashtag research, influencer marketing, community management.',
              resources: [
                _resource('Meta Business Suite Guide', 'article', 'https://www.facebook.com/business/tools/meta-business-suite'),
                _resource('Hootsuite Blog', 'article', 'https://blog.hootsuite.com/'),
              ],
              checkpoints: [
                _checkpoint('30-day Social Media Content Plan'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Content Marketing',
          goal: 'Attract and engage users',
          topics: [
            _fullStackTopic(
              id: 'content_copywriting',
              title: 'Content and Copywriting',
              estimatedTime: '2 weeks',
              details: 'Blog writing, AIDA/PAS copy frameworks, video marketing, storytelling.',
              resources: [
                _resource('HubSpot Content Marketing', 'article', 'https://academy.hubspot.com/courses/content-marketing'),
                _resource('Canva Design School', 'article', 'https://www.canva.com/designschool/'),
                _resource('Grammarly Blog', 'article', 'https://www.grammarly.com/blog/'),
              ],
              checkpoints: [
                _checkpoint('Blog + Content Calendar'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Email and Automation Marketing',
          goal: 'Retain customers',
          topics: [
            _fullStackTopic(
              id: 'email_automation',
              title: 'Email Funnels and Drip Campaigns',
              estimatedTime: '1-2 weeks',
              details: 'Lead magnets, drip campaigns, segmentation, and automation workflows.',
              resources: [
                _resource('Mailchimp Marketing Guides', 'article', 'https://mailchimp.com/resources/'),
                _resource('HubSpot Email Marketing Guide', 'article', 'https://blog.hubspot.com/marketing/email-marketing-guide'),
                _resource('ConvertKit Creator Training', 'article', 'https://convertkit.com/resources'),
              ],
              checkpoints: [
                _checkpoint('Email Funnel Setup'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Analytics and Conversion Optimization',
          goal: 'Measure and improve performance',
          topics: [
            _fullStackTopic(
              id: 'ga4_gtm_cro',
              title: 'GA4, GTM, CRO, and A/B Testing',
              estimatedTime: '2 weeks',
              details: 'Event tracking, funnel analysis, CRO experiments, and A/B testing.',
              resources: [
                _resource('Google Analytics 4 Docs', 'article', 'https://support.google.com/analytics/answer/9304153'),
                _resource('Google Tag Manager Help', 'article', 'https://support.google.com/tagmanager/'),
                _resource('Hotjar Guides', 'article', 'https://help.hotjar.com/hc/en-us/categories/115001323967-Get-started'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'AI and Performance Marketing',
          goal: 'Use modern tools',
          topics: [
            _fullStackTopic(
              id: 'ai_performance',
              title: 'AI Workflows and Retargeting',
              estimatedTime: '1-2 weeks',
              details: 'AI-assisted content, chatbots, personalization, retargeting strategies.',
              resources: [
                _resource('ChatGPT Prompting Guide', 'article', 'https://platform.openai.com/docs/guides/prompt-engineering'),
                _resource('Zapier Learn', 'article', 'https://zapier.com/learn'),
                _resource('Jasper Resources', 'article', 'https://www.jasper.ai/resources'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build portfolio with measurable results',
          topics: [
            _fullStackTopic(
              id: 'dm_capstones',
              title: '5 Portfolio Case Studies',
              estimatedTime: '6-8 weeks',
              details:
                  'SEO audit, Google Ads campaign, social growth case study, email funnel, analytics dashboard.',
              resources: [
                _resource('Looker Studio', 'article', 'https://lookerstudio.google.com/'),
              ],
              checkpoints: [
                _checkpoint('SEO Audit Project'),
                _checkpoint('Google Ads Campaign'),
                _checkpoint('Social Media Growth Case Study'),
                _checkpoint('Email Marketing Funnel'),
                _checkpoint('Analytics Dashboard'),
                _checkpoint('Portfolio Website + Case Studies + Metrics'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'seo': ['Ahrefs', 'SEMrush'],
        'ads': ['Google Ads', 'Meta Ads'],
        'analytics': ['GA4', 'Google Tag Manager'],
        'design': ['Canva'],
        'automation': ['Zapier'],
        'ai': ['ChatGPT'],
      },
      'certifications': [
        'Google Ads Certification',
        'Google Analytics Certification',
        'HubSpot Content Marketing',
        'Meta Blueprint',
      ],
      'timeline': {
        'fundamentals': '1 month',
        'seoAdsSmm': '2-3 months',
        'projectsAndSpecialization': '2 months',
        'total': '5-6 months',
      },
    };
  }

  Map<String, dynamic> _getUiUxDesignerRoadmapTemplate() {
    return {
      'title': 'UI/UX Designer',
      'description': 'Roadmap to become a UI/UX Designer with strong case-study portfolio',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Design Foundations',
          goal: 'Think like a designer, not just style screens',
          topics: [
            _fullStackTopic(
              id: 'ui_ux_fundamentals',
              title: 'UI vs UX and Design Thinking',
              estimatedTime: '2-3 weeks',
              details:
                  'UI vs UX, design thinking (empathize/define/ideate/prototype/test), human-centered design, UX laws.',
              resources: [
                _resource('Nielsen Norman Group', 'article', 'https://www.nngroup.com/articles/'),
                _resource('IDEO Design Kit', 'article', 'https://www.designkit.org/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'UX Research',
          goal: 'Design based on users, not assumptions',
          topics: [
            _fullStackTopic(
              id: 'ux_research_methods',
              title: 'Research Methods and Problem Framing',
              estimatedTime: '2 weeks',
              details:
                  'User interviews, surveys, personas, empathy maps, journey maps, problem statements, competitor analysis.',
              resources: [
                _resource('NNGroup UX Research', 'article', 'https://www.nngroup.com/topic/ux-research/'),
                _resource('Interaction Design Foundation UX Research', 'article', 'https://www.interaction-design.org/literature/topics/user-research'),
              ],
              checkpoints: [
                _checkpoint('UX Case Study (Problem to Solution)'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Information Architecture',
          goal: 'Organize content clearly',
          topics: [
            _fullStackTopic(
              id: 'ia_flows',
              title: 'Sitemaps, User Flows, and Card Sorting',
              estimatedTime: '1-2 weeks',
              details: 'Build clear structures with sitemap, task flows, and information hierarchy.',
              resources: [
                _resource('FigJam', 'article', 'https://www.figma.com/figjam/'),
                _resource('Whimsical', 'article', 'https://whimsical.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Wireframing and Prototyping',
          goal: 'Design before visual polish',
          topics: [
            _fullStackTopic(
              id: 'wireframe_proto',
              title: 'Low-fi to High-fi Prototyping',
              estimatedTime: '2 weeks',
              details: 'Create low-fidelity and high-fidelity wireframes and interactive prototypes.',
              resources: [
                _resource('Figma Learn', 'article', 'https://help.figma.com/hc/en-us/categories/360002051613'),
                _resource('Adobe XD Learn (Optional)', 'article', 'https://helpx.adobe.com/xd/tutorials.html'),
              ],
              checkpoints: [
                _checkpoint('App Wireframe + Clickable Prototype'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'UI Design (Visual Design)',
          goal: 'Make it usable and beautiful',
          topics: [
            _fullStackTopic(
              id: 'visual_design_basics',
              title: 'Visual Hierarchy and UI Principles',
              estimatedTime: '2 weeks',
              details:
                  'Color theory, typography, layout/grids, spacing/alignment, iconography, and illustration usage.',
              resources: [
                _resource('Material Design', 'article', 'https://m3.material.io/'),
                _resource('Apple Human Interface Guidelines', 'article', 'https://developer.apple.com/design/human-interface-guidelines/'),
                _resource('Canva Design School', 'article', 'https://www.canva.com/designschool/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Design Systems and Accessibility',
          goal: 'Design scalable and inclusive products',
          topics: [
            _fullStackTopic(
              id: 'design_system_accessibility',
              title: 'Components, Variants, and WCAG',
              estimatedTime: '2 weeks',
              details:
                  'Design systems, reusable components, Figma auto-layout, accessibility contrast and readability.',
              resources: [
                _resource('Figma Auto Layout', 'article', 'https://help.figma.com/hc/en-us/articles/5731482952599-Use-auto-layout'),
                _resource('WCAG Overview', 'article', 'https://www.w3.org/WAI/standards-guidelines/wcag/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Usability Testing and Iteration',
          goal: 'Improve designs with feedback',
          topics: [
            _fullStackTopic(
              id: 'usability_iteration',
              title: 'Testing, Heuristics, and Iteration',
              estimatedTime: '1-2 weeks',
              details: 'Usability testing, A/B testing, heuristic evaluation, and iterative improvements.',
              resources: [
                _resource('Maze', 'article', 'https://maze.co/'),
                _resource('UsabilityHub', 'article', 'https://usabilityhub.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Collaboration and Handoff',
          goal: 'Work with developers smoothly',
          topics: [
            _fullStackTopic(
              id: 'dev_handoff',
              title: 'Design Specs and Responsive Handoff',
              estimatedTime: '1 week',
              details:
                  'Design-to-dev handoff, responsive specs, versioning workflow, and implementation clarity.',
              resources: [
                _resource('Figma Dev Mode', 'article', 'https://help.figma.com/hc/en-us/articles/15023124644247-Guide-to-Dev-Mode'),
                _resource('Zeplin', 'article', 'https://zeplin.io/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build portfolio-grade case studies',
          topics: [
            _fullStackTopic(
              id: 'uiux_case_studies',
              title: '5 End-to-End UI/UX Case Studies',
              estimatedTime: '6-8 weeks',
              details:
                  'Mobile app redesign, website UX improvement, SaaS dashboard, end-to-end product design, accessibility redesign.',
              resources: [
                _resource('Behance UI/UX Inspiration', 'article', 'https://www.behance.net/'),
                _resource('Dribbble', 'article', 'https://dribbble.com/'),
              ],
              checkpoints: [
                _checkpoint('Mobile App Redesign'),
                _checkpoint('Website UX Improvement'),
                _checkpoint('SaaS Dashboard Design'),
                _checkpoint('End-to-End Product Design'),
                _checkpoint('Accessibility-focused Redesign'),
                _checkpoint('Final Prototype + Case Study Documentation'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'design': ['Figma'],
        'research': ['FigJam'],
        'testing': ['Maze'],
        'prototyping': ['Figma'],
        'handoff': ['Figma Dev Mode'],
      },
      'certifications': [
        'Google UX Design Certificate',
        'Coursera UI/UX Specializations',
        'NNGroup UX Certification',
      ],
      'timeline': {
        'foundationsAndUx': '1-2 months',
        'uiDesignAndTools': '2 months',
        'projectsAndPortfolio': '2 months',
        'total': '5-6 months',
      },
    };
  }

  Map<String, dynamic> _getMobileDeveloperRoadmapTemplate() {
    return {
      'title': 'Mobile App Developer',
      'description': 'Roadmap to become an industry-ready mobile app developer',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Programming Fundamentals',
          goal: 'Think like a mobile developer',
          topics: [
            _fullStackTopic(
              id: 'prog_fundamentals_mobile',
              title: 'Programming Basics + OOP',
              estimatedTime: '2-3 weeks',
              details:
                  'Variables, loops, conditions, functions, OOP. Choose one main path: Kotlin/Java, Swift, or Dart (Flutter).',
              resources: [
                _resource('Dart Language Tour', 'article', 'https://dart.dev/language'),
                _resource('Kotlin Docs', 'article', 'https://kotlinlang.org/docs/home.html'),
                _resource('Swift Docs', 'article', 'https://docs.swift.org/swift-book/documentation/the-swift-programming-language/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Mobile App Basics',
          goal: 'Understand how mobile apps work',
          topics: [
            _fullStackTopic(
              id: 'mobile_app_lifecycle_ui',
              title: 'Lifecycle, UI, Navigation, State',
              estimatedTime: '2 weeks',
              details:
                  'App lifecycle, UI components, navigation patterns, state basics, responsive design.',
              resources: [
                _resource('Flutter App Architecture', 'article', 'https://docs.flutter.dev/app-architecture'),
                _resource('Android App Fundamentals', 'article', 'https://developer.android.com/courses/fundamentals-training/overview-v2'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Android / iOS / Flutter Development',
          goal: 'Build real apps',
          topics: [
            _fullStackTopic(
              id: 'flutter_core',
              title: 'Flutter Core (Recommended)',
              estimatedTime: '3-4 weeks',
              details:
                  'Widgets, layouts/themes, navigation, and state management with Provider/Riverpod.',
              resources: [
                _resource('Flutter Docs', 'article', 'https://docs.flutter.dev/'),
                _resource('Riverpod Docs', 'article', 'https://riverpod.dev/'),
              ],
            ),
            _fullStackTopic(
              id: 'native_paths',
              title: 'Native Tracks (Optional Deep Dive)',
              estimatedTime: '2 weeks',
              details: 'Android: Activities/Fragments/Compose; iOS: SwiftUI/ViewControllers.',
              resources: [
                _resource('Android Jetpack Compose', 'article', 'https://developer.android.com/jetpack/compose'),
                _resource('Apple SwiftUI Tutorials', 'article', 'https://developer.apple.com/tutorials/swiftui'),
              ],
              checkpoints: [
                _checkpoint('Calculator App'),
                _checkpoint('Notes App'),
                _checkpoint('To-Do List App'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Backend Integration',
          goal: 'Connect apps to servers',
          topics: [
            _fullStackTopic(
              id: 'rest_json_auth',
              title: 'REST APIs, JSON, HTTP, Authentication',
              estimatedTime: '2 weeks',
              details: 'Consume REST APIs, parse JSON, auth flows, and backend integration patterns.',
              resources: [
                _resource('REST API Guide', 'article', 'https://restfulapi.net/'),
                _resource('Firebase Auth', 'article', 'https://firebase.google.com/docs/auth'),
                _resource('Firestore', 'article', 'https://firebase.google.com/docs/firestore'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Local Storage and Databases',
          goal: 'Store data offline',
          topics: [
            _fullStackTopic(
              id: 'offline_storage',
              title: 'SQLite, Shared Preferences, Hive, Room',
              estimatedTime: '1-2 weeks',
              details: 'Implement local persistence and offline-first patterns.',
              resources: [
                _resource('Flutter local data persistence', 'article', 'https://docs.flutter.dev/cookbook/persistence'),
                _resource('Android Room', 'article', 'https://developer.android.com/training/data-storage/room'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'App Security and Performance',
          goal: 'Build safe and fast apps',
          topics: [
            _fullStackTopic(
              id: 'mobile_security_perf',
              title: 'Security, Permissions, and Optimization',
              estimatedTime: '1-2 weeks',
              details:
                  'Secure storage, auth/authorization, runtime permissions, memory/performance optimization.',
              resources: [
                _resource('OWASP Mobile Security', 'article', 'https://owasp.org/www-project-mobile-top-10/'),
                _resource('Flutter Performance Best Practices', 'article', 'https://docs.flutter.dev/perf/best-practices'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Testing and Debugging',
          goal: 'Reduce bugs',
          topics: [
            _fullStackTopic(
              id: 'testing_mobile',
              title: 'Unit, Widget/UI, and Integration Testing',
              estimatedTime: '1-2 weeks',
              details: 'Write tests and use debugger/profilers to catch and fix defects early.',
              resources: [
                _resource('Flutter Testing', 'article', 'https://docs.flutter.dev/testing'),
                _resource('Android Testing', 'article', 'https://developer.android.com/training/testing'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Deployment and DevOps',
          goal: 'Publish your app',
          topics: [
            _fullStackTopic(
              id: 'release_pipeline_mobile',
              title: 'Signing, Publishing, Versioning, CI/CD',
              estimatedTime: '1-2 weeks',
              details: 'Release workflow for Play Store/App Store with automated build/deploy pipeline.',
              resources: [
                _resource('Flutter deployment', 'article', 'https://docs.flutter.dev/deployment'),
                _resource('Google Play Console Help', 'article', 'https://support.google.com/googleplay/android-developer/'),
                _resource('App Store Connect Help', 'article', 'https://developer.apple.com/help/app-store-connect/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Advanced Topics',
          goal: 'Become industry-ready',
          topics: [
            _fullStackTopic(
              id: 'advanced_mobile_features',
              title: 'Push, Payments, Animations, Background, Maps',
              estimatedTime: '2 weeks',
              details:
                  'Push notifications, in-app purchases, advanced animations, background tasks, maps/location services.',
              resources: [
                _resource('Firebase Cloud Messaging', 'article', 'https://firebase.google.com/docs/cloud-messaging'),
                _resource('In-App Purchases (Flutter)', 'article', 'https://pub.dev/packages/in_app_purchase'),
                _resource('Google Maps Flutter', 'article', 'https://pub.dev/packages/google_maps_flutter'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build a production-grade portfolio',
          topics: [
            _fullStackTopic(
              id: 'mobile_capstones',
              title: 'Build 4-5 Complete Apps',
              estimatedTime: '6-8 weeks',
              details:
                  'Authentication app, e-commerce app, chat app, productivity app, AI-integrated app.',
              resources: [
                _resource('Flutter Samples', 'article', 'https://github.com/flutter/samples'),
              ],
              checkpoints: [
                _checkpoint('Authentication App'),
                _checkpoint('E-commerce App'),
                _checkpoint('Chat/Messaging App'),
                _checkpoint('Productivity App'),
                _checkpoint('AI-integrated App'),
                _checkpoint('GitHub Repo + Play Store/TestFlight Link'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'language': ['Dart'],
        'framework': ['Flutter'],
        'backend': ['Firebase'],
        'stateManagement': ['Provider', 'Riverpod'],
        'tools': ['Android Studio', 'Git'],
        'apis': ['REST'],
      },
    };
  }

  Map<String, dynamic> _getDevOpsRoadmapTemplate() {
    return {
      'title': 'DevOps Engineer',
      'description': 'Roadmap from beginner to industry-ready DevOps engineer',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'IT, OS and Networking Foundations',
          goal: 'Understand how systems really work',
          topics: [
            _fullStackTopic(
              id: 'linux_network_core',
              title: 'Linux and Networking Basics',
              estimatedTime: '3-4 weeks',
              details:
                  'Linux file system/permissions/processes/shell, TCP-IP/OSI, DNS, HTTP/HTTPS, ports, firewalls, load balancers.',
              resources: [
                _resource('Linux Journey', 'article', 'https://linuxjourney.com/'),
                _resource('Cisco Networking Academy', 'article', 'https://www.netacad.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Programming and Scripting',
          goal: 'Automate everything',
          topics: [
            _fullStackTopic(
              id: 'bash_python_yaml_json',
              title: 'Bash, Python, YAML, JSON',
              estimatedTime: '2-3 weeks',
              details: 'Write scripts and automations for recurring operations workflows.',
              resources: [
                _resource('Bash Guide', 'article', 'https://mywiki.wooledge.org/BashGuide'),
                _resource('Python Tutorial', 'article', 'https://docs.python.org/3/tutorial/'),
              ],
              checkpoints: [
                _checkpoint('Log Parser Script'),
                _checkpoint('Backup Automation Script'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Version Control and Collaboration',
          goal: 'Work like real teams',
          topics: [
            _fullStackTopic(
              id: 'git_collab',
              title: 'Git, GitHub/GitLab, Branching, PR Workflow',
              estimatedTime: '1-2 weeks',
              details: 'Deep Git workflows, branching strategy, code review and merge policies.',
              resources: [
                _resource('Atlassian Git Tutorials', 'article', 'https://www.atlassian.com/git/tutorials'),
                _resource('GitHub Docs', 'article', 'https://docs.github.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Cloud Computing',
          goal: 'Run infrastructure on cloud',
          topics: [
            _fullStackTopic(
              id: 'cloud_core_devops',
              title: 'Cloud Foundations and Core Services',
              estimatedTime: '3 weeks',
              details: 'IaaS/PaaS/SaaS, AWS/Azure/GCP fundamentals, EC2/S3/IAM/VPC, cloud networking.',
              resources: [
                _resource('AWS Training', 'article', 'https://aws.amazon.com/training/'),
                _resource('Azure Fundamentals', 'article', 'https://learn.microsoft.com/en-us/training/azure/'),
              ],
              checkpoints: [
                _checkpoint('Launch Cloud Server'),
                _checkpoint('Host Website'),
                _checkpoint('Configure IAM Roles'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Containers and Orchestration',
          goal: 'Package and scale applications',
          topics: [
            _fullStackTopic(
              id: 'docker_k8s',
              title: 'Docker, Compose, Kubernetes Fundamentals',
              estimatedTime: '3 weeks',
              details: 'Images/containers/volumes, compose files, pods/services/deployments.',
              resources: [
                _resource('Docker Docs', 'article', 'https://docs.docker.com/'),
                _resource('Kubernetes Basics', 'article', 'https://kubernetes.io/docs/tutorials/kubernetes-basics/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'CI/CD Pipelines',
          goal: 'Automate build and deployment',
          topics: [
            _fullStackTopic(
              id: 'cicd_tools',
              title: 'Jenkins, GitHub Actions, GitLab CI',
              estimatedTime: '2-3 weeks',
              details: 'Build-test-deploy pipelines, quality gates, and release automation.',
              resources: [
                _resource('Jenkins Docs', 'article', 'https://www.jenkins.io/doc/'),
                _resource('GitHub Actions Docs', 'article', 'https://docs.github.com/en/actions'),
                _resource('GitLab CI Docs', 'article', 'https://docs.gitlab.com/ee/ci/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Infrastructure as Code (IaC)',
          goal: 'Manage infrastructure using code',
          topics: [
            _fullStackTopic(
              id: 'iac_stack',
              title: 'Terraform, CloudFormation, Ansible',
              estimatedTime: '2-3 weeks',
              details: 'Provision infrastructure, manage config, and keep environments reproducible.',
              resources: [
                _resource('Terraform Docs', 'article', 'https://developer.hashicorp.com/terraform/docs'),
                _resource('AWS CloudFormation', 'article', 'https://docs.aws.amazon.com/cloudformation/'),
                _resource('Ansible Docs', 'article', 'https://docs.ansible.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Monitoring, Logging and Reliability',
          goal: 'Keep systems healthy',
          topics: [
            _fullStackTopic(
              id: 'observability_sre',
              title: 'Prometheus, Grafana, ELK, Alerts, SRE Basics',
              estimatedTime: '2 weeks',
              details: 'Metrics, logs, dashboards, alerting, and incident response fundamentals.',
              resources: [
                _resource('Prometheus Docs', 'article', 'https://prometheus.io/docs/introduction/overview/'),
                _resource('Grafana Docs', 'article', 'https://grafana.com/docs/'),
                _resource('Elastic Stack Docs', 'article', 'https://www.elastic.co/guide/index.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'DevSecOps and Best Practices',
          goal: 'Build secure pipelines',
          topics: [
            _fullStackTopic(
              id: 'devsecops_basics',
              title: 'Secrets, Scanning, Least Privilege, DR',
              estimatedTime: '1-2 weeks',
              details:
                  'Secrets management, vulnerability scanning, container security, least privilege, backups, disaster recovery.',
              resources: [
                _resource('OWASP DevSecOps Guideline', 'article', 'https://owasp.org/www-project-devsecops-guideline/'),
                _resource('Snyk Learn', 'article', 'https://learn.snyk.io/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Show practical DevOps capability',
          topics: [
            _fullStackTopic(
              id: 'devops_capstones',
              title: '4 End-to-End DevOps Projects',
              estimatedTime: '6-8 weeks',
              details: 'CI/CD pipeline, dockerized microservice, kubernetes deploy, terraform infra.',
              resources: [
                _resource('Awesome DevOps', 'article', 'https://github.com/wmariuss/awesome-devops'),
              ],
              checkpoints: [
                _checkpoint('CI/CD Pipeline for Web App'),
                _checkpoint('Dockerized Microservice'),
                _checkpoint('Kubernetes Deployment'),
                _checkpoint('Terraform Cloud Infrastructure'),
                _checkpoint('GitHub Repos + Architecture Diagrams + Automation Scripts'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'os': ['Linux'],
        'cloud': ['AWS'],
        'containers': ['Docker', 'Kubernetes'],
        'cicd': ['Jenkins', 'GitHub Actions'],
        'iac': ['Terraform', 'Ansible'],
        'monitoring': ['Prometheus', 'Grafana'],
      },
    };
  }

  Map<String, dynamic> _getGameDeveloperRoadmapTemplate() {
    return {
      'title': 'Game Developer',
      'description': 'Roadmap from beginner to playable game portfolio and publishing',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Programming Fundamentals',
          goal: 'Think like a game programmer',
          topics: [
            _fullStackTopic(
              id: 'game_prog_basics',
              title: 'Programming + OOP for Games',
              estimatedTime: '2-3 weeks',
              details: 'Variables, loops, conditions, functions, and OOP with C# (Unity) or C++ (Unreal).',
              resources: [
                _resource('C# Docs', 'article', 'https://learn.microsoft.com/en-us/dotnet/csharp/'),
                _resource('C++ Reference', 'article', 'https://en.cppreference.com/w/'),
              ],
              checkpoints: [
                _checkpoint('Simple Console Games'),
                _checkpoint('Logic and Math Puzzle Programs'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Game Development Basics',
          goal: 'Understand how games work',
          topics: [
            _fullStackTopic(
              id: 'game_loop_core',
              title: 'Game Loop, Input, Collision, Physics',
              estimatedTime: '2 weeks',
              details: 'Game loop architecture, FPS, input systems, collisions, and physics fundamentals.',
              resources: [
                _resource('Unity Learn Foundations', 'article', 'https://learn.unity.com/'),
                _resource('Game Programming Patterns', 'article', 'https://gameprogrammingpatterns.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Game Engine (Choose One First)',
          goal: 'Build real games with engine workflows',
          topics: [
            _fullStackTopic(
              id: 'unity_track',
              title: 'Unity Track (Recommended)',
              estimatedTime: '3-4 weeks',
              details:
                  'Unity Editor, GameObjects/components, scenes/prefabs, colliders, animations, UI system.',
              resources: [
                _resource('Unity Manual', 'article', 'https://docs.unity3d.com/Manual/index.html'),
                _resource('Unity Learn Pathways', 'article', 'https://learn.unity.com/pathways'),
              ],
            ),
            _fullStackTopic(
              id: 'unreal_track_optional',
              title: 'Unreal Track (Optional Later)',
              estimatedTime: '2 weeks',
              details: 'Blueprints, Unreal C++ basics, lighting/rendering workflows.',
              resources: [
                _resource('Unreal Engine Docs', 'article', 'https://dev.epicgames.com/documentation/en-us/unreal-engine'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Game Design Fundamentals',
          goal: 'Make fun, playable games',
          topics: [
            _fullStackTopic(
              id: 'design_mechanics_level',
              title: 'Mechanics, Level Design, and Balancing',
              estimatedTime: '2 weeks',
              details: 'Game mechanics, level design, player experience, balancing, and storytelling.',
              resources: [
                _resource('Game Design Document Guide', 'article', 'https://www.nuclino.com/articles/game-design-document-template'),
                _resource('GDC YouTube', 'video', 'https://www.youtube.com/@Gdconf'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Graphics, Audio and Assets',
          goal: 'Make games look and sound good',
          topics: [
            _fullStackTopic(
              id: 'assets_pipeline',
              title: '2D/3D Assets, Materials, Audio',
              estimatedTime: '2-3 weeks',
              details: 'Sprites, basic 3D modeling, shaders intro, SFX/music integration.',
              resources: [
                _resource('Blender Fundamentals', 'article', 'https://www.blender.org/support/tutorials/'),
                _resource('GIMP Docs', 'article', 'https://docs.gimp.org/'),
                _resource('Audacity Manual', 'article', 'https://manual.audacityteam.org/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'AI and Physics in Games',
          goal: 'Create smart game behavior',
          topics: [
            _fullStackTopic(
              id: 'game_ai_physics',
              title: 'FSM, Pathfinding, Rigidbody Systems',
              estimatedTime: '2 weeks',
              details: 'NPC behavior trees/FSM, A* pathfinding, forces and rigidbodies.',
              resources: [
                _resource('Unity AI Navigation', 'article', 'https://docs.unity3d.com/Manual/nav-Overview.html'),
                _resource('A* Pathfinding Intro', 'article', 'https://www.redblobgames.com/pathfinding/a-star/introduction.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Multiplayer and Online Games (Optional)',
          goal: 'Build connected gameplay',
          topics: [
            _fullStackTopic(
              id: 'multiplayer_basics',
              title: 'Networking, Sync, Matchmaking',
              estimatedTime: '2 weeks',
              details: 'Client-server model, latency handling, matchmaking, state sync.',
              resources: [
                _resource('Photon Docs', 'article', 'https://doc.photonengine.com/'),
                _resource('Mirror Networking Docs', 'article', 'https://mirror-networking.gitbook.io/docs/'),
                _resource('Unity Netcode', 'article', 'https://docs-multiplayer.unity3d.com/netcode/current/about/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Platform-Specific Development',
          goal: 'Publish on real platforms',
          topics: [
            _fullStackTopic(
              id: 'platform_optimization',
              title: 'Mobile/PC Builds and Optimization',
              estimatedTime: '1-2 weeks',
              details: 'Build settings, performance profiling, memory/CPU/GPU optimization.',
              resources: [
                _resource('Unity Performance Guide', 'article', 'https://docs.unity3d.com/Manual/BestPracticeGuides.html'),
                _resource('Unreal Optimization', 'article', 'https://dev.epicgames.com/documentation/en-us/unreal-engine/performance-and-profiling-in-unreal-engine'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Game Publishing and Monetization',
          goal: 'Release your game',
          topics: [
            _fullStackTopic(
              id: 'publishing_monetization',
              title: 'Store Publishing, Ads, IAP, Analytics',
              estimatedTime: '1-2 weeks',
              details: 'Play Store/Steam pipeline, in-app purchases, ads, and analytics events.',
              resources: [
                _resource('Google Play Console Help', 'article', 'https://support.google.com/googleplay/android-developer/'),
                _resource('Steamworks Docs', 'article', 'https://partner.steamgames.com/doc/home'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build a playable game portfolio',
          topics: [
            _fullStackTopic(
              id: 'game_capstones',
              title: 'Build 5 Playable Games',
              estimatedTime: '8-10 weeks',
              details:
                  '2D platformer, endless runner, puzzle game, 3D adventure, multiplayer mini-game.',
              resources: [
                _resource('Kenney Free Assets', 'article', 'https://kenney.nl/assets'),
              ],
              checkpoints: [
                _checkpoint('2D Platformer'),
                _checkpoint('Endless Runner'),
                _checkpoint('Puzzle Game'),
                _checkpoint('3D Adventure Game'),
                _checkpoint('Multiplayer Mini-game'),
                _checkpoint('Playable Builds + Gameplay Video + GitHub + GDD'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'engine': ['Unity'],
        'language': ['C#'],
        'graphics': ['Blender'],
        'audio': ['Audacity'],
        'publishing': ['Play Store', 'Steam'],
      },
    };
  }

  Map<String, dynamic> _getProductManagerRoadmapTemplate() {
    return {
      'title': 'Product Manager',
      'description': 'Roadmap to become an execution-focused, data-driven Product Manager',
      'totalSteps': 10,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Product Management Foundations',
          goal: 'Think like a product owner',
          topics: [
            _fullStackTopic(
              id: 'pm_foundations',
              title: 'PM Role, Lifecycle, Agile Basics',
              estimatedTime: '2 weeks',
              details:
                  'PM vs engineering vs design roles, product lifecycle, agile vs waterfall, stakeholder management.',
              resources: [
                _resource('Product School Blog', 'article', 'https://productschool.com/blog'),
                _resource('Atlassian Agile Guide', 'article', 'https://www.atlassian.com/agile'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'User and Market Understanding',
          goal: 'Build products users actually want',
          topics: [
            _fullStackTopic(
              id: 'research_personas_market',
              title: 'Research, Personas, Journey, Competitor Analysis',
              estimatedTime: '2 weeks',
              details:
                  'User interviews, personas, journey mapping, market sizing, competitor teardown.',
              resources: [
                _resource('NNGroup User Research', 'article', 'https://www.nngroup.com/topic/user-research/'),
                _resource('UX Planet Competitive Analysis', 'article', 'https://uxplanet.org/tagged/competitive-analysis'),
              ],
              checkpoints: [
                _checkpoint('User Interviews'),
                _checkpoint('Competitive Teardown'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Product Strategy and Vision',
          goal: 'Decide what to build',
          topics: [
            _fullStackTopic(
              id: 'vision_okr_prioritization',
              title: 'Vision, OKRs, Roadmapping, Prioritization',
              estimatedTime: '2-3 weeks',
              details:
                  'Product mission/vision, value proposition, outcome-led roadmap, RICE/MoSCoW/Kano.',
              resources: [
                _resource('Reforge Essays', 'article', 'https://www.reforge.com/blog'),
                _resource('ProductPlan Roadmapping', 'article', 'https://www.productplan.com/learn/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Requirements and Documentation',
          goal: 'Communicate clearly',
          topics: [
            _fullStackTopic(
              id: 'prd_user_stories',
              title: 'PRDs, User Stories, Acceptance Criteria',
              estimatedTime: '1-2 weeks',
              details:
                  'Write clear requirements and collaborate on wireframes/specifications.',
              resources: [
                _resource('Atlassian User Stories', 'article', 'https://www.atlassian.com/agile/project-management/user-stories'),
                _resource('Confluence Templates', 'article', 'https://www.atlassian.com/software/confluence/templates'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Agile and Execution',
          goal: 'Deliver products efficiently',
          topics: [
            _fullStackTopic(
              id: 'scrum_execution',
              title: 'Scrum Ceremonies, Backlog, Release Planning',
              estimatedTime: '2 weeks',
              details:
                  'Sprint planning, grooming, standups, retros, release planning, risk management.',
              resources: [
                _resource('Scrum Guide', 'article', 'https://scrumguides.org/'),
                _resource('Jira Software Guide', 'article', 'https://www.atlassian.com/software/jira/guides'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Analytics and Metrics',
          goal: 'Measure product success',
          topics: [
            _fullStackTopic(
              id: 'product_metrics',
              title: 'North Star, Funnels, Cohorts, Experiments',
              estimatedTime: '2 weeks',
              details:
                  'Define KPIs, run A/B tests, and make data-driven decisions using product analytics.',
              resources: [
                _resource('Mixpanel Learn', 'article', 'https://mixpanel.com/blog/'),
                _resource('Amplitude Guides', 'article', 'https://amplitude.com/guides'),
                _resource('Google Analytics Academy', 'article', 'https://analytics.google.com/analytics/academy/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Cross-Functional Collaboration',
          goal: 'Work with everyone',
          topics: [
            _fullStackTopic(
              id: 'xfn_leadership',
              title: 'Engineering, Design, GTM Collaboration',
              estimatedTime: '1-2 weeks',
              details:
                  'Align engineering/design/marketing/sales and lead without direct authority.',
              resources: [
                _resource('Lenny’s Newsletter', 'article', 'https://www.lennysnewsletter.com/'),
                _resource('Mind the Product', 'article', 'https://www.mindtheproduct.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Product Launch and Growth',
          goal: 'Take product to market',
          topics: [
            _fullStackTopic(
              id: 'gtm_growth',
              title: 'GTM, Launch Planning, Feedback Loops',
              estimatedTime: '1-2 weeks',
              details: 'Plan launches, capture feedback, iterate quickly, and scale what works.',
              resources: [
                _resource('HubSpot Go-to-Market Guide', 'article', 'https://blog.hubspot.com/marketing/go-to-market-strategy'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'AI and Tech Awareness',
          goal: 'Be technically confident',
          topics: [
            _fullStackTopic(
              id: 'pm_technical_fluency',
              title: 'APIs, System Basics, AI/ML, Data Pipelines',
              estimatedTime: '2 weeks',
              details:
                  'Understand API/system architecture, AI/ML fundamentals, no-code tools, and prompt engineering basics.',
              resources: [
                _resource('Postman API Learning', 'article', 'https://learning.postman.com/'),
                _resource('OpenAI Prompting Guide', 'article', 'https://platform.openai.com/docs/guides/prompt-engineering'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_10',
          title: 'Real-World Practice (Mandatory)',
          goal: 'Build PM portfolio evidence',
          topics: [
            _fullStackTopic(
              id: 'pm_case_studies',
              title: '3-4 Product Case Studies',
              estimatedTime: '6-8 weeks',
              details:
                  'End-to-end product case study, feature launch proposal, 6-12 month roadmap, metrics and experiment design.',
              resources: [
                _resource('Product Teardowns Collection', 'article', 'https://www.producthunt.com/stories'),
              ],
              checkpoints: [
                _checkpoint('End-to-End Product Case Study'),
                _checkpoint('Feature Launch Proposal'),
                _checkpoint('6-12 Month Product Roadmap'),
                _checkpoint('Metrics and Experiment Design'),
                _checkpoint('PRDs + User Flows + Metrics Portfolio'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'docs': ['Notion', 'Confluence'],
        'planning': ['Jira', 'Trello'],
        'design': ['Figma'],
        'analytics': ['Google Analytics', 'Mixpanel'],
        'communication': ['Slack'],
      },
    };
  }

  Map<String, dynamic> _getMachineLearningEngineerRoadmapTemplate() {
    return {
      'title': 'Machine Learning Engineer',
      'description': 'Roadmap from fundamentals to production ML systems',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Strong Foundations',
          goal: 'Build math and CS fundamentals',
          topics: [
            _fullStackTopic(
              id: 'ml_math_foundations',
              title: 'Linear Algebra, Probability, Statistics, Calculus',
              estimatedTime: '4-5 weeks',
              details:
                  'Vectors/matrices/eigen intuition, Bayes theorem, distributions, derivatives and gradient descent intuition.',
              resources: [
                _resource('Khan Academy', 'article', 'https://www.khanacademy.org/'),
                _resource('StatQuest', 'video', 'https://www.youtube.com/@statquest'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Programming and CS Basics',
          goal: 'Write efficient, clean ML code',
          topics: [
            _fullStackTopic(
              id: 'python_cs_linux_git',
              title: 'Python, DSA, OOP, Linux, Git',
              estimatedTime: '3-4 weeks',
              details:
                  'Advanced Python, core data structures/algorithms, OOP design, Linux basics, Git workflows.',
              resources: [
                _resource('Python Docs', 'article', 'https://docs.python.org/3/'),
                _resource('Git Documentation', 'article', 'https://git-scm.com/doc'),
                _resource('Linux Journey', 'article', 'https://linuxjourney.com/'),
              ],
            ),
            _fullStackTopic(
              id: 'numpy_pandas_core',
              title: 'NumPy and Pandas Core Usage',
              estimatedTime: '1-2 weeks',
              details: 'Vectorized operations, dataframe manipulation, and efficient feature prep.',
              resources: [
                _resource('NumPy Quickstart', 'article', 'https://numpy.org/doc/stable/user/quickstart.html'),
                _resource('Pandas User Guide', 'article', 'https://pandas.pydata.org/docs/user_guide/index.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Data Engineering Basics',
          goal: 'Handle real-world data',
          topics: [
            _fullStackTopic(
              id: 'data_prep_sql_etl',
              title: 'Preprocessing, Feature Engineering, SQL, ETL',
              estimatedTime: '2-3 weeks',
              details:
                  'Data cleaning/preprocessing, SQL joins/indexing, ETL concepts, and intro pipelines.',
              resources: [
                _resource('SQLBolt', 'article', 'https://sqlbolt.com/'),
                _resource('PostgreSQL Tutorial', 'article', 'https://www.postgresqltutorial.com/'),
                _resource('SQLAlchemy Docs', 'article', 'https://docs.sqlalchemy.org/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Machine Learning (Core)',
          goal: 'Build and evaluate models',
          topics: [
            _fullStackTopic(
              id: 'ml_supervised_core',
              title: 'Supervised Learning',
              estimatedTime: '2-3 weeks',
              details:
                  'Linear/logistic regression, decision trees, random forests, SVM, gradient boosting (XGBoost/LightGBM).',
              resources: [
                _resource('Scikit-learn Supervised Learning', 'article', 'https://scikit-learn.org/stable/supervised_learning.html'),
                _resource('XGBoost Docs', 'article', 'https://xgboost.readthedocs.io/en/stable/'),
                _resource('LightGBM Docs', 'article', 'https://lightgbm.readthedocs.io/'),
              ],
            ),
            _fullStackTopic(
              id: 'ml_unsupervised_core',
              title: 'Unsupervised Learning',
              estimatedTime: '1-2 weeks',
              details: 'K-Means, hierarchical clustering, PCA and dimensionality reduction.',
              resources: [
                _resource('Scikit-learn Clustering', 'article', 'https://scikit-learn.org/stable/modules/clustering.html'),
                _resource('Scikit-learn PCA', 'article', 'https://scikit-learn.org/stable/modules/decomposition.html'),
              ],
              checkpoints: [
                _checkpoint('Credit Risk Prediction'),
                _checkpoint('Basic Recommendation System'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Deep Learning',
          goal: 'Build neural network models',
          topics: [
            _fullStackTopic(
              id: 'dl_fundamentals',
              title: 'Neural Nets, Backprop, Optimization',
              estimatedTime: '2 weeks',
              details: 'Core deep learning concepts and training optimization.',
              resources: [
                _resource('PyTorch Tutorials', 'article', 'https://pytorch.org/tutorials/'),
                _resource('TensorFlow Tutorials', 'article', 'https://www.tensorflow.org/tutorials'),
              ],
            ),
            _fullStackTopic(
              id: 'dl_models_ml_engineer',
              title: 'CNN, RNN/LSTM, Transformers (Intro)',
              estimatedTime: '2 weeks',
              details: 'Vision/time-series/sequence models with practical projects.',
              resources: [
                _resource('Hugging Face Course', 'article', 'https://huggingface.co/learn/nlp-course/chapter1/1'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'NLP and Computer Vision',
          goal: 'Work with unstructured data',
          topics: [
            _fullStackTopic(
              id: 'nlp_cv_core_ml',
              title: 'NLP + CV Applied Workflows',
              estimatedTime: '2-3 weeks',
              details:
                  'Tokenization, embeddings, transformers/BERT/LLM basics; OpenCV, classification, object detection (YOLO).',
              resources: [
                _resource('spaCy Course', 'article', 'https://course.spacy.io/en/'),
                _resource('OpenCV Python Tutorials', 'article', 'https://docs.opencv.org/4.x/d6/d00/tutorial_py_root.html'),
                _resource('Ultralytics YOLO Docs', 'article', 'https://docs.ultralytics.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'MLOps and Production ML',
          goal: 'Deploy, scale, and monitor models',
          topics: [
            _fullStackTopic(
              id: 'mlops_prod_ml_engineer',
              title: 'Serving, CI/CD, Versioning, Monitoring',
              estimatedTime: '3 weeks',
              details:
                  'FastAPI serving, Docker/Kubernetes, CI/CD for ML, MLflow, DVC, Airflow, drift monitoring.',
              resources: [
                _resource('FastAPI Docs', 'article', 'https://fastapi.tiangolo.com/'),
                _resource('MLflow Docs', 'article', 'https://mlflow.org/docs/latest/index.html'),
                _resource('DVC Docs', 'article', 'https://dvc.org/doc'),
                _resource('Airflow Docs', 'article', 'https://airflow.apache.org/docs/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'System Design for ML',
          goal: 'Design scalable ML systems',
          topics: [
            _fullStackTopic(
              id: 'ml_system_design',
              title: 'Inference Patterns, Feature Stores, Pipelines',
              estimatedTime: '2 weeks',
              details:
                  'ML architecture, online vs offline inference, feature stores, pipelines, scalability and latency tradeoffs.',
              resources: [
                _resource('Google ML System Design (TFX)', 'article', 'https://www.tensorflow.org/tfx/guide'),
                _resource('Designing ML Systems (notes)', 'article', 'https://www.oreilly.com/library/view/designing-machine-learning/9781098107956/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build production-level portfolio',
          topics: [
            _fullStackTopic(
              id: 'ml_engineer_capstones',
              title: '5 Production-oriented ML Projects',
              estimatedTime: '8-10 weeks',
              details:
                  'End-to-end pipeline, recommendation system, NLP/CV project, deployed ML API, ML system design case study.',
              resources: [
                _resource('Kaggle Datasets', 'article', 'https://www.kaggle.com/datasets'),
                _resource('Papers With Code', 'article', 'https://paperswithcode.com/'),
              ],
              checkpoints: [
                _checkpoint('End-to-End ML Pipeline'),
                _checkpoint('Recommendation System'),
                _checkpoint('NLP or CV Project'),
                _checkpoint('Deployed ML API'),
                _checkpoint('ML System Design Case Study'),
                _checkpoint('Clean GitHub Repos + Monitoring Dashboards'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'language': ['Python'],
        'ml': ['Scikit-learn'],
        'dl': ['PyTorch'],
        'data': ['SQL', 'Pandas'],
        'mlops': ['MLflow', 'DVC'],
        'deployment': ['FastAPI', 'Docker'],
        'cloud': ['AWS', 'GCP'],
      },
    };
  }

  Map<String, dynamic> _getBlockchainDeveloperRoadmapTemplate() {
    return {
      'title': 'Blockchain Developer',
      'description': 'Roadmap to become a production-ready Web3 and smart contract developer',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Programming and CS Foundations',
          goal: 'Write secure, logical code',
          topics: [
            _fullStackTopic(
              id: 'blockchain_prog_basics',
              title: 'Programming, OOP, Data Structures, Crypto Basics',
              estimatedTime: '3-4 weeks',
              details:
                  'Programming fundamentals, OOP, arrays/hash maps/trees, hashing and digital signatures.',
              resources: [
                _resource('JavaScript Guide (MDN)', 'article', 'https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide'),
                _resource('Python Docs', 'article', 'https://docs.python.org/3/'),
                _resource('Solidity Docs', 'article', 'https://docs.soliditylang.org/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Blockchain Fundamentals',
          goal: 'Understand blockchain internals',
          topics: [
            _fullStackTopic(
              id: 'ledger_consensus',
              title: 'Ledgers, Blocks, Transactions, Consensus',
              estimatedTime: '2 weeks',
              details:
                  'Distributed ledger model, PoW/PoS, public vs private chains, Bitcoin vs Ethereum.',
              resources: [
                _resource('Ethereum Docs Intro', 'article', 'https://ethereum.org/en/developers/docs/'),
                _resource('Bitcoin Whitepaper', 'article', 'https://bitcoin.org/bitcoin.pdf'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Cryptography for Blockchain',
          goal: 'Secure transactions and identities',
          topics: [
            _fullStackTopic(
              id: 'crypto_blockchain',
              title: 'SHA-256, Merkle Trees, Public-Key Crypto',
              estimatedTime: '1-2 weeks',
              details: 'Wallet/key mechanics, hash functions, signatures, and Merkle proofs.',
              resources: [
                _resource('Crypto 101', 'article', 'https://www.crypto101.io/'),
                _resource('Merkle Tree Intro', 'article', 'https://ethereum.org/en/developers/docs/data-structures-and-encoding/patricia-merkle-trie/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Smart Contract Development',
          goal: 'Build trustless applications',
          topics: [
            _fullStackTopic(
              id: 'solidity_evm_core',
              title: 'Ethereum, EVM, Solidity Lifecycle',
              estimatedTime: '3 weeks',
              details:
                  'Contracts, modifiers, events, inheritance, deployment lifecycle on EVM-compatible chains.',
              resources: [
                _resource('Solidity by Example', 'article', 'https://solidity-by-example.org/'),
                _resource('Remix IDE', 'article', 'https://remix.ethereum.org/'),
                _resource('Hardhat Docs', 'article', 'https://hardhat.org/docs'),
                _resource('Truffle Docs', 'article', 'https://archive.trufflesuite.com/docs/'),
              ],
              checkpoints: [
                _checkpoint('ERC-20 Token Project'),
                _checkpoint('ERC-721 NFT Project'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Smart Contract Testing and Security',
          goal: 'Avoid hacks and exploits',
          topics: [
            _fullStackTopic(
              id: 'contract_testing_security',
              title: 'Testing, Gas Optimization, Vulnerabilities',
              estimatedTime: '2 weeks',
              details:
                  'Unit tests, gas optimization, reentrancy, overflow/underflow, front-running protections.',
              resources: [
                _resource('OpenZeppelin Contracts', 'article', 'https://docs.openzeppelin.com/contracts/'),
                _resource('Slither', 'article', 'https://github.com/crytic/slither'),
                _resource('MythX', 'article', 'https://mythx.io/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'DApp Development (Full Stack Web3)',
          goal: 'Connect blockchain to UI',
          topics: [
            _fullStackTopic(
              id: 'web3_frontend',
              title: 'Ethers/Web3.js + Wallet Integration',
              estimatedTime: '2-3 weeks',
              details:
                  'Build Web3 frontends with React/Next, MetaMask connection, contract interactions.',
              resources: [
                _resource('Ethers.js Docs', 'article', 'https://docs.ethers.org/'),
                _resource('web3.js Docs', 'article', 'https://web3js.readthedocs.io/'),
                _resource('MetaMask Developer Docs', 'article', 'https://docs.metamask.io/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Blockchain Infrastructure',
          goal: 'Deploy and scale apps',
          topics: [
            _fullStackTopic(
              id: 'infra_oracles_storage',
              title: 'RPC Providers, IPFS, Oracles',
              estimatedTime: '1-2 weeks',
              details:
                  'Node/RPC providers (Infura/Alchemy), decentralized storage (IPFS/Filecoin), oracles (Chainlink).',
              resources: [
                _resource('Infura Docs', 'article', 'https://docs.infura.io/'),
                _resource('Alchemy Docs', 'article', 'https://docs.alchemy.com/'),
                _resource('IPFS Docs', 'article', 'https://docs.ipfs.tech/'),
                _resource('Chainlink Docs', 'article', 'https://docs.chain.link/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Advanced Blockchain Topics',
          goal: 'Become industry-ready',
          topics: [
            _fullStackTopic(
              id: 'advanced_web3',
              title: 'L2, DeFi, DAO, NFT, Bridges, ZK Intro',
              estimatedTime: '2-3 weeks',
              details:
                  'Polygon/Arbitrum, DeFi protocols, DAO governance, NFT marketplaces, bridges, ZK basics.',
              resources: [
                _resource('Ethereum Layer 2 Docs', 'article', 'https://ethereum.org/en/layer-2/'),
                _resource('Polygon Docs', 'article', 'https://docs.polygon.technology/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Projects (Mandatory)',
          goal: 'Build production Web3 portfolio',
          topics: [
            _fullStackTopic(
              id: 'blockchain_capstones',
              title: '4 Deployed Web3 Projects',
              estimatedTime: '8-10 weeks',
              details:
                  'Token + crowdsale, NFT marketplace, DeFi staking app, DAO voting system.',
              resources: [
                _resource('OpenZeppelin Guides', 'article', 'https://docs.openzeppelin.com/learn/'),
              ],
              checkpoints: [
                _checkpoint('Token + Crowdsale'),
                _checkpoint('NFT Marketplace'),
                _checkpoint('DeFi Staking App'),
                _checkpoint('DAO Voting System'),
                _checkpoint('Deployed Contracts + Testnet Links + Live Frontend'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'language': ['Solidity', 'JavaScript'],
        'frontend': ['React', 'Next.js'],
        'blockchain': ['Ethereum', 'Polygon'],
        'tools': ['Hardhat', 'Remix'],
        'infrastructure': ['Infura', 'Alchemy'],
        'storage': ['IPFS'],
      },
    };
  }

  Map<String, dynamic> _getBusinessAnalystRoadmapTemplate() {
    return {
      'title': 'Business Analyst',
      'description': 'Roadmap to become a business analyst who bridges business and technology',
      'totalSteps': 9,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Business and BA Fundamentals',
          goal: 'Think like a bridge between business and tech',
          topics: [
            _fullStackTopic(
              id: 'ba_foundations',
              title: 'BA Role, SDLC, Agile vs Waterfall',
              estimatedTime: '2 weeks',
              details:
                  'Understand BA responsibilities, business processes/workflows, SDLC, and delivery models.',
              resources: [
                _resource('IIBA', 'article', 'https://www.iiba.org/'),
                _resource('Atlassian Agile Guides', 'article', 'https://www.atlassian.com/agile'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Requirement Gathering and Elicitation',
          goal: 'Understand business needs clearly',
          topics: [
            _fullStackTopic(
              id: 'requirements_elicitation',
              title: 'Stakeholders, Elicitation Techniques, Requirements Types',
              estimatedTime: '2-3 weeks',
              details:
                  'Interviews, workshops, surveys, functional vs non-functional requirements, and business rules.',
              resources: [
                _resource('BABOK Overview', 'article', 'https://www.iiba.org/babok-guide/'),
                _resource('Requirements Engineering Basics', 'article', 'https://www.atlassian.com/software/confluence/guides/requirements'),
              ],
              checkpoints: [
                _checkpoint('BRD Draft'),
                _checkpoint('FRD Draft'),
                _checkpoint('Use Case Set'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Documentation and Communication',
          goal: 'Communicate clearly to all teams',
          topics: [
            _fullStackTopic(
              id: 'ba_docs_communication',
              title: 'User Stories, Acceptance Criteria, Change Management',
              estimatedTime: '1-2 weeks',
              details:
                  'Write clear artifacts and drive communication across engineering, QA, and stakeholders.',
              resources: [
                _resource('Confluence Templates', 'article', 'https://www.atlassian.com/software/confluence/templates'),
                _resource('Notion Guides', 'article', 'https://www.notion.so/help/guides'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Process Modeling and Analysis',
          goal: 'Visualize and improve processes',
          topics: [
            _fullStackTopic(
              id: 'process_modeling_ba',
              title: 'AS-IS / TO-BE, BPMN, Gap and Root-Cause Analysis',
              estimatedTime: '2 weeks',
              details:
                  'Build process diagrams, run gap analysis, and use 5 Whys/Fishbone for root-cause analysis.',
              resources: [
                _resource('Lucidchart Process Mapping', 'article', 'https://www.lucidchart.com/pages/process-mapping'),
                _resource('Draw.io', 'article', 'https://www.diagrams.net/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Data Analysis for Business Analysts',
          goal: 'Make data-driven decisions',
          topics: [
            _fullStackTopic(
              id: 'ba_data_analytics',
              title: 'Excel Advanced, SQL, KPIs, Dashboards',
              estimatedTime: '2-3 weeks',
              details:
                  'Pivot tables, VLOOKUP/XLOOKUP, SQL basics, KPI interpretation, BI dashboard reading.',
              resources: [
                _resource('Microsoft Excel Training', 'article', 'https://support.microsoft.com/excel'),
                _resource('SQLBolt', 'article', 'https://sqlbolt.com/'),
                _resource('Power BI Learning', 'article', 'https://learn.microsoft.com/en-us/power-bi/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'Stakeholder and Agile Collaboration',
          goal: 'Work smoothly with teams',
          topics: [
            _fullStackTopic(
              id: 'collab_agile_ba',
              title: 'Scrum Ceremonies, Backlog, Negotiation, Conflict Management',
              estimatedTime: '1-2 weeks',
              details:
                  'Participate in sprint rituals, refine backlog, and handle cross-team alignment.',
              resources: [
                _resource('Scrum Guide', 'article', 'https://scrumguides.org/'),
                _resource('Jira Software Guide', 'article', 'https://www.atlassian.com/software/jira/guides'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Testing and Validation',
          goal: 'Ensure requirements are met',
          topics: [
            _fullStackTopic(
              id: 'uat_validation',
              title: 'UAT, Test Cases, Defects, Traceability',
              estimatedTime: '1-2 weeks',
              details:
                  'Translate requirements into test scenarios, manage defects, and maintain RTM.',
              resources: [
                _resource('ISTQB Fundamentals (overview)', 'article', 'https://www.istqb.org/'),
                _resource('Requirements Traceability Matrix Guide', 'article', 'https://www.guru99.com/traceability-matrix.html'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_8',
          title: 'Domain Specialization',
          goal: 'Become valuable in one domain',
          topics: [
            _fullStackTopic(
              id: 'domain_specialization_ba',
              title: 'Choose Domain: IT, BFSI, Healthcare, or E-commerce',
              estimatedTime: '2 weeks',
              details:
                  'Develop domain vocabulary, regulations context, and domain-specific process templates.',
              resources: [
                _resource('BA Times Domain Articles', 'article', 'https://www.batimes.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_9',
          title: 'Real-World Practice (Mandatory)',
          goal: 'Build case-study portfolio',
          topics: [
            _fullStackTopic(
              id: 'ba_capstones',
              title: '4 Business Analyst Case Studies',
              estimatedTime: '6-8 weeks',
              details:
                  'Requirement gathering case, process improvement, KPI dashboard analysis, agile project documentation.',
              resources: [
                _resource('Notion Templates for Case Studies', 'article', 'https://www.notion.so/templates'),
              ],
              checkpoints: [
                _checkpoint('Requirement Gathering Case Study'),
                _checkpoint('Process Improvement Project'),
                _checkpoint('Dashboard and KPI Analysis'),
                _checkpoint('Agile Project Documentation'),
                _checkpoint('BRD + FRD + User Stories + Diagrams + Reports'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'docs': ['MS Excel', 'MS Word', 'Notion'],
        'analysis': ['Excel', 'SQL'],
        'visualization': ['Power BI', 'Tableau'],
        'agile': ['Jira'],
        'diagramming': ['Draw.io', 'Visio'],
      },
    };
  }

  Map<String, dynamic> _getQaEngineerRoadmapTemplate() {
    return {
      'title': 'Software Quality Assurance Engineer',
      'description': 'Roadmap from QA fundamentals to enterprise-ready QA engineering',
      'totalSteps': 7,
      'phases': [
        _fullStackPhase(
          id: 'phase_1',
          title: 'Foundations (0-1 Month)',
          goal: 'Understand QA role and software basics',
          topics: [
            _fullStackTopic(
              id: 'qa_foundations',
              title: 'SDLC, STLC, Agile QA, Testing Types',
              estimatedTime: '3-4 weeks',
              details:
                  'QA in Agile/Scrum, manual vs automation, functional/non-functional, web/app and client-server basics.',
              resources: [
                _resource('ISTQB Foundation Overview', 'article', 'https://www.istqb.org/certifications/certified-tester-foundation-level'),
                _resource('Atlassian Agile Testing Guide', 'article', 'https://www.atlassian.com/agile/software-development/testing'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_2',
          title: 'Manual Testing (1-3 Months)',
          goal: 'Become strong in core testing concepts',
          topics: [
            _fullStackTopic(
              id: 'manual_testing_core',
              title: 'Test Design, Bug Lifecycle, Black-box Techniques',
              estimatedTime: '5-6 weeks',
              details:
                  'Test cases/scenarios/plans, severity vs priority, BVA/EP, smoke/sanity/regression/retesting.',
              resources: [
                _resource('Guru99 Testing Tutorials', 'article', 'https://www.guru99.com/software-testing.html'),
                _resource('Jira Software QA Guide', 'article', 'https://www.atlassian.com/software/jira/guides'),
                _resource('Bugzilla Docs', 'article', 'https://bugzilla.readthedocs.io/'),
              ],
              checkpoints: [
                _checkpoint('Manual Test Plan + Test Case Suite'),
                _checkpoint('Defect Report with Severity/Priority Matrix'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_3',
          title: 'Programming Basics (2-4 Months)',
          goal: 'Prepare for automation',
          topics: [
            _fullStackTopic(
              id: 'qa_programming_basics',
              title: 'Java/Python/JS Core + OOP + Exceptions',
              estimatedTime: '4 weeks',
              details: 'Language fundamentals, collections/lists, and script structure for test automation.',
              resources: [
                _resource('Python Tutorial', 'article', 'https://docs.python.org/3/tutorial/'),
                _resource('Java Tutorials', 'article', 'https://docs.oracle.com/javase/tutorial/'),
                _resource('JavaScript Guide', 'article', 'https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_4',
          title: 'Automation Testing (4-6 Months)',
          goal: 'Become an Automation QA Engineer',
          topics: [
            _fullStackTopic(
              id: 'web_automation_frameworks',
              title: 'Selenium + Test Frameworks + POM',
              estimatedTime: '4 weeks',
              details:
                  'WebDriver, locators (XPath/CSS), TestNG/PyTest/JUnit, Page Object Model and framework design.',
              resources: [
                _resource('Selenium Docs', 'article', 'https://www.selenium.dev/documentation/'),
                _resource('PyTest Docs', 'article', 'https://docs.pytest.org/'),
                _resource('TestNG Docs', 'article', 'https://testng.org/doc/'),
              ],
            ),
            _fullStackTopic(
              id: 'api_testing_qa',
              title: 'API Testing with Postman/Swagger',
              estimatedTime: '2 weeks',
              details: 'REST API basics, HTTP methods/status codes, request validation and automation.',
              resources: [
                _resource('Postman Learning Center', 'article', 'https://learning.postman.com/'),
                _resource('Swagger OpenAPI Docs', 'article', 'https://swagger.io/resources/open-api/'),
              ],
              checkpoints: [
                _checkpoint('Automation Framework on GitHub'),
                _checkpoint('API Testing Project'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_5',
          title: 'Advanced Testing Skills (6-9 Months)',
          goal: 'Stand out as a skilled QA',
          topics: [
            _fullStackTopic(
              id: 'perf_security_db_mobile_testing',
              title: 'Performance, Security Basics, DB, Mobile Testing',
              estimatedTime: '6-8 weeks',
              details:
                  'JMeter load/stress tests, SQL-based DB validation, Appium mobile testing, security test awareness.',
              resources: [
                _resource('Apache JMeter Docs', 'article', 'https://jmeter.apache.org/usermanual/index.html'),
                _resource('Appium Docs', 'article', 'https://appium.io/docs/en/latest/'),
                _resource('OWASP Testing Guide', 'article', 'https://owasp.org/www-project-web-security-testing-guide/'),
              ],
              checkpoints: [
                _checkpoint('Performance Testing Report'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_6',
          title: 'DevOps and CI/CD (9-12 Months)',
          goal: 'Industry-level QA skills',
          topics: [
            _fullStackTopic(
              id: 'qa_devops_ci',
              title: 'Git, Jenkins, Docker, Cloud Basics',
              estimatedTime: '4 weeks',
              details: 'Integrate tests into CI/CD, understand containers and cloud test environments.',
              resources: [
                _resource('Git Docs', 'article', 'https://git-scm.com/doc'),
                _resource('Jenkins Docs', 'article', 'https://www.jenkins.io/doc/'),
                _resource('Docker Docs', 'article', 'https://docs.docker.com/'),
              ],
            ),
          ],
        ),
        _fullStackPhase(
          id: 'phase_7',
          title: 'Projects and Certification',
          goal: 'Get hired',
          topics: [
            _fullStackTopic(
              id: 'qa_project_portfolio',
              title: 'Portfolio Projects + Certification Prep',
              estimatedTime: '4-6 weeks',
              details:
                  'Test a live site (manual+automation), API testing project, performance report, automation framework.',
              resources: [
                _resource('ISTQB Certification Path', 'article', 'https://www.istqb.org/certifications'),
              ],
              checkpoints: [
                _checkpoint('Live Website Test Project (Manual + Automation)'),
                _checkpoint('API Testing Project (End-to-End)'),
                _checkpoint('Performance Testing Report (Detailed)'),
                _checkpoint('Automation Framework GitHub Repository'),
              ],
            ),
          ],
        ),
      ],
      'recommendedStack': {
        'manual': ['Jira', 'Bugzilla'],
        'automation': ['Selenium', 'PyTest/TestNG/JUnit'],
        'api': ['Postman', 'Swagger'],
        'advanced': ['JMeter', 'Appium', 'SQL'],
        'devops': ['Git', 'Jenkins', 'Docker'],
      },
    };
  }

  Map<String, dynamic> _fullStackPhase({
    required String id,
    required String title,
    required String goal,
    required List<Map<String, dynamic>> topics,
  }) {
    return {
      'id': id,
      'title': title,
      'description': goal,
      'topics': topics,
    };
  }

  Map<String, dynamic> _fullStackTopic({
    required String id,
    required String title,
    required String estimatedTime,
    required String details,
    required List<Map<String, dynamic>> resources,
    List<Map<String, dynamic>> checkpoints = const [],
    String type = 'core',
  }) {
    return {
      'id': id,
      'title': title,
      'description': details,
      'type': type,
      'estimatedTime': estimatedTime,
      'resources': resources,
      'checkpoints': checkpoints,
    };
  }

  Map<String, dynamic> _resource(String title, String type, String url) {
    return {
      'title': title,
      'type': type,
      'url': url,
      'isFree': true,
    };
  }

  Map<String, dynamic> _checkpoint(String title) {
    return {
      'id': title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      'title': title,
      'description': 'Complete this hands-on milestone and add it to your portfolio.',
      'type': 'project',
    };
  }

  Map<String, dynamic> _getWebDevelopmentRoadmap() {
    return {
      'title': widget.careerPath,
      'description': 'Step by step guide to becoming a modern ${widget.careerPath.toLowerCase()} in 2026',
      'totalSteps': 37,
      'phases': [
        {
          'id': 'phase_1',
          'title': 'Frontend Fundamentals',
          'description': 'Master the basics of web development',
          'topics': [
            {
              'id': 'html',
              'title': 'HTML',
              'description': 'HTML stands for HyperText Markup Language. It is used on the frontend and gives the structure to the webpage which you can style using CSS and make interactive using JavaScript.',
              'type': 'core',
              'estimatedTime': '1-2 weeks',
              'resources': [
                {
                  'title': 'Visit the Dedicated HTML Roadmap',
                  'type': 'roadmap',
                  'url': 'https://roadmap.sh/html',
                  'isFree': true,
                },
                {
                  'title': 'HTML Full Course for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=kUMe1FH4CHE',
                  'isFree': true,
                },
                {
                  'title': 'W3Schools HTML Tutorial',
                  'type': 'article',
                  'url': 'https://www.w3schools.com/html/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'html_checkpoint_1',
                  'title': 'Checkpoint - Static Webpages',
                  'description': 'Create a simple static webpage with proper HTML structure, semantic tags, and accessibility features',
                  'type': 'project',
                }
              ]
            },
            {
              'id': 'css',
              'title': 'CSS',
              'description': 'CSS or Cascading Style Sheets is the language used to style the HTML elements. You can use it to add colors, fonts, layouts, and animations to your websites.',
              'type': 'core',
              'estimatedTime': '2-3 weeks',
              'resources': [
                {
                  'title': 'Visit the Dedicated CSS Roadmap',
                  'type': 'roadmap',
                  'url': 'https://roadmap.sh/css',
                  'isFree': true,
                },
                {
                  'title': 'CSS Full Course for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=1Rs2ND1ryYc',
                  'isFree': true,
                },
                {
                  'title': 'CSS Tutorial - W3Schools',
                  'type': 'article',
                  'url': 'https://www.w3schools.com/css/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'css_checkpoint_1',
                  'title': 'Checkpoint - Styled Portfolio',
                  'description': 'Build a styled personal portfolio website with responsive design using CSS Grid and Flexbox',
                  'type': 'project',
                }
              ]
            },
            {
              'id': 'javascript',
              'title': 'JavaScript',
              'description': 'JavaScript allows you to add interactivity to your webpages. You can use it to create dynamic content, control multimedia, animate images, and much more.',
              'type': 'core',
              'estimatedTime': '4-6 weeks',
              'resources': [
                {
                  'title': 'Visit the Dedicated JavaScript Roadmap',
                  'type': 'roadmap',
                  'url': 'https://roadmap.sh/javascript',
                  'isFree': true,
                },
                {
                  'title': 'JavaScript Tutorial for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=W6NZfCO5SIk',
                  'isFree': true,
                },
                {
                  'title': 'JavaScript.info - Modern JavaScript Tutorial',
                  'type': 'article',
                  'url': 'https://javascript.info/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'js_checkpoint_1',
                  'title': 'Checkpoint - Interactivity',
                  'description': 'Add interactive features to your website like form validation, dynamic content loading, and animations',
                  'type': 'project',
                }
              ]
            },
          ]
        },
        {
          'id': 'phase_2',
          'title': 'Version Control & Collaboration',
          'description': 'Learn to manage code and collaborate with others',
          'topics': [
            {
              'id': 'git',
              'title': 'Git',
              'description': 'Git is a version control system that lets you manage and keep track of your source code history.',
              'type': 'core',
              'estimatedTime': '1 week',
              'resources': [
                {
                  'title': 'Git Documentation',
                  'type': 'article',
                  'url': 'https://git-scm.com/doc',
                  'isFree': true,
                },
                {
                  'title': 'Git Tutorial for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=8JJ101D3knE',
                  'isFree': true,
                },
              ],
            },
            {
              'id': 'github',
              'title': 'GitHub',
              'description': 'GitHub is a web-based platform for version control and collaboration. It lets you and others work together on projects from anywhere.',
              'type': 'core',
              'estimatedTime': '1 week',
              'resources': [
                {
                  'title': 'GitHub Documentation',
                  'type': 'article',
                  'url': 'https://docs.github.com',
                  'isFree': true,
                },
                {
                  'title': 'GitHub Tutorial for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=RGOj5yH7evk',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'github_checkpoint_1',
                  'title': 'Checkpoint - Collaborative Work',
                  'description': 'Create a GitHub repository, make commits, create branches, and submit a pull request',
                  'type': 'project',
                }
              ]
            },
          ]
        },
        {
          'id': 'phase_3',
          'title': 'Frontend Frameworks',
          'description': 'Learn modern frontend development with React',
          'topics': [
            {
              'id': 'react',
              'title': 'React',
              'description': 'React is a JavaScript library for building user interfaces. It allows you to create reusable UI components.',
              'type': 'core',
              'estimatedTime': '6-8 weeks',
              'resources': [
                {
                  'title': 'Official React Documentation',
                  'type': 'article',
                  'url': 'https://react.dev',
                  'isFree': true,
                },
                {
                  'title': 'React Course for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=bMknfKXIFA8',
                  'isFree': true,
                },
                {
                  'title': 'React Tutorial - W3Schools',
                  'type': 'article',
                  'url': 'https://www.w3schools.com/react/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'react_checkpoint_1',
                  'title': 'Checkpoint - Frontend Apps',
                  'description': 'Build a React application with multiple components, state management, and API integration',
                  'type': 'project',
                }
              ]
            },
            {
              'id': 'tailwind',
              'title': 'Tailwind CSS',
              'description': 'A utility-first CSS framework for rapidly building custom user interfaces.',
              'type': 'optional',
              'estimatedTime': '1-2 weeks',
              'resources': [
                {
                  'title': 'Tailwind CSS Documentation',
                  'type': 'article',
                  'url': 'https://tailwindcss.com/docs',
                  'isFree': true,
                },
                {
                  'title': 'Tailwind CSS Tutorial',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=UBOj6rqRUME',
                  'isFree': true,
                },
              ],
            },
          ]
        },
        {
          'id': 'phase_4',
          'title': 'Backend Development',
          'description': 'Start building server-side applications',
          'topics': [
            {
              'id': 'nodejs',
              'title': 'Node.js',
              'description': 'Node.js is a JavaScript runtime built on Chrome\'s V8 JavaScript engine. It allows you to run JavaScript on the server.',
              'type': 'core',
              'estimatedTime': '4-6 weeks',
              'resources': [
                {
                  'title': 'Node.js Documentation',
                  'type': 'article',
                  'url': 'https://nodejs.org/en/docs/',
                  'isFree': true,
                },
                {
                  'title': 'Node.js Tutorial for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=TlB_eWDSMt4',
                  'isFree': true,
                },
                {
                  'title': 'Node.js Tutorial - W3Schools',
                  'type': 'article',
                  'url': 'https://www.w3schools.com/nodejs/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'nodejs_checkpoint_1',
                  'title': 'Checkpoint - CLI Apps',
                  'description': 'Build a command-line application with Node.js that reads files and processes data',
                  'type': 'project',
                }
              ]
            },
            {
              'id': 'databases',
              'title': 'Databases',
              'description': 'Learn to work with databases for data persistence. Start with SQL databases like PostgreSQL or NoSQL like MongoDB.',
              'type': 'core',
              'estimatedTime': '3-4 weeks',
              'resources': [
                {
                  'title': 'PostgreSQL Tutorial',
                  'type': 'article',
                  'url': 'https://www.postgresqltutorial.com/',
                  'isFree': true,
                },
                {
                  'title': 'MongoDB Tutorial',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=c2M-rlkkT5o',
                  'isFree': true,
                },
                {
                  'title': 'SQL Tutorial - W3Schools',
                  'type': 'article',
                  'url': 'https://www.w3schools.com/sql/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'db_checkpoint_1',
                  'title': 'Checkpoint - Simple CRUD Apps',
                  'description': 'Build a full-stack application with database operations (Create, Read, Update, Delete)',
                  'type': 'project',
                }
              ]
            },
          ]
        },
      ]
    };
  }

  Map<String, dynamic> _getDataScienceRoadmap() {
    return {
      'title': widget.careerPath,
      'description': 'Comprehensive guide to becoming a ${widget.careerPath.toLowerCase()}',
      'totalSteps': 25,
      'phases': [
        {
          'id': 'phase_1',
          'title': 'Programming Fundamentals',
          'description': 'Master Python for data science',
          'topics': [
            {
              'id': 'python',
              'title': 'Python Programming',
              'description': 'Learn Python, the most popular language for data science and machine learning.',
              'type': 'core',
              'estimatedTime': '4-6 weeks',
              'resources': [
                {
                  'title': 'Python Tutorial',
                  'type': 'article',
                  'url': 'https://www.python.org/about/gettingstarted/',
                  'isFree': true,
                },
                {
                  'title': 'Python for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=rfscVS0vtbw',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'python_checkpoint_1',
                  'title': 'Checkpoint - Python Projects',
                  'description': 'Build several Python projects to demonstrate your understanding',
                  'type': 'project',
                }
              ]
            },
          ]
        },
        {
          'id': 'phase_2',
          'title': 'Data Analysis',
          'description': 'Learn to work with data',
          'topics': [
            {
              'id': 'pandas',
              'title': 'Pandas & NumPy',
              'description': 'Data manipulation and analysis libraries for Python.',
              'type': 'core',
              'estimatedTime': '2-3 weeks',
              'resources': [
                {
                  'title': 'Pandas Documentation',
                  'type': 'article',
                  'url': 'https://pandas.pydata.org/docs/',
                  'isFree': true,
                },
                {
                  'title': 'Pandas Tutorial',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=vmEHCJofslg',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'pandas_checkpoint_1',
                  'title': 'Checkpoint - Data Analysis Project',
                  'description': 'Analyze a real dataset and create visualizations',
                  'type': 'project',
                }
              ]
            },
          ]
        },
      ]
    };
  }

  Map<String, dynamic> _getMobileDevelopmentRoadmap() {
    return {
      'title': widget.careerPath,
      'description': 'Path to becoming a mobile app developer',
      'totalSteps': 30,
      'phases': [
        {
          'id': 'phase_1',
          'title': 'Mobile Development Basics',
          'description': 'Get started with mobile development',
          'topics': [
            {
              'id': 'flutter',
              'title': 'Flutter',
              'description': 'Build beautiful, natively compiled applications for mobile, web, and desktop from a single codebase.',
              'type': 'core',
              'estimatedTime': '6-8 weeks',
              'resources': [
                {
                  'title': 'Flutter Documentation',
                  'type': 'article',
                  'url': 'https://flutter.dev/docs',
                  'isFree': true,
                },
                {
                  'title': 'Flutter Tutorial for Beginners',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=1ukSR1GRtMU',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'flutter_checkpoint_1',
                  'title': 'Checkpoint - Mobile App',
                  'description': 'Build a complete mobile application with Flutter',
                  'type': 'project',
                }
              ]
            },
          ]
        },
      ]
    };
  }

  Map<String, dynamic> _getGenericSoftwareRoadmap() {
    return {
      'title': widget.careerPath,
      'description': 'Comprehensive software development roadmap',
      'totalSteps': 35,
      'phases': [
        {
          'id': 'phase_1',
          'title': 'Programming Fundamentals',
          'description': 'Learn the basics of programming',
          'topics': [
            {
              'id': 'programming_basics',
              'title': 'Programming Basics',
              'description': 'Understand core programming concepts like variables, loops, functions, and data structures.',
              'type': 'core',
              'estimatedTime': '4-6 weeks',
              'resources': [
                {
                  'title': 'CS50 - Introduction to Computer Science',
                  'type': 'video',
                  'url': 'https://www.youtube.com/watch?v=8mAITcNt710',
                  'isFree': true,
                },
                {
                  'title': 'FreeCodeCamp',
                  'type': 'article',
                  'url': 'https://www.freecodecamp.org/',
                  'isFree': true,
                },
              ],
              'checkpoints': [
                {
                  'id': 'programming_checkpoint_1',
                  'title': 'Checkpoint - First Programs',
                  'description': 'Build several small programs to demonstrate understanding',
                  'type': 'project',
                }
              ]
            },
          ]
        },
      ]
    };
  }

  void _loadProgressData(Map<String, dynamic> roadmap) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ LOAD PROGRESS FROM FIREBASE (Real-time stream)
    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('roadmap_progress')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase())
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists && mounted) {
        setState(() {
          progressData = snapshot.data() ?? {};
        });
        debugPrint("✅ Progress data loaded from Firebase");
      }
    });
  }

  Future<void> _toggleTopicCompletion(String topicId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final currentStatus = progressData['topics']?[topicId]?['completed'] ?? false;
    
    // ✅ SAVE TOPIC COMPLETION TO FIREBASE
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('roadmap_progress')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase())
        .set({
      'topics': {
        topicId: {
          'completed': !currentStatus,
          'completedAt': FieldValue.serverTimestamp(),
        }
      }
    }, SetOptions(merge: true));

    debugPrint("✅ Topic completion saved to Firebase: $topicId");
  }

  Future<void> _markResourceOpened(String topicId, String resourceTitle) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // ✅ SAVE RESOURCE OPENED STATUS TO FIREBASE
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('roadmap_progress')
        .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase())
        .set({
      'topics': {
        topicId: {
          'resources': {
            resourceTitle: {
              'opened': true,
              'openedAt': FieldValue.serverTimestamp(),
            }
          }
        }
      }
    }, SetOptions(merge: true));

    debugPrint("✅ Resource opened status saved to Firebase: $resourceTitle");
  }

  Future<void> _submitProject(String checkpointId, String githubUrl) async {
    if (githubUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a GitHub URL')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Verify it's a valid GitHub URL
      if (!githubUrl.contains('github.com')) {
        throw Exception('Please enter a valid GitHub URL');
      }

      // ✅ SAVE PROJECT SUBMISSION TO FIREBASE
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('roadmap_progress')
          .doc(widget.careerPath.replaceAll(' ', '_').toLowerCase())
          .set({
        'checkpoints': {
          checkpointId: {
            'githubUrl': githubUrl,
            'submittedAt': FieldValue.serverTimestamp(),
            'status': 'submitted',
          }
        }
      }, SetOptions(merge: true));

      debugPrint("✅ Project submission saved to Firebase: $checkpointId");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Clear the text field
      projectControllers[checkpointId]?.clear();

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  int _calculateOverallProgress() {
    if (roadmapData == null) return 0;
    
    int totalTopics = 0;
    int completedTopics = 0;

    final phases = roadmapData!['phases'] as List?;
    if (phases == null) return 0;

    for (var phase in phases) {
      final topics = phase['topics'] as List?;
      if (topics != null) {
        totalTopics += topics.length;
        for (var topic in topics) {
          final topicId = topic['id'];
          if (progressData['topics']?[topicId]?['completed'] == true) {
            completedTopics++;
          }
        }
      }
    }

    if (totalTopics == 0) return 0;
    return ((completedTopics / totalTopics) * 100).round();
  }

  void _navigateToPlanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SmartPlannerScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F1E),
      body: isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.blue),
                  SizedBox(height: 16),
                  Text(
                    "Generating your personalized roadmap...",
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "AI is creating a step-by-step learning path tailored to your profile",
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
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            errorMessage = null;
                            isLoading = true;
                          });
                          _loadOrGenerateRoadmap();
                        },
                        child: const Text("Try Again"),
                      ),
                    ],
                  ),
                )
              : _buildRoadmapContent(),
      floatingActionButton: roadmapData != null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  onPressed: _navigateToPlanner,
                  backgroundColor: Colors.green,
                  heroTag: 'planner',
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Open Planner'),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  onPressed: () {
                    setState(() {
                      isLoading = true;
                    });
                    _loadOrGenerateRoadmap();
                  },
                  backgroundColor: Colors.blue,
                  heroTag: 'refresh',
                  child: const Icon(Icons.refresh),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildRoadmapContent() {
    final progress = _calculateOverallProgress();
    final totalSteps = roadmapData?['totalSteps'] ?? 0;
    final completedSteps = (totalSteps * progress / 100).round();

    return Column(
      children: [
        // Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roadmapData?['title'] ?? widget.careerPath,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          roadmapData?['description'] ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.rocket_launch,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Progress indicator
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "$progress% COMPLETED",
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          "$completedSteps of $totalSteps Done",
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress / 100,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Roadmap content
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: (roadmapData?['phases'] as List?)?.length ?? 0,
            itemBuilder: (context, phaseIndex) {
              final phase = (roadmapData!['phases'] as List)[phaseIndex];
              return _buildPhaseCard(phase, phaseIndex);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPhaseCard(Map<String, dynamic> phase, int phaseIndex) {
    final phaseId = phase['id'];
    final isExpanded = expandedModules[phaseId] ?? (phaseIndex == 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                expandedModules[phaseId] = !isExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        "${phaseIndex + 1}",
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          phase['title'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          phase['description'] ?? '',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: (phase['topics'] as List?)?.map<Widget>((topic) {
                  return _buildTopicCard(topic);
                }).toList() ?? [],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopicCard(Map<String, dynamic> topic) {
    final topicId = topic['id'];
    final isCompleted = progressData['topics']?[topicId]?['completed'] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted ? Colors.green : Colors.white.withOpacity(0.1),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Completion checkbox
                InkWell(
                  onTap: () => _toggleTopicCompletion(topicId),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isCompleted ? Colors.green : Colors.transparent,
                      border: Border.all(
                        color: isCompleted ? Colors.green : Colors.white30,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic['title'] ?? '',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          decoration: isCompleted ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        topic['description'] ?? '',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 14,
                        ),
                      ),
                      if (topic['estimatedTime'] != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "⏱️ ${topic['estimatedTime']}",
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Resources
          if (topic['resources'] != null && (topic['resources'] as List).isNotEmpty) ...[
            const Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.school, color: Colors.green, size: 20),
                      SizedBox(width: 8),
                      Text(
                        "Free Resources",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...(topic['resources'] as List).map<Widget>((resource) {
                    return _buildResourceLink(topicId, resource);
                  }).toList(),
                ],
              ),
            ),
          ],

          // Checkpoints/Projects
          if (topic['checkpoints'] != null && (topic['checkpoints'] as List).isNotEmpty) ...[
            const Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: (topic['checkpoints'] as List).map<Widget>((checkpoint) {
                  return _buildCheckpoint(checkpoint);
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResourceLink(String topicId, Map<String, dynamic> resource) {
    final resourceTitle = resource['title'] ?? '';
    final isOpened = progressData['topics']?[topicId]?['resources']?[resourceTitle]?['opened'] ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () async {
          final url = resource['url'];
          if (url != null) {
            await _markResourceOpened(topicId, resourceTitle);
            final uri = Uri.parse(url);
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isOpened 
                ? Colors.green.withOpacity(0.1)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isOpened ? Colors.green : Colors.white.withOpacity(0.1),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getResourceTypeColor(resource['type']),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getResourceTypeLabel(resource['type']),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  resourceTitle,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    decoration: isOpened ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (isOpened)
                const Icon(Icons.check_circle, color: Colors.green, size: 20)
              else
                const Icon(Icons.open_in_new, color: Colors.blue, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Color _getResourceTypeColor(String? type) {
    switch (type) {
      case 'roadmap':
        return Colors.purple;
      case 'video':
        return Colors.red;
      case 'article':
        return Colors.blue;
      case 'course':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getResourceTypeLabel(String? type) {
    switch (type) {
      case 'roadmap':
        return 'Roadmap';
      case 'video':
        return 'Video';
      case 'article':
        return 'Article';
      case 'course':
        return 'Course';
      default:
        return 'Link';
    }
  }

  Widget _buildCheckpoint(Map<String, dynamic> checkpoint) {
    final checkpointId = checkpoint['id'];
    final checkpointStatus = progressData['checkpoints']?[checkpointId]?['status'];
    final githubUrl = progressData['checkpoints']?[checkpointId]?['githubUrl'];

    // Create controller if it doesn't exist
    if (!projectControllers.containsKey(checkpointId)) {
      projectControllers[checkpointId] = TextEditingController();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: checkpointStatus == 'submitted'
            ? Colors.green.withOpacity(0.1)
            : Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: checkpointStatus == 'submitted' ? Colors.green : Colors.orange,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                checkpointStatus == 'submitted' ? Icons.check_circle : Icons.assignment,
                color: checkpointStatus == 'submitted' ? Colors.green : Colors.orange,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      checkpoint['title'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      checkpoint['description'] ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (checkpointStatus != 'submitted') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: projectControllers[checkpointId],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Paste GitHub repository URL',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      prefixIcon: const Icon(Icons.link, color: Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    _submitProject(checkpointId, projectControllers[checkpointId]!.text);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Submit',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Project Submitted',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () async {
                            if (githubUrl != null) {
                              final uri = Uri.parse(githubUrl);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            }
                          },
                          child: Text(
                            githubUrl ?? '',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
