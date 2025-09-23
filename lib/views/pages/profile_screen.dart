import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:refq_app/views/pages/profile_provider.dart';
import 'package:refq_app/views/pages/user_model.dart';

// ألوان التطبيق
class AppColors {
  static const Color lightBlue = Color(0xFFAEE1F9);
  static const Color primaryBlue = Color(0xFF4A90E2);
  static const Color yellow = Color(0xFFF9D648);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF757575);
  static const Color darkGrey = Color(0xFF424242);
  static const Color lightGrey = Color(0xFFF5F5F5);
  static const Color error = Color(0xFFE74C3C);
  static const Color success = Color(0xFF27AE60);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // تأكد من جلب بيانات المستخدم عند فتح الشاشة
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().initializeProfile();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.lightBlue, AppColors.white],
          ),
        ),
        child: SafeArea(
          child: Consumer<ProfileProvider>(
            builder: (context, provider, child) {
              // عرض رسالة الخطأ أو النجاح عند الحاجة
              if (provider.errorMessage != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _showMessage(provider.errorMessage!, isError: true);
                  provider.clearMessages();
                });
              } else if (provider.successMessage != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _showMessage(provider.successMessage!);
                  provider.clearMessages();
                });
              }

              // عرض مؤشر التحميل
              if (provider.isLoading && provider.userModel == null) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryBlue,
                    strokeWidth: 3,
                  ),
                );
              }

              // تحديث حقل الاسم ببيانات المستخدم
              final user = provider.userModel;
              if (user != null && _nameController.text.isEmpty) {
                _nameController.text = user.name;
              }

              // بناء واجهة المستخدم الرئيسية
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildHeaderSection(),
                    const SizedBox(height: 40),
                    _buildProfileCard(user, provider),
                    const SizedBox(height: 30),
                    _buildSignOutButton(provider), // زر تسجيل الخروج
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // --- Widgets البناء ---

  Widget _buildHeaderSection() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.yellow,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: AppColors.yellow.withOpacity(0.4),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.person, color: AppColors.white, size: 28),
        ),
        const SizedBox(width: 20),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الملف الشخصي',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.darkGrey),
            ),
            Text(
              'إدارة بياناتك الشخصية',
              style: TextStyle(fontSize: 16, color: AppColors.grey),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileCard(UserModel? user, ProfileProvider provider) {
    return Card(
      elevation: 15,
      shadowColor: AppColors.primaryBlue.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.white, AppColors.lightBlue.withOpacity(0.2)],
          ),
        ),
        child: Column(
          children: [
            _buildProfileImageSection(user, provider),
            const SizedBox(height: 35),
            _buildProfileForm(user, provider),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileImageSection(UserModel? user, ProfileProvider provider) {
    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: provider.isUpdating ? null : () => _handleImageUpload(provider),
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBlue, width: 5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withOpacity(0.4),
                  blurRadius: 25,
                  offset: const Offset(0, 15),
                ),
              ],
            ),
            child: ClipOval(child: _buildProfileImage(user)),
          ),
        ),
        Positioned(
          bottom: 10,
          right: 10,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.yellow,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 4),
            ),
            child: const Icon(Icons.camera_alt, color: AppColors.white, size: 20),
          ),
        ),
        if (provider.isUpdating)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 4),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProfileImage(UserModel? user) {
    if (user?.profileImageUrl != null && user!.profileImageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: user.profileImageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
        errorWidget: (context, url, error) => const Icon(Icons.person, size: 75, color: AppColors.primaryBlue),
      );
    } else {
      return Container(
        color: AppColors.lightBlue,
        child: const Icon(Icons.person, size: 75, color: AppColors.primaryBlue),
      );
    }
  }

  Widget _buildProfileForm(UserModel? user, ProfileProvider provider) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameController,
            decoration: _inputDecoration('الاسم', Icons.person),
            validator: (value) => value!.isEmpty ? 'الرجاء إدخال الاسم' : null,
            enabled: !provider.isUpdating,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 25),
          TextFormField(
            initialValue: user?.phoneNumber ?? 'غير متوفر',
            decoration: _inputDecoration('رقم الهاتف', Icons.phone),
            enabled: false,
            style: const TextStyle(fontSize: 16, color: AppColors.grey),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              elevation: 8,
            ),
            onPressed: provider.isUpdating ? null : () {
              if (_formKey.currentState!.validate()) {
                // استدعاء دالة تحديث الاسم من الـ Provider
                provider.updateProfileName(_nameController.text.trim());
              }
            },
            child: Text(provider.isUpdating ? 'جاري الحفظ...' : 'حفظ التغييرات', style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  // --- الدوال المساعدة (Helper Methods) ---

  // هذه الدالة تم إنشاؤها لتقليل التكرار في تصميم حقول الإدخال
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.grey),
      prefixIcon: Container(
        margin: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.yellow,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.white, size: 22),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.lightBlue),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.primaryBlue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
    );
  }

  // دالة لعرض رسائل للمستخدم
  void _showMessage(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.success,
        ),
      );
    }
  }

  // دالة لرفع الصور
  void _handleImageUpload(ProfileProvider provider) {
    provider.uploadProfileImage();
  }

  // ويدجت لزر تسجيل الخروج
  Widget _buildSignOutButton(ProfileProvider provider) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.error,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
      ),
      onPressed: () {
        // استدعاء دالة تسجيل الخروج من الـ Provider
        provider.signOut();
      },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.logout),
          SizedBox(width: 8),
          Text(
            'تسجيل الخروج',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
