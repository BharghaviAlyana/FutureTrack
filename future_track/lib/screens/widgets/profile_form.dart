import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../firebase_config.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/career_service.dart';
import '../../services/database_service.dart';

// Helper: convert dynamic-key maps (LinkedHashMap) returned by the Realtime DB
// into Map<String, dynamic> recursively.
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

class ProfileForm extends StatefulWidget {
  final VoidCallback? onProfileSaved;
  final VoidCallback? onNavigateToCareerPaths;

  const ProfileForm({Key? key, this.onProfileSaved, this.onNavigateToCareerPaths}) : super(key: key);

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final _scrollKey = GlobalKey();

  // Controllers
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _genderController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _photoUrlController = TextEditingController();
  final _resumeLinkController = TextEditingController();
  final _schoolInstituteController = TextEditingController();
  final _schoolBoardController = TextEditingController();
  final _schoolPercentageController = TextEditingController();
  final _interInstituteController = TextEditingController();
  final _interBranchController = TextEditingController();
  final _interPercentageController = TextEditingController();
  final _collegeInstituteController = TextEditingController();
  final _collegeBranchController = TextEditingController();
  final _collegeDegreeController = TextEditingController();
  final _collegeCGPAController = TextEditingController();
  final _companyController = TextEditingController();
  final _experienceController = TextEditingController();
  final _roleController = TextEditingController();

  final _skillController = TextEditingController();
  List<String> skills = [];

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Use the database service singleton
    final ref = DatabaseService.instance.userProfile(user.uid);
    final snapshot = await ref.get();

    if (snapshot.exists) {
      final raw = snapshot.value;
      final data = raw is Map ? _convertMap(raw) : <String, dynamic>{};

      setState(() {
        _firstNameController.text = data['firstName'] ?? '';
        _middleNameController.text = data['middleName'] ?? '';
        _lastNameController.text = data['lastName'] ?? '';
        _ageController.text = data['age'] ?? '';
        _genderController.text = data['gender'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _emailController.text = data['email'] ?? '';
        _photoUrlController.text = data['photoUrl'] ?? '';
        _resumeLinkController.text = data['resumeLink'] ?? '';

  // Education
  final education = (data['education'] as Map<String, dynamic>?) ?? {};
  final schooling = (education['schooling'] as Map<String, dynamic>?) ?? {};
  final inter = (education['intermediate'] as Map<String, dynamic>?) ?? {};
  final college = (education['college'] as Map<String, dynamic>?) ?? {};

        _schoolInstituteController.text = schooling['instituteName'] ?? '';
        _schoolBoardController.text = schooling['boardOrDegree'] ?? '';
        _schoolPercentageController.text = schooling['percentageOrCGPA'] ?? '';
        _interInstituteController.text = inter['instituteName'] ?? '';
        _interBranchController.text = inter['branchOrStudy'] ?? '';
        _interPercentageController.text = inter['percentageOrCGPA'] ?? '';
        _collegeInstituteController.text = college['instituteName'] ?? '';
        _collegeDegreeController.text = college['boardOrDegree'] ?? '';
        _collegeBranchController.text = college['branchOrStudy'] ?? '';
        _collegeCGPAController.text = college['percentageOrCGPA'] ?? '';

  // Job
  final job = (data['job'] as Map<String, dynamic>?) ?? {};
        _companyController.text = job['company'] ?? '';
        _experienceController.text = job['experience'] ?? '';
        _roleController.text = job['role'] ?? '';

        // Skills
        final rawSkills = data['skills'];
        if (rawSkills is List) {
          skills = rawSkills.map((e) => e.toString()).toList();
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields before saving.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validate mandatory fields
    if (_resumeLinkController.text.trim().isEmpty) {
      _showValidationError('Resume link is required for career analysis');
      return;
    }

    if (_collegeInstituteController.text.trim().isEmpty || 
        _collegeBranchController.text.trim().isEmpty) {
      _showValidationError('College education details are required');
      return;
    }

    if (skills.isEmpty) {
      _showValidationError('At least one skill is required');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

  setState(() => _loading = true);

    final profileData = {
      'firstName': _firstNameController.text.trim(),
      'middleName': _middleNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'age': _ageController.text.trim(),
      'gender': _genderController.text.trim(),
      'phone': _phoneController.text.trim(),
      'email': _emailController.text.trim(),
      'photoUrl': _photoUrlController.text.trim(),
      'resumeLink': _resumeLinkController.text.trim(),
      'education': {
        'schooling': {
          'instituteName': _schoolInstituteController.text.trim(),
          'boardOrDegree': _schoolBoardController.text.trim(),
          'percentageOrCGPA': _schoolPercentageController.text.trim(),
        },
        'intermediate': {
          'instituteName': _interInstituteController.text.trim(),
          'branchOrStudy': _interBranchController.text.trim(),
          'percentageOrCGPA': _interPercentageController.text.trim(),
        },
        'college': {
          'instituteName': _collegeInstituteController.text.trim(),
          'branchOrStudy': _collegeBranchController.text.trim(),
          'boardOrDegree': _collegeDegreeController.text.trim(),
          'percentageOrCGPA': _collegeCGPAController.text.trim(),
        },
      },
      'job': {
        'company': _companyController.text.trim(),
        'experience': _experienceController.text.trim(),
        'role': _roleController.text.trim(),
      },
      'skills': skills,
      'timestamp': DateTime.now().toIso8601String(),
    };

    try {
      final ref = DatabaseService.instance.userProfile(user.uid);
      await ref.set(profileData);

      // Generate career suggestions based on the saved profile and persist them
      try {
        final suggestions = await CareerService.generateSuggestions(profileData);
        await CareerService.saveSuggestionsForUser(user.uid, suggestions);
      } catch (e) {
        // Non-fatal: suggestions generation failed
        debugPrint('Career suggestions generation failed: $e');
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully!')),
        );

        // Navigate to Career Paths section using callback
        if (widget.onNavigateToCareerPaths != null) {
          widget.onNavigateToCareerPaths!();
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e')),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: _scrollKey,
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mandatory Fields Notice
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Fields marked with * are mandatory for career analysis',
                      style: TextStyle(
                        color: Colors.orange.shade300,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            _buildSectionCard("Personal Details", [
              _buildTextField(_firstNameController, "First Name", true),
              _buildTextField(_middleNameController, "Middle Name", false),
              _buildTextField(_lastNameController, "Last Name", true),
              _buildTextField(_ageController, "Age", false, keyboardType: TextInputType.number),
              _buildTextField(_genderController, "Gender", false),
              _buildTextField(_phoneController, "Phone", true, keyboardType: TextInputType.phone),
              _buildTextField(_emailController, "Email", true, keyboardType: TextInputType.emailAddress),
            ], Icons.person),

            _buildSectionCard("Important Documents", [
              _buildTextField(_photoUrlController, "Photo URL", false),
              _buildTextField(_resumeLinkController, "Resume Link", true, isMandatory: true),
            ], Icons.description, isMandatory: true),

            _buildSectionCard("Education - School (10th Grade)", [
              _buildTextField(_schoolInstituteController, "School Name", false),
              _buildTextField(_schoolBoardController, "Board/Education System", false),
              _buildTextField(_schoolPercentageController, "Percentage/Grade", false),
            ], Icons.school),

            _buildSectionCard("Education - Intermediate (12th Grade)", [
              _buildTextField(_interInstituteController, "College/School Name", false),
              _buildTextField(_interBranchController, "Stream/Branch", false),
              _buildTextField(_interPercentageController, "Percentage/Grade", false),
            ], Icons.school),

            _buildSectionCard("Higher Education - College/University", [
              _buildTextField(_collegeInstituteController, "Institution Name", true, isMandatory: true),
              _buildTextField(_collegeDegreeController, "Degree Type", false),
              _buildTextField(_collegeBranchController, "Branch/Major", true, isMandatory: true),
              _buildTextField(_collegeCGPAController, "CGPA/Percentage", false),
            ], Icons.account_balance, isMandatory: true),

            _buildSectionCard("Professional Experience (Optional)", [
              _buildTextField(_companyController, "Company Name", false),
              _buildTextField(_experienceController, "Experience Duration", false),
              _buildTextField(_roleController, "Job Role/Position", false),
            ], Icons.work),

            _buildSkillSection(),

            const SizedBox(height: 24),
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> fields, IconData icon, {bool isMandatory = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMandatory 
              ? Colors.orange.withOpacity(0.3) 
              : Colors.deepPurpleAccent.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon, 
                  color: isMandatory ? Colors.orange : Colors.deepPurpleAccent, 
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isMandatory ? Colors.orange : Colors.deepPurpleAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isMandatory)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Required',
                      style: TextStyle(
                        color: Colors.orange.shade300,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            ...fields,
          ],
        ),
      ),
    );
  }

  Widget _buildSkillSection() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: Colors.orange, size: 24),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Skills & Expertise',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Required',
                    style: TextStyle(
                      color: Colors.orange.shade300,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSkillInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurpleAccent, Colors.indigoAccent],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurpleAccent.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        icon: _loading
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.save_rounded, size: 20),
        label: Text(
          _loading ? "Saving Profile..." : "Save Profile & Continue",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _loading ? null : _saveProfile,
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, bool required,
      {TextInputType keyboardType = TextInputType.text, bool isMandatory = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: keyboardType,
        validator: (required || isMandatory) 
            ? (val) => val!.isEmpty ? '$label is required' : null 
            : null,
        decoration: InputDecoration(
          labelText: '${label}${(required || isMandatory) ? ' *' : ''}',
          labelStyle: TextStyle(
            color: (required || isMandatory) ? Colors.orange.shade300 : Colors.white70,
          ),
          filled: true,
          fillColor: const Color(0xFF2A2A2A),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: (required || isMandatory) 
                  ? Colors.orange.withOpacity(0.3) 
                  : Colors.white.withOpacity(0.1),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: (required || isMandatory) ? Colors.orange : Colors.deepPurpleAccent,
              width: 2,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          prefixIcon: _getFieldIcon(label, required || isMandatory),
        ),
      ),
    );
  }

  Widget? _getFieldIcon(String label, bool isMandatory) {
    IconData? iconData;
    Color iconColor = isMandatory ? Colors.orange : Colors.deepPurpleAccent;
    
    if (label.toLowerCase().contains('name')) iconData = Icons.person_outline;
    else if (label.toLowerCase().contains('age')) iconData = Icons.cake_outlined;
    else if (label.toLowerCase().contains('gender')) iconData = Icons.wc_outlined;
    else if (label.toLowerCase().contains('phone')) iconData = Icons.phone_outlined;
    else if (label.toLowerCase().contains('email')) iconData = Icons.email_outlined;
    else if (label.toLowerCase().contains('photo')) iconData = Icons.photo_camera_outlined;
    else if (label.toLowerCase().contains('resume')) iconData = Icons.description_outlined;
    else if (label.toLowerCase().contains('school') || label.toLowerCase().contains('institute')) iconData = Icons.school_outlined;
    else if (label.toLowerCase().contains('board') || label.toLowerCase().contains('degree')) iconData = Icons.school_outlined;
    else if (label.toLowerCase().contains('percentage') || label.toLowerCase().contains('cgpa')) iconData = Icons.grade_outlined;
    else if (label.toLowerCase().contains('branch') || label.toLowerCase().contains('stream')) iconData = Icons.psychology_outlined;
    else if (label.toLowerCase().contains('company')) iconData = Icons.business_outlined;
    else if (label.toLowerCase().contains('experience')) iconData = Icons.work_history_outlined;
    else if (label.toLowerCase().contains('role')) iconData = Icons.badge_outlined;

    return iconData != null 
        ? Icon(iconData, color: iconColor.withOpacity(0.7), size: 20)
        : null;
  }

  Widget _buildSkillInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _skillController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Enter a skill (e.g., Flutter, Python, Design)",
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.orange.withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.orange, width: 2),
                  ),
                  prefixIcon: Icon(
                    Icons.psychology_outlined, 
                    color: Colors.orange.withOpacity(0.7), 
                    size: 20,
                  ),
                ),
                onFieldSubmitted: (value) => _addSkill(),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange, Colors.deepOrange],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                onPressed: _addSkill,
                tooltip: 'Add Skill',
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
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Please add at least one skill for better career recommendations',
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
            spacing: 8,
            runSpacing: 8,
            children: skills
                .map((skill) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.deepOrange, Colors.orange],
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            skill,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => setState(() => skills.remove(skill)),
                            child: Icon(
                              Icons.close_rounded,
                              color: Colors.white.withOpacity(0.8),
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
      ],
    );
  }

  void _addSkill() {
    if (_skillController.text.trim().isNotEmpty) {
      final skill = _skillController.text.trim();
      if (!skills.contains(skill)) {
        setState(() {
          skills.add(skill);
          _skillController.clear();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This skill is already added'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }
}
