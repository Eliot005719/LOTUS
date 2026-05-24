import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_page.dart';

/// =======================================================
/// MODEL
/// =======================================================
class StudentProfile {
  final String fullName;
  final String motherName;
  final String fatherName;
  final String studentClass;
  final String section;
  final String mobileNumber;
  final String email;
  final String category;
  final String? profileImage;
  final List<String> subjects;

  const StudentProfile({
    required this.fullName,
    required this.motherName,
    required this.fatherName,
    required this.studentClass,
    required this.section,
    required this.mobileNumber,
    required this.email,
    required this.category,
    this.profileImage,
    required this.subjects,
  });

  factory StudentProfile.empty({String email = ''}) {
    return StudentProfile(
      fullName: '',
      motherName: '',
      fatherName: '',
      studentClass: '',
      section: '',
      mobileNumber: '',
      email: email,
      category: '',
      subjects: const [],
    );
  }

  factory StudentProfile.fromMap(Map<String, dynamic> map) {
    // Handle Supabase join (can be Map or List depending on relationship)
    dynamic rawClassRoom = map['class_rooms'];
    Map<String, dynamic>? classRoom;
    
    if (rawClassRoom is List && rawClassRoom.isNotEmpty) {
      classRoom = rawClassRoom.first as Map<String, dynamic>;
    } else if (rawClassRoom is Map<String, dynamic>) {
      classRoom = rawClassRoom;
    }

    return StudentProfile(
      fullName: map['full_name'] ?? map['username'] ?? '',
      motherName: map['mother_name'] ?? '',
      fatherName: map['father_name'] ?? '',
      studentClass: (classRoom?['name'] ?? '').toString(),
      section: (classRoom?['section'] ?? '').toString(),
      mobileNumber: map['mobile_number'] ?? '',
      email: map['email'] ?? '',
      category: map['category'] ?? '',
      profileImage: map['profile_image'],
      subjects: _readSubjects(map['subjects']),
    );
  }

  static List<String> _readSubjects(dynamic value) {
    if (value is List) {
      return value.map((subject) => subject.toString()).toList();
    }
    return const [];
  }

  Map<String, dynamic> toMap({
    required String userId,
    required String authEmail,
  }) {
    return {
      'id': userId,
      'username': fullName.trim().isEmpty ? authEmail : fullName.trim(),
      'full_name': fullName.trim(),
      'mother_name': motherName.trim(),
      'father_name': fatherName.trim(),
      'mobile_number': mobileNumber.trim(),
      'email': authEmail,
      'category': category.trim(),
      'subjects': subjects.map((subject) => subject.trim()).where((subject) => subject.isNotEmpty).toList(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _motherNameController = TextEditingController();
  final TextEditingController _fatherNameController = TextEditingController();
  final TextEditingController _studentClassController = TextEditingController();
  final TextEditingController _sectionController = TextEditingController();
  final TextEditingController _mobileNumberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final List<TextEditingController> _subjectControllers = [];

  StudentProfile student = StudentProfile.empty();
  bool _isLoading = true;
  bool _isUploading = false;
  String? _loadError;
  StreamSubscription<List<Map<String, dynamic>>>? _profileSubscription;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _fullNameController.dispose();
    _motherNameController.dispose();
    _fatherNameController.dispose();
    _studentClassController.dispose();
    _sectionController.dispose();
    _mobileNumberController.dispose();
    _emailController.dispose();
    _categoryController.dispose();
    _disposeSubjectControllers();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final User? user = _supabase.auth.currentUser;
      if (user == null) {
        throw StateError('Please log in again to view your profile.');
      }

      final Map<String, dynamic>? row = await _supabase
          .from('profiles')
          .select('*, class_rooms(name, section)')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (row != null) {
        final loadedProfile = StudentProfile.fromMap(row).copyWith(
          email: user.email ?? row['email'] ?? ''
        );
        setState(() {
          student = loadedProfile;
          _setControllersFromProfile(loadedProfile);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }

      _watchProfile(user.id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  void _watchProfile(String userId) {
    _profileSubscription?.cancel();
    _profileSubscription = _supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .listen((rows) async {
          if (!mounted || rows.isEmpty) return;
          // Re-fetch to get joined class data properly
          final Map<String, dynamic>? freshData = await _supabase
              .from('profiles')
              .select('*, class_rooms(name, section)')
              .eq('id', userId)
              .maybeSingle();

          if (freshData != null && mounted) {
             final updatedProfile = StudentProfile.fromMap(freshData).copyWith(
               email: _supabase.auth.currentUser?.email ?? freshData['email'] ?? '',
             );
             setState(() {
               student = updatedProfile;
               _setControllersFromProfile(updatedProfile);
             });
          }
        });
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      setState(() => _isUploading = true);

      final file = File(image.path);
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final userId = _supabase.auth.currentUser!.id;

      // Upload to storage
      await _supabase.storage
          .from('profile-images')
          .upload(fileName, file);

      // Get public URL
      final String imageUrl = _supabase.storage
          .from('profile-images')
          .getPublicUrl(fileName);

      // Update profile
      await _supabase
          .from('profiles')
          .update({'profile_image': imageUrl})
          .eq('id', userId);

      if (mounted) {
        _showMessage('Profile image updated successfully');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to upload image: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _setControllersFromProfile(StudentProfile profile) {
    _fullNameController.text = profile.fullName;
    _motherNameController.text = profile.motherName;
    _fatherNameController.text = profile.fatherName;
    _studentClassController.text = profile.studentClass;
    _sectionController.text = profile.section;
    _mobileNumberController.text = profile.mobileNumber;
    _emailController.text = profile.email;
    _categoryController.text = profile.category;

    _disposeSubjectControllers();
    final List<String> subjects = profile.subjects.isEmpty ? [''] : profile.subjects;
    for (final String subject in subjects) {
      _subjectControllers.add(TextEditingController(text: subject));
    }
  }

  void _disposeSubjectControllers() {
    for (final TextEditingController controller in _subjectControllers) {
      controller.dispose();
    }
    _subjectControllers.clear();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout() async {
    await _supabase.auth.signOut();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "My Profile",
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center, style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 14)),
              const SizedBox(height: 10),
              ElevatedButton(onPressed: _loadProfile, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 10),
          Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C72A8),
                  borderRadius: BorderRadius.circular(24),
                  image: student.profileImage != null && student.profileImage!.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(student.profileImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: student.profileImage == null || student.profileImage!.isEmpty
                    ? const Icon(Icons.person, size: 60, color: Colors.white)
                    : null,
              ),
              if (_isUploading)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _isUploading ? null : _pickAndUploadImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Color(0xFF5B5BD6),
                      shape: BoxShape.circle,
                      border: Border.all(color: isDark ? const Color(0xFF0F172A) : Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(student.fullName.isEmpty ? "Student Name" : student.fullName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 18),
          _sectionTitle("Personal Details"),
          _profileTile(icon: Icons.person_outline_rounded, title: "Full Name", value: student.fullName),
          _profileTile(icon: Icons.woman_2_outlined, title: "Mother Name", value: student.motherName),
          _profileTile(icon: Icons.man_2_outlined, title: "Father Name", value: student.fatherName),
          _profileTile(icon: Icons.phone_outlined, title: "Mobile Number", value: student.mobileNumber),
          _profileTile(icon: Icons.email_outlined, title: "Email", value: student.email),
          const SizedBox(height: 14),
          _sectionTitle("Academic Details"),
          _profileTile(icon: Icons.school_outlined, title: "Class", value: student.studentClass),
          _profileTile(icon: Icons.groups_outlined, title: "Section", value: student.section),
          _profileTile(icon: Icons.badge_outlined, title: "Category", value: student.category),
          const SizedBox(height: 14),
          _sectionTitle("Subjects"),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(children: student.subjects.isEmpty ? [_subjectTile(value: "None")] : student.subjects.map((s) => _subjectTile(value: s)).toList()),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text("Logout", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        children: [
          Align(alignment: Alignment.centerLeft, child: Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor.withValues(alpha: 0.9)))),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _profileTile({required IconData icon, required String title, required String value}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final subTextColor = isDark ? Colors.white60 : Colors.grey.shade600;
    final textColor = isDark ? Colors.white : Colors.black;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: subTextColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 11, color: subTextColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value.isEmpty || value == "null" ? "Not set" : value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjectTile({required String value}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? Colors.white : Colors.black;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFF5B5BD6), size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textColor))),
        ],
      ),
    );
  }
}

extension on StudentProfile {
  StudentProfile copyWith({String? fullName, String? motherName, String? fatherName, String? studentClass, String? section, String? mobileNumber, String? email, String? category, String? profileImage, List<String>? subjects}) {
    return StudentProfile(
      fullName: fullName ?? this.fullName,
      motherName: motherName ?? this.motherName,
      fatherName: fatherName ?? this.fatherName,
      studentClass: studentClass ?? this.studentClass,
      section: section ?? this.section,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      category: category ?? this.category,
      profileImage: profileImage ?? this.profileImage,
      subjects: subjects ?? this.subjects,
    );
  }
}
