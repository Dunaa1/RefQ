import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:email_validator/email_validator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth_services.dart';
import '../../data/theme_colors.dart';
import 'login_page.dart';
import 'services_page.dart';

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

  // Enhanced password validation function
  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }

    List<String> errors = [];

    // Check minimum length
    if (value.length < 8) {
      errors.add('• At least 8 characters');
    }

    // Check for uppercase letter
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      errors.add('• One uppercase letter (A-Z)');
    }

    // Check for lowercase letter
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      errors.add('• One lowercase letter (a-z)');
    }

    // Check for number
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
        backgroundColor:
        isError ? Colors.red : isSuccess ? Colors.green : const Color(0xFF064273),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    setState(() => isLoading = true);
    try {
      final UserCredential userCredential = await authService.value
          .createAccount(email: email, password: password);
      final String uid = userCredential.user!.uid;

      // Update display name
      await authService.value.updateUsername(username: name);

      // Create Firestore user doc with role information
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'is_volunteer': _isVolunteer,
        'is_pet_sitter': _isPetSitter,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      showCustomSnackBar(context, 'Account created successfully!', isSuccess: true);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ServicesPage(currentUserId: uid)),
      );
    } on FirebaseAuthException catch (e) {
      showCustomSnackBar(context, e.message ?? 'Registration failed', isError: true);
    } catch (e) {
      showCustomSnackBar(context, 'Unexpected error occurred', isError: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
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
              onChanged: onChanged,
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
            // Floating paws - same as welcome page
            buildFloatingPaw(
                top: 80, left: 30, animation: _float1, size: 35, opacity: 0.25),
            buildFloatingPaw(
                top: 150, left: screenWidth - 80, animation: _float2, size: 40, opacity: 0.2),
            buildFloatingPaw(
                top: 400, left: 20, animation: _float3, size: 30, opacity: 0.3),
            buildFloatingPaw(
                top: 500, left: screenWidth - 60, animation: _float4, size: 35, opacity: 0.25),
            buildFloatingPaw(
                top: 650, left: 50, animation: _float1, size: 25, opacity: 0.2),

            // Main content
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
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Top section with logo and form
                                Column(
                                  children: [
                                    const SizedBox(height: 20),

                                    // Logo - smaller than welcome page
                                    Image.asset(
                                      "assets/images/logo.png",
                                      height: 120,
                                    ),

                                    const SizedBox(height: 16),

                                    // Page title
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
                                        controller: _nameController,
                                        textCapitalization: TextCapitalization.words,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Color(0xFF064273),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Please enter your name';
                                          }
                                          return null;
                                        },
                                        decoration: InputDecoration(
                                          hintText: "Enter your full name",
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
                                            horizontal: 20,
                                            vertical: 16,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 20),

                                    // Email field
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
                                        controller: _emailController,
                                        keyboardType: TextInputType.emailAddress,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Color(0xFF064273),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.trim().isEmpty) {
                                            return 'Please enter your email';
                                          }
                                          if (!EmailValidator.validate(value.trim())) {
                                            return 'The email is not valid';
                                          }
                                          return null;
                                        },
                                        decoration: InputDecoration(
                                          hintText: "Enter your email",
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
                                            horizontal: 20,
                                            vertical: 16,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 20),

                                    // Password field with enhanced validation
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
                                        controller: _passwordController,
                                        obscureText: true,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Color(0xFF064273),
                                        ),
                                        validator: validatePassword,
                                        decoration: InputDecoration(
                                          hintText: "Enter your password",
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
                                            horizontal: 20,
                                            vertical: 16,
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    // Role selection section
                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Select your roles (optional):",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF064273),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 8),

                                    // Volunteer checkbox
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

                                    // Pet Sitter checkbox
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

                                    // Register button - same style as welcome page buttons
                                    SizedBox(
                                      //width: double.infinity,
                                      width: 150,
                                      height: 42,
                                      child: ElevatedButton(
                                        onPressed: isLoading ? null : _register,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                        ),
                                        child: Ink(
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFF0C1B4D), Color(0xFF3A4F9A)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius: BorderRadius.circular(16),
                                            /*boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFF3A4F9A).withOpacity(0.4),
                                                blurRadius: 12,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],*/
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(16),
                                            child: Container(
                                              alignment: Alignment.center,
                                              child: isLoading
                                                  ? const SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                ),
                                              )

                                                  : const Text(
                                                "Create Account",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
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

                                // Bottom section with login link
                                Column(
                                  children: [
                                    const SizedBox(height: 20),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          "Already have an account? ",
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: const Color(0xFF064273).withOpacity(0.8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.pushReplacement(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (_) => const LoginPage()),
                                            );
                                          },
                                          child: const Text(
                                            "Login",
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF064273),
                                              decoration: TextDecoration.underline,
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
}