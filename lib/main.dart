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
import 'package:refq_app/data/constants.dart';
import 'package:refq_app/data/notifier.dart';
import 'package:refq_app/data/theme_colors.dart';
import 'package:refq_app/views/pages/user_profile_controller.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/welcome_page.dart';
import 'package:refq_app/views/pages/login_page.dart';
import 'firebase_options.dart';
import 'package:overlay_support/overlay_support.dart';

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

  // ✅ نلف التطبيق بـ OverlaySupport لتفعيل البانرات
  runApp(const OverlaySupport.global(child: MyApp()));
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
    setupFirebaseMessaging(); // ✅ تفعيل عرض الإشعارات داخل التطبيق
  }

  /// ✅ حفظ FCM token في قاعدة البيانات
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

  /// ✅ إعداد الوضع الليلي من SharedPreferences
  void initThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final bool? darkMode = prefs.getBool(SharedData.isDarkMode);
    isDarkModeNotifier.value = darkMode ?? false;
  }

  /// ✅ إعداد استقبال إشعارات FCM داخل التطبيق
  void setupFirebaseMessaging() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showSimpleNotification(
          Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title ?? 'New Notification',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body ?? '',
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          background: const Color(0xFF0C1B4D),
          autoDismiss: true,
          duration: const Duration(seconds: 4),
          slideDismissDirection: DismissDirection.up,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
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
                final uid =
                ModalRoute.of(context)!.settings.arguments as String;
                return ServicesPage(currentUserId: uid);
              },
              '/location': (context) {
                final uid =
                ModalRoute.of(context)!.settings.arguments as String;
                return LocationPage(userId: uid);
              },
              '/wallet': (context) {
                final uid =
                ModalRoute.of(context)!.settings.arguments as String;
                return WalletPage(userId: uid);
              },
              '/profile': (context) {
                final uid =
                ModalRoute.of(context)!.settings.arguments as String;
                return ProfilePage(currentUserId: uid);
              },
              '/login': (context) => const LoginPage(),
            },
          ),
        );
      },
    );
  }

  /// ✅ تحديد الصفحة عند التشغيل
  Widget _buildLandingPage() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return ProfilePage(currentUserId: user.uid);
    } else {
      return const WelcomePage();
    }
  }
}
