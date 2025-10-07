import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PetSitterSetupScreen extends StatefulWidget {
  const PetSitterSetupScreen({super.key});
  @override
  State<PetSitterSetupScreen> createState() => _PetSitterSetupScreenState();
}

class _PetSitterSetupScreenState extends State<PetSitterSetupScreen> {
  bool loading = false;
  CardFieldInputDetails? card;

  Future<void> _setupStripe() async {
    setState(() => loading = true);
    try {
      // 1️⃣ أنشئ حساب Stripe للمستخدم (مرة وحدة فقط)
      final callableCustomer = FirebaseFunctions.instance.httpsCallable('createStripeCustomerIfNeeded');
      await callableCustomer();

      // 2️⃣ أنشئ SetupIntent لحفظ البطاقة
      final callableSetup = FirebaseFunctions.instance.httpsCallable('createSetupIntent');
      final res = await callableSetup();
      final clientSecret = res.data['clientSecret'];

      // 3️⃣ أكّد حفظ البطاقة
      final setupResult = await Stripe.instance.confirmSetupIntent(
        params: const PaymentMethodParams.card(
          paymentMethodData: PaymentMethodData(),
        ),
        paymentIntentClientSecret: clientSecret,
      );


      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Payment method added successfully')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Text('Enter your card details:'),
          const SizedBox(height: 20),
          CardField(onCardChanged: (d) => card = d),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: loading ? null : _setupStripe,
            child: loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Save Payment Details'),
          )
        ]),
      ),
    );
  }
}
