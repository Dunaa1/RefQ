import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart';
import 'dart:io';

Future<void> sendPushNotification(
    String token, {
      required String title,
      required String body,
      required String bookingId,
    }) async {
  // 🔹 حمّل ملف المفاتيح
  final serviceAccount = File('assets/firebase_service_account.json');
  final credentials = ServiceAccountCredentials.fromJson(
    jsonDecode(await serviceAccount.readAsString()),
  );

  // 🔹 النطاق الخاص بـ FCM API
  const _scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

  // 🔹 الحصول على التوكن المصدق
  final client = await clientViaServiceAccount(credentials, _scopes);

  try {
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

    print('✅ Response: ${response.statusCode} ${response.body}');
  } catch (e) {
    print('❌ Error sending notification: $e');
  } finally {
    client.close();
  }
}
