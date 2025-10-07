import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:cloud_functions/cloud_functions.dart';

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> bookingData; // تحتوي على السعر أو بيانات الحجز
  const PaymentScreen({super.key, required this.bookingData});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool loading = false;

  /// 🔹 الخطوة 1: إنشاء PaymentIntent عبر Firebase Function
  Future<String?> _createPaymentIntent(int amount) async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('createPaymentIntent');
      final result = await callable({'amount': amount});
      return result.data['clientSecret'];
    } catch (e) {
      debugPrint("Error creating payment intent: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating payment: $e")),
      );
      return null;
    }
  }

  /// 🔹 الخطوة 2: فتح PaymentSheet من Stripe
  Future<void> _presentPaymentSheet(String clientSecret) async {
    try {
      // تهيئة الـ PaymentSheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Refq App 🐾',
          style: ThemeMode.light,
        ),
      );

      // عرض PaymentSheet للمستخدم
      await Stripe.instance.presentPaymentSheet();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Payment successful!')),
      );

      Navigator.pop(context, true);
    } on StripeException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Payment cancelled: ${e.error.localizedMessage}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Unexpected error: $e')),
      );
    }
  }

  /// 🔹 دالة الدفع الكاملة
  Future<void> _pay() async {
    setState(() => loading = true);
    final price = widget.bookingData['price'] ?? 10; // المبلغ بالريال
    final amount = (price * 100).toInt(); // نحوله إلى هللات (Stripe يستخدم السنت)

    final clientSecret = await _createPaymentIntent(amount);
    if (clientSecret != null) {
      await _presentPaymentSheet(clientSecret);
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.bookingData['price'] ?? 10;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        backgroundColor: const Color(0xFF0C1B4D),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.credit_card, size: 80, color: Color(0xFF0C1B4D)),
            const SizedBox(height: 20),
            Text(
              "Amount to pay:",
              style: TextStyle(fontSize: 18, color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Text(
              "$price SAR",
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: loading ? null : _pay,
              icon: loading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
                  : const Icon(Icons.lock_open),
              label: Text(loading ? 'Processing...' : 'Pay Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0C1B4D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
                textStyle: const TextStyle(fontSize: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
