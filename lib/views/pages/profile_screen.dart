import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/theme_colors.dart';
import 'profile_provider.dart';
import 'user_model.dart';

/// Profile screen for viewing and editing user profile
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize profile when screen loads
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
            colors: [ThemeColors.lighterBlue, ThemeColors.white],
          ),
        ),
        child: SafeArea(
          child: Consumer<ProfileProvider>(
            builder: (context, profileProvider, child) {
              // Handle error messages
              if (profileProvider.errorMessage != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _showMessage(profileProvider.errorMessage!, isError: true);
                  profileProvider.clearError();
                });
              }

              // Show loading screen
              if (profileProvider.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: ThemeColors.primaryBlue,
                    strokeWidth: 3,
                  ),
                );
              }

              // Update name controller when user data changes
              final user = profileProvider.userModel;
              if (user != null && _nameController.text != user.name) {
                _nameController.text = user.name;
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    // Header Section
                    _buildHeaderSection(),
                    const SizedBox(height: 40),

                    // Profile Card
                    _buildProfileCard(user, profileProvider),
                    const SizedBox(height: 30),

                    // Sign Out Button
                    _buildSignOutButton(profileProvider),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Build header section with title and icon
  Widget _buildHeaderSection() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: ThemeColors.yellow,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: ThemeColors.yellow.withOpacity(0.4),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.person,
            color: ThemeColors.white,
            size: 28,
          ),
        ),
        const SizedBox(width: 20),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الملف الشخصي',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: ThemeColors.darkGrey,
              ),
            ),
            Text(
              'إدارة بياناتك الشخصية',
              style: TextStyle(
                fontSize: 16,
                color: ThemeColors.grey,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Build main profile card
  Widget _buildProfileCard(UserModel? user, ProfileProvider provider) {
    return Card(
      elevation: 15,
      shadowColor: ThemeColors.primaryBlue.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ThemeColors.white,
              ThemeColors.lighterBlue.withOpacity(0.2),
            ],
          ),
        ),
        child: Column(
          children: [
            // Profile Image Section
            _buildProfileImageSection(user, provider),
            const SizedBox(height: 35),

            // Profile Form
            _buildProfileForm(user, provider),
          ],
        ),
      ),
    );
  }

  /// Build profile image section with upload functionality
  Widget _buildProfileImageSection(UserModel? user, ProfileProvider provider) {
    return Stack(
      children: [
        GestureDetector(
          onTap: provider.isUpdating ? null : () => _handleImageUpload(provider),
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ThemeColors.primaryBlue, width: 5),
              boxShadow: [
                BoxShadow(
                  color: ThemeColors.primaryBlue.withOpacity(0.4),
                  blurRadius: 25,
                  offset: const Offset(0, 15),
                ),
              ],
            ),
            child: ClipOval(
              child: _buildProfileImage(user),
            ),
          ),
        ),

        // Edit Icon
        Positioned(
          bottom: 10,
          right: 10,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ThemeColors.yellow,
              shape: BoxShape.circle,
              border: Border.all(color: ThemeColors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: ThemeColors.yellow.withOpacity(0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.camera_alt,
              color: ThemeColors.white,
              size: 20,
            ),
          ),
        ),

        // Loading Overlay
        if (provider.isUpdating)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: CircularProgressIndicator(
                  color: ThemeColors.white,
                  strokeWidth: 4,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Build profile image content
  Widget _buildProfileImage(UserModel? user) {
    if (user?.profileImageUrl != null) {
      return CachedNetworkImage(
        imageUrl: user!.profileImageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: ThemeColors.lighterBlue,
          child: const Icon(
            Icons.person,
            size: 75,
            color: ThemeColors.primaryBlue,
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: ThemeColors.lighterBlue,
          child: const Icon(
            Icons.person,
            size: 75,
            color: ThemeColors.primaryBlue,
          ),
        ),
      );
    } else {
      return Container(
        color: ThemeColors.lighterBlue,
        child: const Icon(
          Icons.person,
          size: 75,
          color: ThemeColors.primaryBlue,
        ),
      );
    }
  }

  /// Build profile form with name and phone fields
  Widget _buildProfileForm(UserModel? user, ProfileProvider provider) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Name Field
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'الاسم',
              labelStyle: const TextStyle(color: ThemeColors.grey),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ThemeColors.yellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.person,
                  color: ThemeColors.white,
                  size: 22,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: ThemeColors.lighterBlue),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: ThemeColors.primaryBlue, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: ThemeColors.error),
              ),
              filled: true,
              fillColor: ThemeColors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
            ),
            validator: provider.validateName,
            enabled: !provider.isUpdating,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 25),

          // Phone Field (Read-only)
          TextFormField(
            initialValue: user?.phoneNumber ?? '',
            decoration: InputDecoration(
              labelText: 'رقم الهاتف',
              labelStyle: const TextStyle(color: ThemeColors.grey),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ThemeColors.grey,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.phone,
                  color: ThemeColors.white,
                  size: 22,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: ThemeColors.lightGrey),
              ),
              filled: true,
              fillColor: ThemeColors.lightGrey,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
              suffixIcon: const Icon(
                Icons.verified,
                color: ThemeColors.success,
                size: 24,
              ),
            ),
            enabled: false,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 35),

          // Update Button
          _buildUpdateButton(provider),
        ],
      ),
    );
  }

  /// Build update profile button
  Widget _buildUpdateButton(ProfileProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: provider.isUpdating ? null : () => _handleProfileUpdate(provider),
        style: ElevatedButton.styleFrom(
          backgroundColor: ThemeColors.primaryBlue,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 10,
          shadowColor: ThemeColors.primaryBlue.withOpacity(0.5),
        ),
        child: provider.isUpdating
            ? const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            color: ThemeColors.white,
            strokeWidth: 3,
          ),
        )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.save, color: ThemeColors.white, size: 24),
            SizedBox(width: 15),
            Text(
              'تحديث الملف الشخصي',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ThemeColors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build sign out button
  Widget _buildSignOutButton(ProfileProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: OutlinedButton(
        onPressed: () => _showSignOutDialog(provider),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: ThemeColors.error, width: 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout, color: ThemeColors.error, size: 24),
            SizedBox(width: 15),
            Text(
              'تسجيل الخروج',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ThemeColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Event Handlers

  /// Handle profile name update
  Future<void> _handleProfileUpdate(ProfileProvider provider) async {
    if (_formKey.currentState?.validate() ?? false) {
      final success = await provider.updateProfileName(_nameController.text.trim());
      if (success && mounted) {
        _showMessage('تم تحديث الملف الشخصي بنجاح', isError: false);
      }
    }
  }

  /// Handle profile image upload
  Future<void> _handleImageUpload(ProfileProvider provider) async {
    final success = await provider.uploadProfileImage();
    if (success && mounted) {
      _showMessage('تم تحديث الصورة الشخصية بنجاح', isError: false);
    }
  }

  /// Show sign out confirmation dialog
  void _showSignOutDialog(ProfileProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'تسجيل الخروج',
          style: TextStyle(
            color: ThemeColors.darkGrey,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: const Text(
          'هل أنت متأكد من تسجيل الخروج من التطبيق؟',
          style: TextStyle(color: ThemeColors.grey, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'إلغاء',
              style: TextStyle(color: ThemeColors.grey, fontSize: 16),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              provider.signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'تسجيل الخروج',
              style: TextStyle(color: ThemeColors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  /// Show message via SnackBar
  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: ThemeColors.white, fontSize: 16),
        ),
        backgroundColor: isError ? ThemeColors.error : ThemeColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
