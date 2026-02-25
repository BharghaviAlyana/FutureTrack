import 'dart:async';
import 'dart:convert';
import 'dart:math' show min;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:future_track/models/job_models.dart';
import '../services/database_service.dart';

class JobScreen extends StatefulWidget {
  const JobScreen({super.key});

  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  bool isLoading = true;
  String errorMessage = '';
  String infoMessage = '';
  List<JobListing> allJobs = [];
  List<JobListing> filteredJobs = [];
  
  String searchQuery = '';
  String location = '';
  late final TextEditingController _jobQueryController;
  late final TextEditingController _locationController;
  JobType? selectedTypeFilter;
  WorkModel? selectedWorkModelFilter;
  String selectedCareerPath = '';
  List<String> userSkills = [];
  List<String> userInterests = [];

  // Networking guardrails to prevent long spinner states.
  static const Duration requestTimeout = Duration(seconds: 10);
  static const Duration contextTimeout = Duration(seconds: 6);
  static const Duration screenLoadTimeout = Duration(seconds: 18);
  int _activeFetchId = 0;

  @override
  void initState() {
    super.initState();
    _jobQueryController = TextEditingController(text: searchQuery);
    _locationController = TextEditingController(text: location);
    // Start loading immediately so slow profile reads cannot block the page.
    fetchJobs();
    unawaited(_initializeJobsContext());
  }

  @override
  void dispose() {
    _jobQueryController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _initializeJobsContext() async {
    var shouldRefetch = false;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final selectionSnap =
            await DatabaseService.instance
                .ref('career_selections/${user.uid}')
                .get()
                .timeout(contextTimeout);
        if (selectionSnap.exists && selectionSnap.value is Map) {
          final selection = Map<String, dynamic>.from(selectionSnap.value as Map);
          final loadedCareerPath = (selection['selectedCareer'] ??
                  selection['selectedCareerPath'] ??
                  selection['careerPath'] ??
                  '')
              .toString()
              .trim();
          if (loadedCareerPath != selectedCareerPath) {
            selectedCareerPath = loadedCareerPath;
            shouldRefetch = true;
          }
        }

        final profileSnap = await DatabaseService.instance
            .userProfile(user.uid)
            .get()
            .timeout(contextTimeout);
        if (profileSnap.exists && profileSnap.value is Map) {
          final profile = Map<String, dynamic>.from(profileSnap.value as Map);
          final loadedSkills = (profile['skills'] as List?)
                  ?.map((e) => e.toString().toLowerCase().trim())
                  .where((e) => e.isNotEmpty)
                  .toList() ??
              [];
          final loadedInterests = (profile['interests'] as List?)
                  ?.map((e) => e.toString().toLowerCase().trim())
                  .where((e) => e.isNotEmpty)
                  .toList() ??
              [];

          if (!listEquals(loadedSkills, userSkills) ||
              !listEquals(loadedInterests, userInterests)) {
            userSkills = loadedSkills;
            userInterests = loadedInterests;
            shouldRefetch = true;
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Could not load jobs context: $e');
    } finally {
      if (mounted && shouldRefetch && searchQuery.trim().isEmpty) {
        // Context changed (career path/skills), reload relevant jobs.
        unawaited(fetchJobs());
      }
    }
  }

  Future<void> fetchJobs() async {
    if (!mounted) return;
    final fetchId = ++_activeFetchId;

    setState(() {
      isLoading = true;
      errorMessage = '';
      infoMessage = '';
    });

    // Hard stop: do not allow infinite loading on web/network hangs.
    unawaited(Future<void>.delayed(screenLoadTimeout).then((_) {
      if (!mounted || fetchId != _activeFetchId || !isLoading) return;
      setState(() {
        allJobs = [];
        filteredJobs = [];
        infoMessage = 'No current jobs available that matches your skills and interests.';
        isLoading = false;
      });
    }));

    try {
      final jobs = await _loadJobsFromBackend().timeout(screenLoadTimeout);
      if (!mounted || fetchId != _activeFetchId) return;
      final sourceJobs = jobs.isEmpty ? _buildFallbackJobs() : jobs;
      setState(() {
        allJobs = sourceJobs;
        filteredJobs = _buildFilteredJobs(sourceJobs);
        infoMessage = jobs.isEmpty
            ? 'Live jobs unavailable right now. Showing fallback jobs.'
            : '';
        isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error fetching jobs: $e');
      if (!mounted || fetchId != _activeFetchId) return;
      final fallbackJobs = _buildFallbackJobs();
      setState(() {
        allJobs = fallbackJobs;
        filteredJobs = _buildFilteredJobs(fallbackJobs);
        infoMessage = fallbackJobs.isEmpty
            ? 'No current jobs available that matches your skills and interests.'
            : 'Live jobs unavailable right now. Showing fallback jobs.';
        isLoading = false;
      });
    }
  }

  Future<List<JobListing>> _loadJobsFromBackend() async {
    // ✨ IMPROVED: Organized base URLs with comments
    final baseUrls = kIsWeb
        ? const [
            'http://localhost:5002',      // Web on same machine
            'http://127.0.0.1:5002',      // Fallback for web
          ]
        : const [
            'http://10.0.2.2:5002',       // Android Emulator special IP
            'http://localhost:5002',      // Physical device (unlikely)
          ];

    Object? lastError;
    bool gotHttpResponse = false;

    debugPrint('🔧 Attempting to fetch jobs from backends...');
    debugPrint('⏱️ Timeout: ${requestTimeout.inSeconds} seconds');
    debugPrint('🎯 Platform: ${kIsWeb ? "Web" : "Mobile"}');

    for (final baseUrl in baseUrls) {
      try {
        // ✨ IMPROVED: Better parameter building with validation
        final params = <String, String>{};
        if (searchQuery.trim().isNotEmpty) {
          params['query'] = searchQuery.trim();
          debugPrint('🔍 Search query: ${searchQuery.trim()}');
        } else if (selectedCareerPath.isNotEmpty) {
          params['query'] = selectedCareerPath;
          debugPrint('🔍 Career path query: $selectedCareerPath');
        } else {
          debugPrint('🔍 No query specified, fetching general jobs');
        }
        
        if (location.trim().isNotEmpty) {
          params['location'] = location.trim();
          debugPrint('📍 Location: ${location.trim()}');
        }

        final uri = Uri.parse('$baseUrl/jobs').replace(queryParameters: params);

        debugPrint('━' * 60);
        debugPrint('📡 Attempt: $baseUrl');
        debugPrint('🔗 URL: $uri');
        debugPrint('━' * 60);

        // ✨ IMPROVED: Better timeout handling with detailed logging
        final response = await http.get(uri).timeout(
          requestTimeout,
          onTimeout: () {
            debugPrint('⏰ TIMEOUT: Backend at "$baseUrl" did not respond within ${requestTimeout.inSeconds} seconds');
            debugPrint('💡 HINT: Is the Flask backend running? Start with: python app.py');
            throw TimeoutException('Request timeout after ${requestTimeout.inSeconds}s');
          },
        );

        debugPrint('✅ Backend responded with status: ${response.statusCode}');
        gotHttpResponse = true;

        // ✨ IMPROVED: Better error response handling
        if (response.statusCode != 200) {
          final responsePreview = response.body.substring(0, min(300, response.body.length));
          debugPrint('⚠️ Unexpected status code: ${response.statusCode}');
          debugPrint('📋 Response preview: $responsePreview');
          debugPrint('💡 HINT: Backend is running but /jobs endpoint failed');
          continue;
        }

        // ✨ IMPROVED: JSON parsing with better error messages
        Map<String, dynamic>? data;
        try {
          data = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (e) {
          debugPrint('❌ JSON decode error: $e');
          debugPrint('📋 Response: ${response.body.substring(0, min(200, response.body.length))}');
          continue;
        }

        final List jobsData = data['jobs'] ?? [];
        debugPrint('📦 Found ${jobsData.length} raw jobs');

        // ✨ IMPROVED: Better job parsing with error handling
        final jobs = <JobListing>[];
        for (int i = 0; i < jobsData.length; i++) {
          try {
            final job = jobsData[i];
            final jobInfo = JobListing(
              id: (job['apply_link'] ?? job['title'] ?? DateTime.now().toIso8601String())
                  .toString(),
              title: (job['title'] ?? 'No Title').toString(),
              company: (job['company'] ?? 'Unknown Company').toString(),
              location: (job['location'] ?? location).toString(),
              type: _parseJobType((job['employment_type'] ?? 'Full-time').toString()),
              workModel: _parseWorkModel((job['location'] ?? '').toString()),
              skills: const [],
              description: (job['description'] ?? '').toString(),
              salary: job['salary']?.toString(),
              applyUrl: (job['apply_link'] ?? '').toString(),
              postedDate: _parsePostedDate(job['posted_at']),
            );

            // Only include jobs with valid apply links
            if (jobInfo.applyUrl.isNotEmpty) {
              jobs.add(jobInfo);
            }
          } catch (e) {
            debugPrint('⚠️ Error parsing job $i: $e');
          }
        }

        debugPrint('✅ Parsed ${jobs.length} jobs with valid apply links');

        final relevantJobs = _filterCareerRelevantJobs(jobs);
        debugPrint('✨ Filtered to ${relevantJobs.length} career-relevant jobs');
        debugPrint('🎉 SUCCESS: Jobs loaded from $baseUrl');

        return relevantJobs;
      } on TimeoutException catch (e) {
        lastError = e;
        debugPrint('❌ Timeout via $baseUrl: $e');
        // Continue to next URL
      } catch (e) {
        lastError = e;
        debugPrint('❌ Error via $baseUrl: $e');
        // Continue to next URL
      }
    }

    debugPrint('━' * 60);
    if (gotHttpResponse) {
      debugPrint('⚠️ All backends responded but no valid jobs returned');
      debugPrint('💡 HINT: Check RapidAPI credentials or rate limits');
      return [];
    }

    debugPrint('💥 FATAL: Could not connect to ANY backend');
    debugPrint('📍 Last error: $lastError');
    debugPrint('━' * 60);
    debugPrint('🔧 TROUBLESHOOTING:');
    debugPrint('1. Is Flask backend running? Run: python app.py');
    debugPrint('2. Check backend is on correct port: http://localhost:5002/health');
    debugPrint('3. For Android Emulator, use: http://10.0.2.2:5002');
    debugPrint('4. Check firewall is not blocking port 5002');
    debugPrint('━' * 60);

    throw Exception(lastError ?? 'Jobs API unavailable');
  }

  void _onSearchChanged(String query) {
    setState(() {
      searchQuery = query;
      filteredJobs = _buildFilteredJobs(allJobs);
    });
  }

  void _onLocationChanged(String loc) {
    setState(() {
      location = loc;
      filteredJobs = _buildFilteredJobs(allJobs);
    });
  }

  void _triggerSearch() {
    _onSearchChanged(_jobQueryController.text.trim());
    _onLocationChanged(_locationController.text.trim());
    fetchJobs();
  }

  List<JobListing> _buildFilteredJobs(List<JobListing> source) {
    final q = searchQuery.trim().toLowerCase();
    final loc = location.trim().toLowerCase();

    return source.where((job) {
      final matchesQuery = q.isEmpty ||
          job.title.toLowerCase().contains(q) ||
          job.company.toLowerCase().contains(q) ||
          job.description.toLowerCase().contains(q);

      final matchesLocation = loc.isEmpty || job.location.toLowerCase().contains(loc);
      final matchesType = selectedTypeFilter == null || job.type == selectedTypeFilter;
      final matchesWorkModel =
          selectedWorkModelFilter == null || job.workModel == selectedWorkModelFilter;

      return matchesQuery && matchesLocation && matchesType && matchesWorkModel;
    }).toList();
  }

  List<JobListing> _filterCareerRelevantJobs(List<JobListing> jobs) {
    final careerTokens = _tokenize(selectedCareerPath);
    final profileTokens = [...userSkills, ...userInterests]
        .map((e) => e.toLowerCase().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    if (careerTokens.isEmpty && profileTokens.isEmpty) {
      return jobs;
    }

    final matched = jobs.where((job) {
      final haystack =
          '${job.title} ${job.company} ${job.description} ${job.location} ${job.skills.join(' ')}'
              .toLowerCase();
      final careerMatch = careerTokens.any(haystack.contains);
      final profileMatch = profileTokens.any(haystack.contains);
      return careerMatch || profileMatch;
    }).toList();

    // If strict keyword matching returns nothing, keep backend query results.
    return matched.isEmpty ? jobs : matched;
  }

  List<JobListing> _buildFallbackJobs() {
    final seed = selectedCareerPath.trim().isNotEmpty
        ? selectedCareerPath
        : (searchQuery.trim().isNotEmpty ? searchQuery.trim() : 'Software Developer');

    return [
      JobListing(
        id: 'fallback_1_${seed.hashCode}',
        title: 'Junior $seed',
        company: 'TechNova Labs',
        location: 'Remote',
        type: JobType.fullTime,
        workModel: WorkModel.remote,
        skills: const [],
        description: 'Entry-level role aligned to your selected career path.',
        applyUrl: 'https://www.linkedin.com/jobs/',
        postedDate: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      JobListing(
        id: 'fallback_2_${seed.hashCode}',
        title: '$seed Intern',
        company: 'BlueGrid Systems',
        location: 'Hybrid - Hyderabad',
        type: JobType.internship,
        workModel: WorkModel.hybrid,
        skills: const [],
        description: 'Internship opening for practical experience in your path.',
        applyUrl: 'https://www.indeed.com/jobs',
        postedDate: DateTime.now().subtract(const Duration(days: 1)),
      ),
      JobListing(
        id: 'fallback_3_${seed.hashCode}',
        title: 'Backend Engineer',
        company: 'OrbitScale',
        location: 'Bengaluru',
        type: JobType.fullTime,
        workModel: WorkModel.onSite,
        skills: const [],
        description: 'Current opening from partner employer.',
        applyUrl: 'https://www.naukri.com/',
        postedDate: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  }

  List<String> _tokenize(String input) {
    const stopWords = {
      'developer',
      'engineer',
      'specialist',
      'analyst',
      'the',
      'and',
      'for',
      'with',
      'of',
      'in',
      'to'
    };
    return input
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty && !stopWords.contains(w))
        .toSet()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Column(
        children: [
          // Custom Header with Search
          _buildHeader(),
          
          // Jobs Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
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
              const Icon(Icons.work, color: Colors.white, size: 32),
              const SizedBox(width: 12),
              const Text(
                'Latest Jobs',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: fetchJobs,
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Refresh Jobs',
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Search Fields
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  onSubmitted: (value) {
                    _triggerSearch();
                  },
                  controller: _jobQueryController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Job title or keyword',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 1,
                child: TextField(
                  onSubmitted: (value) {
                    _triggerSearch();
                  },
                  controller: _locationController,
                  onChanged: _onLocationChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Location',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.location_on, color: Colors.white70),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _triggerSearch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1E3A8A),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Search', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildFilterRow(),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildTypeChip('All Types', null),
        _buildTypeChip('Full-time', JobType.fullTime),
        _buildTypeChip('Part-time', JobType.partTime),
        _buildTypeChip('Internship', JobType.internship),
        _buildWorkModelChip('All Modes', null),
        _buildWorkModelChip('Remote', WorkModel.remote),
        _buildWorkModelChip('Hybrid', WorkModel.hybrid),
      ],
    );
  }

  Widget _buildTypeChip(String label, JobType? value) {
    final isSelected = selectedTypeFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          selectedTypeFilter = value;
          filteredJobs = _buildFilteredJobs(allJobs);
        });
      },
      backgroundColor: Colors.white.withOpacity(0.15),
      selectedColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF1E3A8A) : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: Colors.white.withOpacity(0.2)),
    );
  }

  Widget _buildWorkModelChip(String label, WorkModel? value) {
    final isSelected = selectedWorkModelFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          selectedWorkModelFilter = value;
          filteredJobs = _buildFilteredJobs(allJobs);
        });
      },
      backgroundColor: Colors.white.withOpacity(0.15),
      selectedColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF1E3A8A) : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: Colors.white.withOpacity(0.2)),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.blue),
            SizedBox(height: 16),
            Text(
              'Loading jobs...',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: fetchJobs,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    if (allJobs.isEmpty) {
      return _buildEmptyState();
    }

    if (filteredJobs.isEmpty) {
      return _buildNoMatchesState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (infoMessage.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.withOpacity(0.5)),
            ),
            child: Text(
              infoMessage,
              style: const TextStyle(color: Colors.orangeAccent, fontSize: 13),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            'Found ${filteredJobs.length} of ${allJobs.length} job${allJobs.length == 1 ? '' : 's'}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final crossAxisCount = isWide ? 2 : 1;
              final mainAxisExtent = isWide ? 250.0 : 230.0;

              return GridView.builder(
                itemCount: filteredJobs.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  mainAxisExtent: mainAxisExtent,
                ),
                itemBuilder: (context, index) {
                  return _buildJobCard(filteredJobs[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard(JobListing job) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Job Title
          Text(
            job.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          
          // Company
          Row(
            children: [
              Icon(Icons.business, 
                color: Colors.white.withOpacity(0.6), 
                size: 14
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  job.company,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          
          // Location
          Row(
            children: [
              Icon(Icons.location_on, 
                color: Colors.white.withOpacity(0.6), 
                size: 14
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  job.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          
          // Employment Type
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${job.type.displayName} • ${job.workModel.displayName}',
              style: const TextStyle(
                color: Colors.blue,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Apply Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _openUrl(job.applyUrl),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text(
                'Apply Now',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.work_outline, color: Colors.white.withOpacity(0.3), size: 80),
          const SizedBox(height: 16),
          const Text(
            'No current jobs available',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No current jobs available that matches your skills and interests.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: fetchJobs,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMatchesState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.filter_alt_off, color: Colors.white.withOpacity(0.35), size: 64),
          const SizedBox(height: 12),
          const Text(
            'No current jobs available',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No current jobs available that matches your skills and interests.',
            style: TextStyle(color: Colors.white.withOpacity(0.6)),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
          webOnlyWindowName: '_self',
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open job application link')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error opening URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error opening link')),
        );
      }
    }
  }

  JobType _parseJobType(String rawType) {
    final value = rawType.toLowerCase();
    if (value.contains('part')) return JobType.partTime;
    if (value.contains('intern')) return JobType.internship;
    if (value.contains('contract')) return JobType.contract;
    if (value.contains('freelance')) return JobType.freelance;
    return JobType.fullTime;
  }

  WorkModel _parseWorkModel(String rawLocation) {
    final value = rawLocation.toLowerCase();
    if (value.contains('remote')) return WorkModel.remote;
    if (value.contains('hybrid')) return WorkModel.hybrid;
    return WorkModel.onSite;
  }

  DateTime _parsePostedDate(dynamic rawDate) {
    if (rawDate is String && rawDate.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(rawDate.trim());
      if (parsed != null) return parsed;
    }
    return DateTime.now();
  }
}
