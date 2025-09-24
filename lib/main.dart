import 'package:refq_app/data/constants.dart';
import 'package:refq_app/data/notifier.dart';
import 'package:refq_app/views/pages/Adoption_page.dart';
import 'package:refq_app/views/pages/welcome_page.dart';
import 'package:refq_app/views/pages/services_page.dart';
import 'package:refq_app/views/pages/splash_screen.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // إضافة التحقق لتجنب تكرار التهيئة
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print("Firebase initialization failed: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    initThemeMode();
  }

  void initThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final bool? repeat = prefs.getBool(SharedData.isDarkMode);
    isDarkModeNotifier.value = repeat ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: isDarkModeNotifier,
      builder: (context, value, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: ThemeColors.babyBlue,
              brightness: value ? Brightness.dark : Brightness.light,
            ),
          ),

          home:ServicesPage(currentUserId:"0iG5PFrprvYsXjj5GcHQ")
        );
      },
    );
  }
}