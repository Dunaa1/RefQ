import 'dart:convert';
import 'package:googleapis_auth/auth_io.dart';
import 'package:flutter/services.dart' show rootBundle;

Future<void> sendPushNotification(
    String token, {
      required String title,
      required String body,
      required String bookingId,
    }) async {
  try {
    // ✅ 1. قراءة ملف مفاتيح الخدمة
    final jsonString = await rootBundle.loadString(
        'assets/keys/service_account.json');
    final credentials = ServiceAccountCredentials.fromJson(
        jsonDecode(jsonString));

    // ✅ 2. النطاق الخاص بـ FCM
    const scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

    // ✅ 3. إنشاء عميل مصدق
    final client = await clientViaServiceAccount(credentials, scopes);

    // ✅ 4. إرسال الإشعار
    final response = await client.post(
      Uri.parse(
          'https://fcm.googleapis.com/v1/projects/refq-e43ce/messages:send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'message': {
          'token': token,
          'notification': {'title': title, 'body': body},
          'data': {
            'bookingId': bookingId,
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
          },
        }
      }),
    );

    print('✅ Notification sent! Status: ${response.statusCode}');
    print('Response body: ${response.body}');
    client.close();
  } catch (e) {
    print('❌ Error sending notification: $e');
  }
}
// ---- Chat Notification ----
Future<void> sendChatNotification(
    String token, {
      required String title,
      required String body,
    }) async {
  try {
    final jsonString = await rootBundle.loadString('assets/keys/service_account.json');
    final credentials = ServiceAccountCredentials.fromJson(jsonDecode(jsonString));

    const scopes = ['https://www.googleapis.com/auth/firebase.messaging'];
    final client = await clientViaServiceAccount(credentials, scopes);

    final response = await client.post(
      Uri.parse('https://fcm.googleapis.com/v1/projects/refq-e43ce/messages:send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'message': {
          'token': token,
          'notification': {'title': title, 'body': body},
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
          },
        }
      }),
    );

    print('✅ Chat notification sent! Status: ${response.statusCode}');
    client.close();
  } catch (e) {
    print('❌ Error sending chat notification: $e');
  }
}
