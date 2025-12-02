import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:email_validator/email_validator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import '../../auth_services.dart';
import 'login_page.dart';
import 'services_page.dart';
import 'user_profile_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool isLoading = false;
  bool _isVolunteer = false;
  bool _isPetSitter = false;
  bool _isPasswordVisible = false;

  late AnimationController _controller;
  late Animation<double> _float1;
  late Animation<double> _float2;
  late Animation<double> _float3;
  late Animation<double> _float4;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _float1 = Tween<double>(begin: 0, end: 20).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _float2 = Tween<double>(begin: -15, end: 15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
    _float3 = Tween<double>(begin: -10, end: 25).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );
    _float4 = Tween<double>(begin: -20, end: 10).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutQuad),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    List<String> errors = [];

    if (value.length < 8) {
      errors.add('• At least 8 characters');
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      errors.add('• One uppercase letter (A-Z)');
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      errors.add('• One lowercase letter (a-z)');
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      errors.add('• One number (0-9)');
    }

    if (errors.isNotEmpty) {
      return 'Password must contain:\n${errors.join('\n')}';
    }

    return null;
  }

  Widget buildFloatingPaw({
    required double top,
    required double left,
    required Animation<double> animation,
    required double size,
    required double opacity,
  }) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Positioned(
          top: top + animation.value,
          left: left,
          child: Icon(
            Icons.pets,
            size: size,
            color: const Color(0xFF429FF2).withOpacity(opacity),
          ),
        );
      },
    );
  }

  void showCustomSnackBar(BuildContext context, String message,
      {bool isError = false, bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline
                  : isSuccess
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? Colors.red
            : isSuccess
            ? Colors.green
            : const Color(0xFF064273),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<bool> _showLocationConsentDialog() async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF429FF2).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.volunteer_activism,
                    color: Color(0xFF429FF2),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Become a Volunteer',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C1B4D),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Help save injured pets in your area!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildConsentFeature(
                      Icons.location_on,
                      'Track your location continuously',
                      Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    _buildConsentFeature(
                      Icons.notifications_active,
                      'Send notifications about nearby animals',
                      Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    _buildConsentFeature(
                      Icons.update,
                      'Update your location every 10 seconds',
                      Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.amber.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'You can disable volunteer mode anytime from your profile settings',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C1B4D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'Allow & Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ) ??
        false;
  }

  Widget _buildConsentFeature(IconData icon, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
        ),
      ],
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    // If volunteer is selected, show consent dialog first
    if (_isVolunteer) {
      final userConsented = await _showLocationConsentDialog();
      if (!userConsented) {
        setState(() {
          _isVolunteer = false;
        });
        showCustomSnackBar(
          context,
          'Volunteer mode requires location permissions',
          isError: true,
        );
        return;
      }
    }

    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    setState(() => isLoading = true);

    try {
      debugPrint("🔄 Starting registration process...");

      // Step 1: Create Firebase Auth account
      final UserCredential userCredential = await authService.value
          .createAccount(email: email, password: password);
      final String uid = userCredential.user!.uid;
      debugPrint("✅ Firebase Auth account created: $uid");

      // Step 2: Update display name
      await authService.value.updateUsername(username: name);
      debugPrint("✅ Display name updated");

      // Step 3: Send email verification
      await authService.value.sendEmailVerification();
      debugPrint("✅ Email verification sent");

      // Step 4: Create basic user document
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'is_volunteer': false,
        'is_pet_sitter': _isPetSitter,
        'emailVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint("✅ User document created in Firestore");

      if (!mounted) return;

      setState(() => isLoading = false);

      // Show email verification dialog
      await _showEmailVerificationDialog(email, uid);

    } on FirebaseAuthException catch (e) {
      debugPrint("❌ Firebase Auth error: ${e.code} - ${e.message}");

      String errorMessage = 'Registration failed';

      switch (e.code) {
        case 'email-already-in-use':
          errorMessage = 'This email is already registered. Please login instead.';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email address format.';
          break;
        case 'weak-password':
          errorMessage = 'Password is too weak. Please use a stronger password.';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Email/password accounts are not enabled.';
          break;
        default:
          errorMessage = e.message ?? 'Registration failed';
      }

      if (mounted) {
        showCustomSnackBar(context, errorMessage, isError: true);
      }
    } catch (e) {
      debugPrint("❌ Unexpected error during registration: $e");
      if (mounted) {
        showCustomSnackBar(
          context,
          'An unexpected error occurred. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _showEmailVerificationDialog(String email, String uid) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF429FF2).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.email_outlined,
                    color: Color(0xFF429FF2),
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Verify Your Email',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0C1B4D),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'We\'ve sent a verification link to:',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF064273),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Please check your email and click the verification link to continue',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          await _checkEmailVerification(uid);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C1B4D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'I\'ve Verified My Email',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: TextButton(
                        onPressed: () async {
                          try {
                            await authService.value.sendEmailVerification();
                            if (mounted) {
                              showCustomSnackBar(
                                context,
                                'Verification email resent!',
                                isSuccess: true,
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              showCustomSnackBar(
                                context,
                                'Failed to resend email. Please try again.',
                                isError: true,
                              );
                            }
                          }
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: const Text(
                          'Resend Email',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _checkEmailVerification(String uid) async {
    try {
      // Reload user to get latest email verification status
      await authService.value.reloadUser();

      if (authService.value.isEmailVerified) {
        // Update Firestore
        await FirebaseFirestore.instance.collection('users').doc(uid).update({
          'emailVerified': true,
        });

        // Enable volunteer mode if selected
        if (_isVolunteer && mounted) {
          debugPrint("🔄 Enabling volunteer mode...");
          final controller = Provider.of<UserProfileController>(context, listen: false);

          try {
            final success = await controller.enableVolunteerMode(uid).timeout(
              const Duration(seconds: 20),
              onTimeout: () {
                debugPrint("⏱️ Enable volunteer mode timed out");
                return false;
              },
            );

            if (!success) {
              debugPrint("⚠️ Could not enable volunteer mode");
              if (mounted) {
                showCustomSnackBar(
                  context,
                  '⚠️ Volunteer mode could not be enabled. You can enable it later in settings.',
                  isError: false,
                );
              }
            }
          } catch (e) {
            debugPrint("❌ Error enabling volunteer mode: $e");
          }
        }

        if (!mounted) return;

        Navigator.of(context).pop(); // Close dialog

        showCustomSnackBar(
          context,
          '🎉 Email verified! Welcome to RefQ',
          isSuccess: true,
        );

        // Navigate to services page
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ServicesPage(currentUserId: uid)),
        );
      } else {
        if (mounted) {
          showCustomSnackBar(
            context,
            'Email not verified yet. Please check your inbox and click the verification link.',
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint("❌ Error checking verification: $e");
      if (mounted) {
        showCustomSnackBar(
          context,
          'Error checking verification status. Please try again.',
          isError: true,
        );
      }
    }
  }
  Widget _buildRoleCheckbox({
    required String title,
    required String description,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Transform.scale(
            scale: 0.6,
            child: Checkbox(
              value: value,
              onChanged: isLoading ? null : onChanged, // Disable during loading
              activeColor: const Color(0xFF429FF2),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF064273),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11,
                    color: const Color(0xFF064273).withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        height: screenHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFB3E5FC), Color(0xFFFFE9C2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            buildFloatingPaw(
                top: 80, left: 30, animation: _float1, size: 35, opacity: 0.25),
            buildFloatingPaw(
                top: 150,
                left: screenWidth - 80,
                animation: _float2,
                size: 40,
                opacity: 0.2),
            buildFloatingPaw(
                top: 400, left: 20, animation: _float3, size: 30, opacity: 0.3),
            buildFloatingPaw(
                top: 500,
                left: screenWidth - 60,
                animation: _float4,
                size: 35,
                opacity: 0.25),
            buildFloatingPaw(
                top: 650, left: 50, animation: _float1, size: 25, opacity: 0.2),

            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24.0, vertical: 16.0),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  children: [
                                    const SizedBox(height: 20),
                                    Image.asset(
                                      "assets/images/logo2.png",
                                      height: 120,
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      "Join RefQ",
                                      style: TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                        fontStyle: FontStyle.italic,
                                        color: Color(0xFF064273),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      "Create your account to get started",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF064273),
                                      ),
                                    ),
                                    const SizedBox(height: 40),

                                    // Name field
                                    _buildTextField(
                                      label: "Name",
                                      controller: _nameController,
                                      hint: "Enter your full name",
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your name';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),

                                    // Email field
                                    _buildTextField(
                                      label: "Email",
                                      controller: _emailController,
                                      hint: "Enter your email",
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your email';
                                        }
                                        if (!EmailValidator.validate(
                                            value.trim())) {
                                          return 'The email is not valid';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),

                                    // Password field with visibility toggle
                                    _buildTextField(
                                      label: "Password",
                                      controller: _passwordController,
                                      hint: "Enter your password",
                                      obscure: !_isPasswordVisible,
                                      validator: validatePassword,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _isPasswordVisible
                                              ? Icons.visibility
                                              : Icons.visibility_off,
                                          color: const Color(0xFF064273)
                                              .withOpacity(0.6),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _isPasswordVisible =
                                            !_isPasswordVisible;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Select your roles (optional):",
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF064273),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    _buildRoleCheckbox(
                                      title: "Volunteer",
                                      description: "Help injured pets in need",
                                      value: _isVolunteer,
                                      onChanged: (value) {
                                        setState(() {
                                          _isVolunteer = value ?? false;
                                        });
                                      },
                                    ),
                                    _buildRoleCheckbox(
                                      title: "Pet Sitter",
                                      description: "I want to board pets",
                                      value: _isPetSitter,
                                      onChanged: (value) {
                                        setState(() {
                                          _isPetSitter = value ?? false;
                                        });
                                      },
                                    ),

                                    const SizedBox(height: 16),

                                    SizedBox(
                                      width: 150,
                                      height: 42,
                                      child: ElevatedButton(
                                        onPressed: isLoading ? null : _register,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                          ),
                                        ),
                                        child: Ink(
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF0C1B4D),
                                                Color(0xFF3A4F9A)
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius:
                                            BorderRadius.circular(16),
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                            BorderRadius.circular(16),
                                            child: Container(
                                              alignment: Alignment.center,
                                              child: isLoading
                                                  ? const SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              )
                                                  : const Text(
                                                "Create Account",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    const SizedBox(height: 20),
                                    Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          "Already have an account? ",
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: const Color(0xFF064273)
                                                .withOpacity(0.8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: isLoading ? null : () {
                                            Navigator.pushReplacement(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (_) =>
                                                  const LoginPage()),
                                            );
                                          },
                                          child: const Text(
                                            "Login",
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF064273),
                                              decoration:
                                              TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF064273),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            enabled: !isLoading, // Disable during loading
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF064273),
            ),
            validator: validator,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: const Color(0xFF064273).withOpacity(0.6),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              suffixIcon: suffixIcon,
            ),
          ),
        ),
      ],
    );
  }
}