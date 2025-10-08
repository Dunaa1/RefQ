import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:refq_app/views/pages/location_page.dart';
import 'package:refq_app/views/pages/services_page.dart';
import 'package:refq_app/views/pages/wallet_page_bookings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:overlay_support/overlay_support.dart';

import 'package:refq_app/data/constants.dart';
import 'package:refq_app/data/notifier.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/welcome_page.dart';
import 'package:refq_app/views/pages/login_page.dart';
import 'firebase_options.dart';

// ✅ لازم يكون خارج الـ class لتعامل مع background messages
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("🔔 Background message received: ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase init failed or already initialized: $e");
  }

  await FirebaseMessaging.instance.requestPermission();

  // ✅ إعداد استقبال الرسائل بالخلفية
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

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
    getFCMToken();
    initFirebaseMessagingListeners();
  }

  /// ✅ إعداد المستمعين للإشعارات داخل التطبيق
  void initFirebaseMessagingListeners() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("📩 Foreground message received: ${message.notification?.title}");

      // 🔹 عرض بانر داخل التطبيق
      showSimpleNotification(
        Text(message.notification?.title ?? "New Notification",
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        subtitle: Text(message.notification?.body ?? "",
            style: const TextStyle(color: Colors.white70)),
        background: Colors.blueAccent,
        duration: const Duration(seconds: 4),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("🔗 Notification clicked: ${message.data}");
      // هنا تقدر توديه مثلاً لصفحة معينة لو فيها bookingId
    });
  }

  void getFCMToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      String? token = await FirebaseMessaging.instance.getToken();
      debugPrint('🔹 FCM Token: $token');

      if (token != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'fcmToken': token});
      }
    } catch (e) {
      debugPrint("Failed to save FCM token: $e");
    }
  }

  void initThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final bool? darkMode = prefs.getBool(SharedData.isDarkMode);
    isDarkModeNotifier.value = darkMode ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return OverlaySupport.global( // ✅ عشان تظهر البانرات داخل التطبيق
      child: ValueListenableBuilder(
        valueListenable: isDarkModeNotifier,
        builder: (context, value, child) {
          return MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => UserProfileController()),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: ThemeColors.babyBlue,
                  brightness: value ? Brightness.dark : Brightness.light,
                ),
              ),
              home: _buildLandingPage(),
              routes: {
                '/menu': (context) {
                  final uid = ModalRoute.of(context)!.settings.arguments as String;
                  return ServicesPage(currentUserId: uid);
                },
                '/location': (context) {
                  final uid = ModalRoute.of(context)!.settings.arguments as String;
                  return LocationPage(userId: uid);
                },
                '/wallet': (context) {
                  final uid = ModalRoute.of(context)!.settings.arguments as String;
                  return WalletPage(userId: uid);
                },
                '/profile': (context) {
                  final uid = ModalRoute.of(context)!.settings.arguments as String;
                  return ProfilePage(currentUserId: uid);
                },
                '/login': (context) => const LoginPage(),
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildLandingPage() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return ProfilePage(currentUserId: user.uid);
    } else {
      return const WelcomePage();
    }
  }
}
