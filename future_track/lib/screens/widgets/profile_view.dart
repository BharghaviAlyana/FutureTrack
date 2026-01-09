import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../firebase_config.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import '../../services/database_service.dart';

// Helper: convert dynamic-key maps returned by the Firebase SDK (LinkedHashMap)
// into Map<String, dynamic> recursively so the UI can safely index fields.
Map<String, dynamic> _convertMap(dynamic raw) {
  if (raw is Map) {
    return raw.map((k, v) {
      final value = (v is Map)
          ? _convertMap(v)
          : (v is List ? v.map((e) => e is Map ? _convertMap(e) : e).toList() : v);
      return MapEntry(k.toString(), value);
    });
  }
  return <String, dynamic>{};
}

class ProfileView extends StatelessWidget {
  final VoidCallback? onEdit;
  final VoidCallback? onNavigateToCareerPaths;
  
  const ProfileView({Key? key, this.onEdit, this.onNavigateToCareerPaths}) : super(key: key);

  // Helper to safely get nested fields
  dynamic _getField(Map<String, dynamic> src, List<String> path) {
    dynamic cur = src;
    for (final seg in path) {
      if (cur == null || cur is! Map) return null;
      cur = cur[seg];
    }
    return cur;
  }

  String _formatEducation(Map<String, dynamic> eduData) {
    final institute = eduData['instituteName'] ?? 'Not specified';
    final boardOrDegree = eduData['boardOrDegree'] ?? '';
    final branch = eduData['branchOrStudy'] ?? '';
    final percentage = eduData['percentageOrCGPA'] ?? '';
    
    String details = institute;
    if (boardOrDegree.isNotEmpty) details += "\n$boardOrDegree";
    if (branch.isNotEmpty) details += "\nBranch: $branch";
    if (percentage.isNotEmpty) details += "\nScore: $percentage";
    return details;
  }

  void _launchURL(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(
          child: Text('Please log in first',
              style: TextStyle(color: Colors.white70)));
    }

    // --- Use the database service singleton ---
    final DatabaseReference ref = DatabaseService.instance.userProfile(user.uid);

    return StreamBuilder<DatabaseEvent>(
      stream: ref.onValue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
        }

        if (!snapshot.hasData ||
            snapshot.data?.snapshot.value == null) {
          return _buildEmptyState();
        }

        // Safely convert the dynamic map structure returned by the realtime DB
        // into a Map<String, dynamic> with nested maps converted too.
        final raw = snapshot.data!.snapshot.value;
        final data = raw is Map ? _convertMap(raw) : <String, dynamic>{};
        return _buildProfileContent(context, data);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_outline, size: 64, color: Colors.deepPurpleAccent.withOpacity(0.7)),
            const SizedBox(height: 16),
            const Text(
              'No Profile Found',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please edit your profile to add your personal information, education details, and skills.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit),
              label: const Text('Create Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurpleAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, Map<String, dynamic> data) {
    final String photoUrl = data['photoUrl'] ?? '';
    final String resumeLink = data['resumeLink'] ?? '';
    final String firstName = data['firstName'] ?? '';
    final String middleName = data['middleName'] ?? '';
    final String lastName = data['lastName'] ?? '';
    final String fullName = '$firstName $middleName $lastName'.trim();

    final schoolingData = (_getField(data, ['education', 'schooling']) as Map<String, dynamic>?) ?? {};
    final intermediateData = (_getField(data, ['education', 'intermediate']) as Map<String, dynamic>?) ?? {};
    final collegeData = (_getField(data, ['education', 'college']) as Map<String, dynamic>?) ?? {};
    final jobData = (data['job'] as Map<String, dynamic>?) ?? {};
    final skillsList = (data['skills'] as List?)?.map((e) => e.toString()).toList() ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Professional Header Section
        _buildHeaderCard(context, fullName, photoUrl, data),
        const SizedBox(height: 16),

        // Contact Information
        _buildContactCard(context, data),
        const SizedBox(height: 16),

        // Resume Section
        if (resumeLink.isNotEmpty) ...[
          _buildResumeCard(context, resumeLink),
          const SizedBox(height: 16),
        ],

        // Education Timeline
        _buildEducationSection(schoolingData, intermediateData, collegeData),
        const SizedBox(height: 16),

        // Professional Experience
        if (jobData.isNotEmpty && (jobData['company']?.isNotEmpty == true)) ...[
          _buildExperienceCard(jobData),
          const SizedBox(height: 16),
        ],

        // Skills Section
        _buildSkillsCard(skillsList),
        const SizedBox(height: 20),

        // Action Buttons
        _buildActionButtons(context),
      ],
    );
  }

  Widget _buildHeaderCard(BuildContext context, String fullName, String photoUrl, Map<String, dynamic> data) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.deepPurpleAccent.withOpacity(0.8),
            Colors.indigoAccent.withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurpleAccent.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white.withOpacity(0.2),
                backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                child: photoUrl.isEmpty
                    ? const Icon(Icons.person, size: 50, color: Colors.white)
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            fullName.isNotEmpty ? fullName : 'Your Name',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          if (data['age']?.toString().isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              'Age: ${data['age']}${data['gender']?.toString().isNotEmpty == true ? ' • ${data['gender']}' : ''}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, Map<String, dynamic> data) {
    final phone = data['phone']?.toString() ?? '';
    final email = data['email']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.contact_mail, color: Colors.deepPurpleAccent, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Contact Information',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (phone.isNotEmpty)
            _buildContactItem(
              context,
              Icons.phone,
              'Phone',
              phone,
              onTap: () => _copyToClipboard(context, phone, 'Phone number'),
            ),
          if (email.isNotEmpty)
            _buildContactItem(
              context,
              Icons.email,
              'Email',
              email,
              onTap: () => _copyToClipboard(context, email, 'Email address'),
            ),
        ],
      ),
    );
  }

  Widget _buildContactItem(BuildContext context, IconData icon, String label, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A2A),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.deepPurpleAccent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.copy, color: Colors.white.withOpacity(0.5), size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResumeCard(BuildContext context, String resumeLink) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description, color: Colors.blue, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Resume',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => _launchURL(resumeLink),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.open_in_new, color: Colors.blue, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'View Resume',
                      style: TextStyle(
                        color: Colors.blue.shade300,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: Colors.blue.withOpacity(0.7), size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEducationSection(Map<String, dynamic> schooling, Map<String, dynamic> intermediate, Map<String, dynamic> college) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.school, color: Colors.green, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Education',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildEducationItem('10th Grade / Schooling', schooling, Icons.school),
          _buildEducationItem('12th Grade / Intermediate', intermediate, Icons.school),
          _buildEducationItem('College / Degree', college, Icons.account_balance),
        ],
      ),
    );
  }

  Widget _buildEducationItem(String title, Map<String, dynamic> eduData, IconData icon) {
    final hasData = eduData.isNotEmpty && eduData['instituteName']?.toString().isNotEmpty == true;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasData ? Colors.green.withOpacity(0.3) : Colors.orange.withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: hasData ? Colors.green : Colors.orange,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: hasData ? Colors.white : Colors.orange,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (hasData)
              Text(
                _formatEducation(eduData),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 13,
                  height: 1.4,
                ),
              )
            else
              Text(
                'Not provided - Please update your profile',
                style: TextStyle(
                  color: Colors.orange.withOpacity(0.8),
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExperienceCard(Map<String, dynamic> jobData) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.work, color: Colors.purple, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Professional Experience',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (jobData['role']?.toString().isNotEmpty == true)
                  Text(
                    jobData['role'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (jobData['company']?.toString().isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    jobData['company'],
                    style: TextStyle(
                      color: Colors.purple.shade300,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (jobData['experience']?.toString().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.schedule, color: Colors.white.withOpacity(0.7), size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Experience: ${jobData['experience']}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillsCard(List<String> skills) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepOrange.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology, color: Colors.deepOrange, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Skills & Expertise',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (skills.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No skills added yet. Please update your profile to add your skills.',
                      style: TextStyle(
                        color: Colors.orange.shade300,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: skills
                  .map((skill) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.deepOrange.withOpacity(0.8),
                              Colors.orange.withOpacity(0.6),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.deepOrange.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          skill,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit),
            label: const Text('Edit Profile'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurpleAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              if (onNavigateToCareerPaths != null) {
                onNavigateToCareerPaths!();
              }
            },
            icon: const Icon(Icons.trending_up),
            label: const Text('Career Paths'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.deepPurpleAccent,
              side: const BorderSide(color: Colors.deepPurpleAccent),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}