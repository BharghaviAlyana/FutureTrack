import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/database_service.dart';
import '../services/roadmap_planner_service.dart';
import 'career_path_screen.dart';

class RoadmapScreen extends StatefulWidget {
  final String selectedCareer;
  final String resumeLink;
  final Map<String, dynamic>? userProfile;
  final Map<String, dynamic>? careerDetails;

  const RoadmapScreen({
    Key? key,
    required this.selectedCareer,
    required this.resumeLink,
    this.userProfile,
    this.careerDetails,
  }) : super(key: key);

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  List<Map<String, dynamic>> roadmapSteps = [];
  bool isLoading = true;
  Set<int> completedSteps = {}; // Track completed steps
  Set<int> expandedSteps = {}; // Track which steps are expanded to show resources
  Set<int> verifiedProjects = {}; // Track verified projects
  Map<int, String> submittedLinks = {}; // Store submitted GitHub links
  Map<int, int> projectRatings = {}; // Store project ratings (1-5 stars)
  Map<int, Set<String>> viewedResources = {}; // Track viewed resources for each step
  int currentStreak = 0;
  int totalStars = 0;
  int unlockedSteps = 1; // Only first step is unlocked initially
  
  // Planner integration - lazy initialization
  RoadmapPlannerService? _plannerService;

  @override
  void initState() {
    super.initState();
    _generateRoadmap();
  }

  Future<void> _loadProgress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final careerKey = widget.selectedCareer.toLowerCase().replaceAll(' ', '_');
      final progressRef = DatabaseService.instance.ref('user_progress/$userId/$careerKey');
      
      final snapshot = await progressRef.get();
      
      if (snapshot.exists && snapshot.value != null) {
        final progressData = Map<String, dynamic>.from(
          (snapshot.value as Map).cast<String, dynamic>()
        );
        
        setState(() {
          // Load completed steps
          if (progressData['completedSteps'] is List) {
            completedSteps = Set<int>.from(
              (progressData['completedSteps'] as List).cast<int>()
            );
          }
          
          // Load submitted links
          if (progressData['submittedLinks'] is Map) {
            submittedLinks = Map<int, String>.from(
              (progressData['submittedLinks'] as Map).cast<int, String>()
            );
          }
          
          // Load project ratings
          if (progressData['projectRatings'] is Map) {
            projectRatings = Map<int, int>.from(
              (progressData['projectRatings'] as Map).cast<int, int>()
            );
          }
          
          // Load verified projects
          if (progressData['verifiedProjects'] is List) {
            verifiedProjects = Set<int>.from(
              (progressData['verifiedProjects'] as List).cast<int>()
            );
          }
          
          // Load viewed resources
          if (progressData['viewedResources'] is Map) {
            viewedResources = Map<int, Set<String>>.from(
              (progressData['viewedResources'] as Map).map((key, value) =>
                MapEntry(int.parse(key.toString()), Set<String>.from(value as List))
              )
            );
          }
          
          // Load stats
          currentStreak = progressData['currentStreak'] ?? 0;
          totalStars = progressData['totalStars'] ?? 0;
          unlockedSteps = progressData['unlockedSteps'] ?? 1;
        });
        
        print('✅ Loaded user progress for ${widget.selectedCareer}');
        print('🎯 Completed steps: ${completedSteps.length}');
        print('📝 Submitted links: ${submittedLinks.length}');
      } else {
        print('📝 No existing progress found for ${widget.selectedCareer}');
      }
    } catch (e) {
      print('❌ Error loading progress: $e');
    }
  }

  Future<void> _saveProgress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userId = user.uid;
      final careerKey = widget.selectedCareer.toLowerCase().replaceAll(' ', '_');
      final progressRef = DatabaseService.instance.ref('user_progress/$userId/$careerKey');
      
      final progressData = {
        'completedSteps': completedSteps.toList(),
        'submittedLinks': submittedLinks,
        'projectRatings': projectRatings,
        'verifiedProjects': verifiedProjects.toList(),
        'viewedResources': viewedResources.map((key, value) =>
          MapEntry(key.toString(), value.toList())
        ),
        'currentStreak': currentStreak,
        'totalStars': totalStars,
        'unlockedSteps': unlockedSteps,
        'lastUpdated': DateTime.now().millisecondsSinceEpoch,
        'career': widget.selectedCareer,
      };
      
      await progressRef.set(progressData);
      print('✅ Saved user progress for ${widget.selectedCareer}');
    } catch (e) {
      print('❌ Error saving progress: $e');
    }
  }

  void _toggleStepCompletion(int stepIndex) {
    // Only allow completion if project has been submitted (for steps that require projects)
    if (!_isStepFullyComplete(stepIndex) && !completedSteps.contains(stepIndex)) {
      // Show message that project needs to be submitted first
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please view all resources and submit your project first!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() {
      if (completedSteps.contains(stepIndex)) {
        completedSteps.remove(stepIndex);
        // Recalculate unlocked steps when uncompleting
        unlockedSteps = completedSteps.isEmpty ? 1 : completedSteps.length + 1;
      } else {
        completedSteps.add(stepIndex);
        // Unlock next step when completing current step
        if (stepIndex + 1 >= unlockedSteps) {
          unlockedSteps = stepIndex + 2; // Unlock next step
        }
      }
    });
    
    // Save progress to Firebase
    _saveProgress();
    
    // Sync progress to planner
    _syncProgressToPlanner();
  }

  void _toggleStepExpansion(int stepIndex) {
    setState(() {
      if (expandedSteps.contains(stepIndex)) {
        expandedSteps.remove(stepIndex);
      } else {
        expandedSteps.add(stepIndex);
      }
    });
  }

  bool _canAccessStep(int stepIndex) {
    return stepIndex < unlockedSteps; // Use persisted unlocked steps count
  }

  void _markResourceAsViewed(int stepIndex, String resourceUrl) {
    setState(() {
      if (!viewedResources.containsKey(stepIndex)) {
        viewedResources[stepIndex] = {};
      }
      viewedResources[stepIndex]!.add(resourceUrl);
    });
    _saveProgress();
  }

  bool _canSubmitProject(int stepIndex) {
    // Check if step has resources that need to be viewed
    if (roadmapSteps.isEmpty || stepIndex >= roadmapSteps.length) return false;
    
    final step = roadmapSteps[stepIndex];
    final resources = step['resources'] as List<dynamic>?;
    
    if (resources == null || resources.isEmpty) {
      // No resources required, can submit immediately if step is accessible
      return _canAccessStep(stepIndex);
    }
    
    // Check if all resources have been viewed
    final viewedForStep = viewedResources[stepIndex] ?? {};
    final requiredResourceCount = resources.length;
    
    return _canAccessStep(stepIndex) && viewedForStep.length >= requiredResourceCount;
  }

  bool _isStepFullyComplete(int stepIndex) {
    return _canSubmitProject(stepIndex) && submittedLinks.containsKey(stepIndex);
  }

  void _submitProjectLink(int stepIndex, String link) {
    setState(() {
      submittedLinks[stepIndex] = link;
    });
    
    // Save progress to Firebase
    _saveProgress();
    
    // Show verification dialog
    _showVerificationDialog(stepIndex, link);
  }

  void _showVerificationDialog(int stepIndex, String link) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(
                'Project Submitted! 🎉',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Great work! Your project has been submitted for review.',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Project Link:', 
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    )
                  ),
                  SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Text(
                      link,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blue[800],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Rate your learning experience:', 
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    )
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: List.generate(5, (index) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            projectRatings[stepIndex] = index + 1;
                          });
                          setDialogState(() {
                            // Update dialog state as well
                          });
                          // Save progress when rating changes
                          _saveProgress();
                        },
                        child: Icon(
                          index < (projectRatings[stepIndex] ?? 0) ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 28,
                        ),
                      );
                    }),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Current rating: ${projectRatings[stepIndex] ?? 0}/5 stars',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    'Close',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _verifyProject(stepIndex);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[600],
                    foregroundColor: Colors.white,
                  ),
                  child: Text('Submit Rating'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _verifyProject(int stepIndex) {
    setState(() {
      verifiedProjects.add(stepIndex);
      int rating = projectRatings[stepIndex] ?? 3;
      totalStars += rating;
      
      // Update streak
      if (completedSteps.contains(stepIndex)) {
        currentStreak++;
      }
      
      // Unlock next step
      if (stepIndex + 1 < roadmapSteps.length) {
        unlockedSteps = stepIndex + 2;
      }
    });
    
    // Save progress when project is verified
    _saveProgress();
    
    // Sync progress to planner
    _syncProgressToPlanner();
    
    // Show success message
    _showSuccessMessage(stepIndex);
  }

  void _showSuccessMessage(int stepIndex) {
    int rating = projectRatings[stepIndex] ?? 3;
    String message = '';
    
    if (rating >= 4) {
      message = '🌟 Excellent work! You\'ve earned $rating stars!';
    } else if (rating >= 3) {
      message = '⭐ Good job! You\'ve earned $rating stars!';
    } else {
      message = '💪 Keep practicing! You\'ve earned $rating stars!';
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.celebration, color: Colors.white),
            SizedBox(width: 8),
            Expanded(child: Text(message)),
            Text('🔥 Streak: $currentStreak', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showProjectDialog(int stepIndex) {
    TextEditingController linkController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(
            'Submit Project 🚀',
            style: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Submit your GitHub repository or project link for verification:',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 16),
              TextField(
                controller: linkController,
                style: TextStyle(color: Colors.black87),
                decoration: InputDecoration(
                  labelText: 'GitHub/Project Link',
                  labelStyle: TextStyle(color: Colors.blue[700]),
                  hintText: 'https://github.com/username/project',
                  hintStyle: TextStyle(color: Colors.grey[600]),
                  prefixIcon: Icon(Icons.link, color: Colors.blue[700]),
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.blue[700]!),
                  ),
                ),
                keyboardType: TextInputType.url,
              ),
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📝 Project Requirements:', 
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        fontSize: 14,
                      )
                    ),
                    SizedBox(height: 8),
                    ...roadmapSteps[stepIndex]['project']['requirements'].map<Widget>((req) =>
                      Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          '• $req', 
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                            height: 1.4,
                          )
                        ),
                      )
                    ).toList(),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.grey[700]),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (linkController.text.isNotEmpty) {
                  Navigator.of(context).pop();
                  _submitProjectLink(stepIndex, linkController.text);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
              ),
              child: Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _generateRoadmap() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Get current user
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('No authenticated user found');
        setState(() => isLoading = false);
        return;
      }

      final userId = user.uid;
      final roadmapRef = DatabaseService.instance.roadmaps(userId);
      
      // Create a unique key for this career roadmap
      final careerKey = widget.selectedCareer.toLowerCase().replaceAll(' ', '_');
      final careerRoadmapRef = roadmapRef.child(careerKey);
      
      // Check if roadmap already exists
      final snapshot = await careerRoadmapRef.get();
      
      if (snapshot.exists && snapshot.value != null) {
        // Load existing roadmap from Firebase
        final snapshotValue = snapshot.value;
        if (snapshotValue is Map) {
          final roadmapData = Map<String, dynamic>.from(snapshotValue.cast<String, dynamic>());
          final stepsData = roadmapData['steps'];
          
          if (stepsData is List) {
            setState(() {
              roadmapSteps = stepsData.map((step) {
                if (step is Map) {
                  return Map<String, dynamic>.from(step.cast<String, dynamic>());
                }
                return <String, dynamic>{};
              }).toList();
              isLoading = false;
            });
            
            // Load user progress after roadmap is loaded
            await _loadProgress();
            
            // Sync roadmap to planner
            await _syncToPlanner();
          }
        }
        
        print('Loaded existing roadmap for ${widget.selectedCareer} from Firebase');
      } else {
        // Generate new roadmap and save to Firebase
        print('Generating new roadmap for ${widget.selectedCareer}');
        await Future.delayed(const Duration(seconds: 2)); // Simulate generation time
        
        _createCareerRoadmap();
        
        // Save to Firebase
        final roadmapData = {
          'career': widget.selectedCareer,
          'steps': roadmapSteps,
          'createdAt': DateTime.now().millisecondsSinceEpoch,
          'userProfile': widget.userProfile,
        };
        
        await careerRoadmapRef.set(roadmapData);
        print('Saved new roadmap for ${widget.selectedCareer} to Firebase');
        
        setState(() {
          isLoading = false;
        });
        
        // Load user progress after roadmap is created
        await _loadProgress();
        
        // Sync roadmap to planner
        await _syncToPlanner();
      }
    } catch (e) {
      print('Error loading/generating roadmap: $e');
      // Fallback: generate roadmap without saving
      await Future.delayed(const Duration(seconds: 2));
      _createCareerRoadmap();
      setState(() {
        isLoading = false;
      });
      
      // Load progress even in fallback case
      await _loadProgress();
      
      // Sync roadmap to planner
      await _syncToPlanner();
    }
  }

  void _createCareerRoadmap() {
    List<Map<String, dynamic>> steps = [];

    switch (widget.selectedCareer.toLowerCase()) {
      case 'data analyst':
      case 'data scientist':
        steps = [
          {
            'title': 'Foundation Skills',
            'description': 'Master Excel, SQL, and basic statistics to handle data effectively',
            'duration': '2-3 months',
            'skills': ['Excel', 'SQL', 'Statistics', 'Data Visualization'],
            'priority': 'High',
            'resources': [
              {
                'type': 'Course',
                'title': 'Excel for Data Analysis',
                'url': 'https://www.coursera.org/learn/excel-basics-data-analysis-ibm',
                'platform': 'Coursera'
              },
              {
                'type': 'Course', 
                'title': 'SQL for Data Science',
                'url': 'https://www.coursera.org/learn/sql-for-data-science',
                'platform': 'Coursera'
              },
              {
                'type': 'YouTube',
                'title': 'Statistics Fundamentals',
                'url': 'https://www.youtube.com/watch?v=xxpc-HPKN28',
                'platform': 'StatQuest'
              },
              {
                'type': 'Website',
                'title': 'W3Schools SQL Tutorial',
                'url': 'https://www.w3schools.com/sql/',
                'platform': 'W3Schools'
              }
            ],
            'miniTasks': [
              'Create a pivot table in Excel with sample sales data',
              'Write 10 basic SQL queries (SELECT, WHERE, GROUP BY)',
              'Calculate mean, median, mode for a dataset',
              'Create a simple chart in Excel showing data trends'
            ],
            'project': {
              'title': 'Sales Data Analysis Dashboard',
              'description': 'Create a comprehensive dashboard analyzing 6 months of sales data using Excel and SQL. This project will demonstrate your ability to clean, analyze, and visualize business data.',
              'requirements': [
                'Use a real dataset with at least 1000+ records (e.g., from Kaggle)',
                'Clean and prepare the data (handle missing values, duplicates)',
                'Create 5 different types of visualizations (charts, graphs)',
                'Write at least 10 SQL queries to extract insights',
                'Build an interactive Excel dashboard with filters',
                'Document your findings and recommendations',
                'Host your project on GitHub with clear documentation'
              ]
            }
          },
          {
            'title': 'Programming Languages',
            'description': 'Learn Python or R for advanced data analysis and manipulation',
            'duration': '3-4 months', 
            'skills': ['Python', 'Pandas', 'NumPy', 'R Programming'],
            'priority': 'High',
            'resources': [
              {
                'type': 'Course',
                'title': 'Python for Data Science',
                'url': 'https://www.coursera.org/specializations/python',
                'platform': 'University of Michigan'
              },
              {
                'type': 'YouTube',
                'title': 'Python Pandas Tutorial',
                'url': 'https://www.youtube.com/watch?v=vmEHCJofslg',
                'platform': 'Data School'
              },
              {
                'type': 'Website',
                'title': 'Pandas Documentation',
                'url': 'https://pandas.pydata.org/docs/',
                'platform': 'Official Docs'
              },
              {
                'type': 'Practice',
                'title': 'Kaggle Learn Python',
                'url': 'https://www.kaggle.com/learn/python',
                'platform': 'Kaggle'
              }
            ],
            'miniTasks': [
              'Complete a Python basics course with certificate',
              'Load and manipulate CSV files using Pandas',
              'Create 5 different types of data visualizations',
              'Clean a messy dataset (handle missing values, duplicates)',
              'Write functions to automate data processing tasks'
            ],
            'project': {
              'title': 'Customer Behavior Analysis with Python',
              'description': 'Analyze customer purchase patterns and behavior using Python, Pandas, and data visualization libraries. Create automated reports and predictive insights.',
              'requirements': [
                'Use a customer dataset with transaction history',
                'Implement data cleaning and preprocessing with Pandas',
                'Create customer segmentation using clustering techniques',
                'Build 8+ visualizations showing purchase patterns',
                'Develop automated reporting scripts',
                'Calculate key metrics (CLV, churn rate, retention)',
                'Document code with proper comments and README',
                'Deploy analysis as Jupyter notebook on GitHub'
              ]
            }
          },
          {
            'title': 'Data Visualization',
            'description': 'Master tools like Tableau, Power BI, or Python libraries for creating insights',
            'duration': '2-3 months',
            'skills': ['Tableau', 'Power BI', 'Matplotlib', 'Seaborn'],
            'priority': 'Medium',
            'resources': [
              {
                'type': 'Course',
                'title': 'Tableau Desktop Specialist',
                'url': 'https://www.tableau.com/learn/training',
                'platform': 'Tableau'
              },
              {
                'type': 'YouTube',
                'title': 'Tableau Full Course',
                'url': 'https://www.youtube.com/watch?v=aHaOIvR00So',
                'platform': 'Edureka'
              },
              {
                'type': 'Course',
                'title': 'Data Visualization with Python',
                'url': 'https://www.coursera.org/learn/python-for-data-visualization',
                'platform': 'IBM'
              },
              {
                'type': 'Website',
                'title': 'Matplotlib Tutorials',
                'url': 'https://matplotlib.org/stable/tutorials/index.html',
                'platform': 'Official Docs'
              }
            ],
            'miniTasks': [
              'Create an interactive dashboard in Tableau',
              'Build 10 different chart types in Python',
              'Design a sales performance dashboard',
              'Create a storytelling visualization presentation',
              'Make charts responsive for different screen sizes'
            ],
            'project': {
              'title': 'Interactive Business Intelligence Dashboard',
              'description': 'Build a comprehensive BI dashboard that tells a data story using Tableau or Power BI. Focus on creating actionable insights for business stakeholders.',
              'requirements': [
                'Use real business dataset (sales, marketing, or operations)',
                'Create 12+ interactive visualizations',
                'Implement filters, parameters, and drill-down features',
                'Design for mobile and desktop viewing',
                'Include key performance indicators (KPIs)',
                'Create executive summary with key insights',
                'Add data source documentation',
                'Publish dashboard online (Tableau Public or GitHub)'
              ]
            }
          },
          {
            'title': 'Machine Learning Basics',
            'description': 'Understand fundamental ML algorithms and when to apply them',
            'duration': '4-6 months',
            'skills': ['Scikit-learn', 'Linear Regression', 'Classification', 'Clustering'],
            'priority': 'Medium',
            'resources': [
              {
                'type': 'Course',
                'title': 'Machine Learning Course',
                'url': 'https://www.coursera.org/learn/machine-learning',
                'platform': 'Stanford University'
              },
              {
                'type': 'YouTube',
                'title': 'ML Explained',
                'url': 'https://www.youtube.com/c/MachineLearningExplained',
                'platform': 'Zach Star'
              },
              {
                'type': 'Website',
                'title': 'Scikit-learn User Guide',
                'url': 'https://scikit-learn.org/stable/user_guide.html',
                'platform': 'Official Docs'
              },
              {
                'type': 'Practice',
                'title': 'Kaggle Competitions',
                'url': 'https://www.kaggle.com/competitions',
                'platform': 'Kaggle'
              }
            ],
            'miniTasks': [
              'Implement linear regression from scratch',
              'Build a classification model with 85%+ accuracy',
              'Complete 3 Kaggle competitions',
              'Create a recommendation system',
              'Deploy a machine learning model to production'
            ]
          },
          {
            'title': 'Domain Expertise',
            'description': 'Develop business acumen and industry-specific knowledge',
            'duration': 'Ongoing',
            'skills': ['Business Intelligence', 'Domain Knowledge', 'Communication'],
            'priority': 'Low',
            'resources': [
              {
                'type': 'Course',
                'title': 'Business Analytics Specialization',
                'url': 'https://www.coursera.org/specializations/business-analytics',
                'platform': 'University of Pennsylvania'
              },
              {
                'type': 'Book',
                'title': 'Storytelling with Data',
                'url': 'https://www.amazon.com/Storytelling-Data-Visualization-Business-Professionals/dp/1119002257',
                'platform': 'Cole Nussbaumer Knaflic'
              },
              {
                'type': 'Website',
                'title': 'Harvard Business Review',
                'url': 'https://hbr.org/topic/analytics',
                'platform': 'HBR'
              },
              {
                'type': 'Podcast',
                'title': 'Data Skeptic',
                'url': 'https://dataskeptic.com/',
                'platform': 'Podcast'
              }
            ],
            'miniTasks': [
              'Present findings to non-technical stakeholders',
              'Create a business case for a data project',
              'Write 5 blog posts about data insights',
              'Network with industry professionals',
              'Lead a data-driven decision making process'
            ]
          },
        ];
        break;

      case 'software engineer':
      case 'software developer':
        steps = [
          {
            'title': 'Programming Fundamentals',
            'description': 'Master core programming concepts and problem-solving skills',
            'duration': '3-4 months',
            'skills': ['Programming Logic', 'Data Structures', 'Algorithms', 'Problem Solving'],
            'priority': 'High',
            'resources': [
              {
                'type': 'Course',
                'title': 'CS50 Introduction to Computer Science',
                'url': 'https://cs50.harvard.edu/x/',
                'platform': 'Harvard University'
              },
              {
                'type': 'YouTube',
                'title': 'Data Structures and Algorithms',
                'url': 'https://www.youtube.com/watch?v=RBSGKlAvoiM',
                'platform': 'FreeCodeCamp'
              },
              {
                'type': 'Website',
                'title': 'GeeksforGeeks DSA',
                'url': 'https://www.geeksforgeeks.org/data-structures/',
                'platform': 'GeeksforGeeks'
              },
              {
                'type': 'Practice',
                'title': 'LeetCode Problems',
                'url': 'https://leetcode.com/',
                'platform': 'LeetCode'
              }
            ],
            'miniTasks': [
              'Implement basic sorting algorithms (bubble, merge, quick)',
              'Write a binary search tree from scratch',
              'Solve 50 easy problems on LeetCode',
              'Create a simple calculator program',
              'Build a basic linked list with operations'
            ]
          },
          {
            'title': 'Web Development',
            'description': 'Learn modern web technologies and frameworks',
            'duration': '4-6 months',
            'skills': ['HTML/CSS', 'JavaScript', 'React/Angular', 'Node.js'],
            'priority': 'High',
            'resources': [
              {
                'type': 'Course',
                'title': 'The Complete Web Developer Course',
                'url': 'https://www.udemy.com/course/the-complete-web-development-bootcamp/',
                'platform': 'Udemy'
              },
              {
                'type': 'YouTube',
                'title': 'React JS Full Course',
                'url': 'https://www.youtube.com/watch?v=w7ejDZ8SWv8',
                'platform': 'Traversy Media'
              },
              {
                'type': 'Website',
                'title': 'MDN Web Docs',
                'url': 'https://developer.mozilla.org/',
                'platform': 'Mozilla'
              },
              {
                'type': 'Practice',
                'title': 'Frontend Mentor',
                'url': 'https://www.frontendmentor.io/',
                'platform': 'Frontend Mentor'
              }
            ],
            'miniTasks': [
              'Create a responsive portfolio website',
              'Build a to-do app with local storage',
              'Develop a weather app using APIs',
              'Create a full-stack CRUD application',
              'Deploy your projects to Netlify/Vercel'
            ]
          },
          {
            'title': 'Database Management',
            'description': 'Understand database design and management systems',
            'duration': '2-3 months',
            'skills': ['SQL', 'NoSQL', 'Database Design', 'MongoDB'],
            'priority': 'Medium',
            'resources': [
              {
                'type': 'Course',
                'title': 'Database Design and Basic SQL',
                'url': 'https://www.coursera.org/learn/intro-sql',
                'platform': 'University of Michigan'
              },
              {
                'type': 'YouTube',
                'title': 'MongoDB Tutorial',
                'url': 'https://www.youtube.com/watch?v=pWbMrx5rVBE',
                'platform': 'Programming with Mosh'
              },
              {
                'type': 'Website',
                'title': 'SQL Tutorial',
                'url': 'https://sqlbolt.com/',
                'platform': 'SQLBolt'
              },
              {
                'type': 'Practice',
                'title': 'HackerRank SQL',
                'url': 'https://www.hackerrank.com/domains/sql',
                'platform': 'HackerRank'
              }
            ],
            'miniTasks': [
              'Design a database schema for an e-commerce site',
              'Write complex SQL queries with joins and subqueries',
              'Create a REST API with database integration',
              'Implement database migrations and seeding',
              'Optimize database queries for performance'
            ]
          },
          {
            'title': 'Development Tools',
            'description': 'Master version control, testing, and deployment practices',
            'duration': '2-3 months',
            'skills': ['Git', 'Testing Frameworks', 'CI/CD', 'Docker'],
            'priority': 'Medium',
            'resources': [
              {
                'type': 'Course',
                'title': 'Git Complete: The definitive guide',
                'url': 'https://www.udemy.com/course/git-complete/',
                'platform': 'Udemy'
              },
              {
                'type': 'YouTube',
                'title': 'Docker Tutorial for Beginners',
                'url': 'https://www.youtube.com/watch?v=3c-iBn73dDE',
                'platform': 'TechWorld with Nana'
              },
              {
                'type': 'Website',
                'title': 'Jest Testing Framework',
                'url': 'https://jestjs.io/docs/getting-started',
                'platform': 'Jest'
              },
              {
                'type': 'Practice',
                'title': 'GitHub Actions',
                'url': 'https://github.com/features/actions',
                'platform': 'GitHub'
              }
            ],
            'miniTasks': [
              'Set up a Git workflow with branches and PRs',
              'Write unit tests achieving 80%+ coverage',
              'Create a Dockerfile for your application',
              'Set up CI/CD pipeline with GitHub Actions',
              'Implement automated testing and deployment'
            ]
          },
          {
            'title': 'System Design',
            'description': 'Learn to design scalable and maintainable systems',
            'duration': '6+ months',
            'skills': ['System Architecture', 'Scalability', 'Microservices', 'APIs'],
            'priority': 'Low',
            'resources': [
              {
                'type': 'Course',
                'title': 'Grokking the System Design Interview',
                'url': 'https://www.educative.io/courses/grokking-the-system-design-interview',
                'platform': 'Educative'
              },
              {
                'type': 'YouTube',
                'title': 'System Design Concepts',
                'url': 'https://www.youtube.com/watch?v=quLrc3PbuIw',
                'platform': 'Gaurav Sen'
              },
              {
                'type': 'Website',
                'title': 'High Scalability',
                'url': 'http://highscalability.com/',
                'platform': 'High Scalability'
              },
              {
                'type': 'Book',
                'title': 'Designing Data-Intensive Applications',
                'url': 'https://dataintensive.net/',
                'platform': 'Martin Kleppmann'
              }
            ],
            'miniTasks': [
              'Design a URL shortener like bit.ly',
              'Architect a social media feed system',
              'Create a microservices-based application',
              'Implement caching and load balancing',
              'Design a chat application with real-time features'
            ]
          },
        ];
        break;

      default:
        steps = [
          {
            'title': 'Skill Assessment',
            'description': 'Identify current skills and gaps in your chosen field',
            'duration': '1 month',
            'skills': ['Self-Assessment', 'Market Research', 'SWOT Analysis'],
            'priority': 'High'
          },
          {
            'title': 'Foundation Building',
            'description': 'Build core competencies required for the role',
            'duration': '3-6 months',
            'skills': ['Core Skills', 'Industry Knowledge', 'Tools & Technologies'],
            'priority': 'High'
          },
          {
            'title': 'Practical Experience',
            'description': 'Gain hands-on experience through projects or internships',
            'duration': '6-12 months',
            'skills': ['Project Work', 'Portfolio Building', 'Real-world Application'],
            'priority': 'Medium'
          },
          {
            'title': 'Professional Development',
            'description': 'Network, get certifications, and build your professional brand',
            'duration': 'Ongoing',
            'skills': ['Networking', 'Certifications', 'Personal Branding'],
            'priority': 'Low'
          },
        ];
    }

    setState(() {
      roadmapSteps = steps;
      isLoading = false;
    });
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red[600]!;
      case 'medium':
        return Colors.orange[600]!;
      case 'low':
        return Colors.green[600]!;
      default:
        return Colors.blue[600]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.selectedCareer} Roadmap'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Generating your personalized roadmap...',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Card
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.route,
                                color: Colors.blue[700],
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${widget.selectedCareer} Career Roadmap',
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Follow this structured path to achieve your career goals. Each step builds upon the previous one to ensure comprehensive skill development.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Progress Overview
                  Text(
                    'Learning Path (${roadmapSteps.length} Steps)',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Roadmap Steps
                  ...roadmapSteps.asMap().entries.map((entry) {
                    int index = entry.key;
                    Map<String, dynamic> step = entry.value;
                    bool isLast = index == roadmapSteps.length - 1;
                    
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Step indicator column
                            Column(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.blue[700],
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                if (!isLast)
                                  Container(
                                    width: 2,
                                    height: 60,
                                    color: Colors.blue[300],
                                  ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            
                            // Step content
                            Expanded(
                              child: Card(
                                elevation: 2,
                                color: Colors.white,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _getPriorityColor(step['priority'] ?? 'medium'),
                                      width: 3,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                step['title'] ?? 'Step ${index + 1}',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ),
                                            // Lock/Unlock indicator
                                            Icon(
                                              _canAccessStep(index) ? Icons.lock_open : Icons.lock,
                                              color: _canAccessStep(index) ? Colors.green : Colors.grey,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.blue[700],
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                step['duration'] ?? '',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          step['description'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.black87,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        
                                        // Skills Tags
                                        if (step['skills'] != null && (step['skills'] as List).isNotEmpty) ...[
                                          const Text(
                                            'Key Skills:',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            children: (step['skills'] as List).map<Widget>((skill) {
                                              return Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: Colors.blue[50],
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(color: Colors.blue[200]!),
                                                ),
                                                child: Text(
                                                  skill.toString(),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.blue[700],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ],
                                        
                                        // Priority Badge
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.priority_high,
                                              size: 16,
                                              color: _getPriorityColor(step['priority'] ?? 'medium'),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${step['priority']} Priority',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: _getPriorityColor(step['priority'] ?? 'medium'),
                                              ),
                                            ),
                                            const Spacer(),
                                            // Completion toggle
                                            if (_canAccessStep(index))
                                              GestureDetector(
                                                onTap: () => _toggleStepCompletion(index),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: completedSteps.contains(index) 
                                                        ? Colors.green[100] 
                                                        : Colors.grey[100],
                                                    borderRadius: BorderRadius.circular(12),
                                                    border: Border.all(
                                                      color: completedSteps.contains(index) 
                                                          ? Colors.green 
                                                          : Colors.grey,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        completedSteps.contains(index) 
                                                            ? Icons.check_circle 
                                                            : Icons.radio_button_unchecked,
                                                        size: 16,
                                                        color: completedSteps.contains(index) 
                                                            ? Colors.green[700] 
                                                            : Colors.grey[600],
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        completedSteps.contains(index) ? 'Completed' : 'Mark Complete',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: completedSteps.contains(index) 
                                                              ? Colors.green[700] 
                                                              : Colors.grey[600],
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        
                                        // Expandable content
                                        if (_canAccessStep(index)) ...[
                                          const SizedBox(height: 12),
                                          GestureDetector(
                                            onTap: () => _toggleStepExpansion(index),
                                            child: Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.symmetric(vertical: 8),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    expandedSteps.contains(index) 
                                                        ? 'Hide Details' 
                                                        : 'Show Learning Resources & Tasks',
                                                    style: TextStyle(
                                                      color: Colors.blue[700],
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Icon(
                                                    expandedSteps.contains(index) 
                                                        ? Icons.expand_less 
                                                        : Icons.expand_more,
                                                    color: Colors.blue[700],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          
                                          // Expanded content
                                          if (expandedSteps.contains(index)) ...[
                                            const Divider(),
                                            
                                            // Learning Resources
                                            if (step['resources'] != null && (step['resources'] as List).isNotEmpty) ...[
                                              Row(
                                                children: [
                                                  const Text(
                                                    '📚 Learning Resources:',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 16,
                                                      color: Colors.black87,
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: (viewedResources[index]?.length ?? 0) >= (step['resources'] as List).length 
                                                          ? Colors.green[100] 
                                                          : Colors.orange[100],
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(
                                                        color: (viewedResources[index]?.length ?? 0) >= (step['resources'] as List).length 
                                                            ? Colors.green 
                                                            : Colors.orange,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '${viewedResources[index]?.length ?? 0}/${(step['resources'] as List).length} viewed',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w600,
                                                        color: (viewedResources[index]?.length ?? 0) >= (step['resources'] as List).length 
                                                            ? Colors.green[800] 
                                                            : Colors.orange[800],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              ...(step['resources'] as List).map<Widget>((resourceItem) {
                                                // Ensure resource is properly typed
                                                final resource = resourceItem is Map 
                                                    ? Map<String, dynamic>.from(resourceItem.cast<String, dynamic>())
                                                    : <String, dynamic>{};
                                                
                                                return Container(
                                                  margin: const EdgeInsets.only(bottom: 8),
                                                  padding: const EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue[50],
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: Colors.blue[200]!),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: Colors.blue[700],
                                                              borderRadius: BorderRadius.circular(4),
                                                            ),
                                                            child: Text(
                                                              resource['type'] ?? '',
                                                              style: const TextStyle(
                                                                color: Colors.white,
                                                                fontSize: 10,
                                                                fontWeight: FontWeight.w500,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 8),
                                                          Expanded(
                                                            child: Text(
                                                              resource['title'] ?? '',
                                                              style: const TextStyle(
                                                                fontWeight: FontWeight.w600,
                                                                fontSize: 14,
                                                                color: Colors.black87,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'By: ${resource['platform'] ?? ''}',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.grey[700],
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                      if (resource['url'] != null) ...[
                                                        const SizedBox(height: 4),
                                                        GestureDetector(
                                                          onTap: () async {
                                                            final url = resource['url'];
                                                            if (url != null) {
                                                              try {
                                                                final uri = Uri.parse(url);
                                                                if (await canLaunchUrl(uri)) {
                                                                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                                                                  // Track that this resource has been viewed
                                                                  _markResourceAsViewed(index, url);
                                                                } else {
                                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                                    SnackBar(
                                                                      content: Text('Could not open: $url'),
                                                                      duration: const Duration(seconds: 2),
                                                                    ),
                                                                  );
                                                                }
                                                              } catch (e) {
                                                                ScaffoldMessenger.of(context).showSnackBar(
                                                                  SnackBar(
                                                                    content: Text('Error opening link: $e'),
                                                                    duration: const Duration(seconds: 2),
                                                                  ),
                                                                );
                                                              }
                                                            }
                                                          },
                                                          child: Row(
                                                            children: [
                                                              Text(
                                                                '🔗 Open Resource',
                                                                style: TextStyle(
                                                                  fontSize: 12,
                                                                  color: Colors.blue[800],
                                                                  decoration: TextDecoration.underline,
                                                                  fontWeight: FontWeight.w600,
                                                                ),
                                                              ),
                                                              if ((viewedResources[index] ?? {}).contains(resource['url'])) ...[
                                                                const SizedBox(width: 8),
                                                                Icon(
                                                                  Icons.check_circle,
                                                                  color: Colors.green,
                                                                  size: 16,
                                                                ),
                                                              ],
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                );
                                              }).toList(),
                                              const SizedBox(height: 16),
                                            ],
                                            
                                            // Mini Tasks
                                            if (step['miniTasks'] != null && (step['miniTasks'] as List).isNotEmpty) ...[
                                              const Text(
                                                '✅ Practice Tasks:',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              ...(step['miniTasks'] as List).asMap().entries.map<Widget>((taskEntry) {
                                                int taskIndex = taskEntry.key;
                                                String task = taskEntry.value;
                                                return Container(
                                                  margin: const EdgeInsets.only(bottom: 8),
                                                  padding: const EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green[50],
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: Colors.green[200]!),
                                                  ),
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Container(
                                                        width: 20,
                                                        height: 20,
                                                        decoration: BoxDecoration(
                                                          color: Colors.green[700],
                                                          borderRadius: BorderRadius.circular(10),
                                                        ),
                                                        child: Center(
                                                          child: Text(
                                                            '${taskIndex + 1}',
                                                            style: const TextStyle(
                                                              color: Colors.white,
                                                              fontSize: 12,
                                                              fontWeight: FontWeight.bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Text(
                                                          task,
                                                          style: const TextStyle(
                                                            fontSize: 14,
                                                            color: Colors.black87,
                                                            height: 1.3,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              }).toList(),
                                            ],
                                            
                                            // Project Section
                                            if (step['project'] != null) ...[
                                              const SizedBox(height: 16),
                                              const Text(
                                                '🚀 Project Assignment:',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Builder(
                                                builder: (context) {
                                                  // Ensure project data is properly typed
                                                  final projectItem = step['project'];
                                                  final project = projectItem is Map 
                                                      ? Map<String, dynamic>.from(projectItem.cast<String, dynamic>())
                                                      : <String, dynamic>{};
                                                      
                                                  return Container(
                                                padding: const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange[50],
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: Border.all(color: Colors.orange[200]!),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Icon(Icons.assignment, color: Colors.orange[700]),
                                                        const SizedBox(width: 8),
                                                        Expanded(
                                                          child: Text(
                                                            project['title'] ?? 'Project Assignment',
                                                            style: TextStyle(
                                                              fontWeight: FontWeight.bold,
                                                              color: Colors.orange[700],
                                                              fontSize: 16,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      project['description'] ?? '',
                                                      style: const TextStyle(fontSize: 14, color: Colors.black87),
                                                    ),
                                                    const SizedBox(height: 12),
                                                    const Text(
                                                      'Requirements:',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        color: Colors.black87,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    ...((project['requirements'] ?? []) as List).map<Widget>((req) =>
                                                      Padding(
                                                        padding: const EdgeInsets.only(left: 16, top: 4),
                                                        child: Row(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            const Text('• ', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                                                            Expanded(child: Text(
                                                              req,
                                                              style: const TextStyle(
                                                                color: Colors.black87,
                                                                fontSize: 14,
                                                                height: 1.3,
                                                              ),
                                                            )),
                                                          ],
                                                        ),
                                                      )
                                                    ).toList(),
                                                    const SizedBox(height: 12),
                                                    if (submittedLinks.containsKey(index)) ...[
                                                      Container(
                                                        padding: const EdgeInsets.all(8),
                                                        decoration: BoxDecoration(
                                                          color: Colors.green[100],
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                                                            const SizedBox(width: 8),
                                                            Expanded(
                                                              child: Text(
                                                                'Submitted: ${submittedLinks[index]}',
                                                                style: const TextStyle(
                                                                  fontSize: 12,
                                                                  color: Colors.black87,
                                                                  fontWeight: FontWeight.w500,
                                                                ),
                                                                overflow: TextOverflow.ellipsis,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      if (verifiedProjects.contains(index)) ...[
                                                        const SizedBox(height: 8),
                                                        Row(
                                                          children: [
                                                            Icon(Icons.verified, color: Colors.green[700], size: 16),
                                                            const SizedBox(width: 4),
                                                            const Text('Verified', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                                            const SizedBox(width: 8),
                                                            ...List.generate(5, (starIndex) => Icon(
                                                              starIndex < (projectRatings[index] ?? 0) ? Icons.star : Icons.star_border,
                                                              color: Colors.amber,
                                                              size: 16,
                                                            )),
                                                          ],
                                                        ),
                                                      ],
                                                    ] else ...[
                                                      if (!_canSubmitProject(index)) ...[
                                                        Container(
                                                          padding: const EdgeInsets.all(8),
                                                          margin: const EdgeInsets.only(bottom: 8),
                                                          decoration: BoxDecoration(
                                                            color: Colors.orange[50],
                                                            borderRadius: BorderRadius.circular(8),
                                                            border: Border.all(color: Colors.orange[200]!),
                                                          ),
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.info, color: Colors.orange[700], size: 16),
                                                              const SizedBox(width: 8),
                                                              Expanded(
                                                                child: Text(
                                                                  'View all resources above to unlock project submission',
                                                                  style: TextStyle(
                                                                    fontSize: 12,
                                                                    color: Colors.orange[800],
                                                                    fontWeight: FontWeight.w500,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                      ElevatedButton.icon(
                                                        onPressed: _canSubmitProject(index) && !submittedLinks.containsKey(index) 
                                                            ? () => _showProjectDialog(index) 
                                                            : null,
                                                        icon: const Icon(Icons.upload),
                                                        label: Text(submittedLinks.containsKey(index) ? 'Project Submitted' : 'Submit Project'),
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: submittedLinks.containsKey(index) 
                                                              ? Colors.green[600] 
                                                              : _canSubmitProject(index) 
                                                                  ? Colors.orange[600] 
                                                                  : Colors.grey[400],
                                                          foregroundColor: Colors.white,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              );
                                                },
                                              ),
                                            ],
                                          ],
                                        ] else ...[
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.grey[200],
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.grey[400]!),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(Icons.lock, color: Colors.grey[700], size: 20),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    'Complete previous steps to unlock this module',
                                                    style: TextStyle(
                                                      color: Colors.grey[800],
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!isLast) const SizedBox(height: 8),
                      ],
                    );
                  }).toList(),
                  
                  const SizedBox(height: 20),
                  
                  // Action buttons and tips
                  Card(
                    color: Colors.blue[50],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '💡 Success Tips',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[700],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '• Start with high-priority items first\n'
                            '• Set realistic timelines for each step\n'
                            '• Build a portfolio as you learn\n'
                            '• Network with professionals in your field\n'
                            '• Practice regularly and seek feedback\n'
                            '• Stay updated with industry trends',
                            style: TextStyle(
                              height: 1.5,
                              color: Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                // Navigate back to Career Path screen
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => CareerPathScreen(
                                      resumeLink: widget.userProfile?['resumeLink'] ?? '',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Back to Career Path'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue[700],
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// Sync roadmap steps to planner tasks
  Future<void> _syncToPlanner() async {
    try {
      // Lazy initialization
      _plannerService ??= RoadmapPlannerService();
      
      await _plannerService!.syncRoadmapToPlanner(
        careerPath: widget.selectedCareer,
        roadmapSteps: roadmapSteps,
      );
      print('✅ Synced roadmap to planner successfully');
    } catch (e) {
      print('❌ Failed to sync roadmap to planner: $e');
    }
  }

  /// Sync current progress to planner
  Future<void> _syncProgressToPlanner() async {
    try {
      // Lazy initialization
      _plannerService ??= RoadmapPlannerService();
      
      await _plannerService!.syncRoadmapProgressToPlanner(
        careerPath: widget.selectedCareer,
        completedSteps: completedSteps,
        submittedLinks: submittedLinks,
        projectRatings: projectRatings,
      );
      print('✅ Synced progress to planner successfully');
    } catch (e) {
      print('❌ Failed to sync progress to planner: $e');
    }
  }

  @override
  void dispose() {
    _plannerService?.dispose();
    super.dispose();
  }
}
