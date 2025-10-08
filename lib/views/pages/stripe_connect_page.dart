import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:refq_app/views/pages/stripe_webview_page.dart';

class StripeConnectPage extends StatefulWidget {
  const StripeConnectPage({super.key});

  @override
  State<StripeConnectPage> createState() => _StripeConnectPageState();
}

class _StripeConnectPageState extends State<StripeConnectPage> {
  bool _loading = false;
  bool _isConnected = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _checkPayoutStatus();
  }

  Future<void> _checkPayoutStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('No user logged in');
      return;
    }

    setState(() => _loading = true);

    try {
      final callable =
      FirebaseFunctions.instance.httpsCallable('getPayoutStatus');
      final result = await callable.call();
      final data = result.data as Map<String, dynamic>;

      setState(() {
        _isConnected = data['payoutsEnabled'] == true;
        _statusMessage = data['message'] as String?;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      _showError('Failed to check payout status: ${e.toString()}');
    }
  }

  Future<void> _connectStripeAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('No user logged in');
      return;
    }

    setState(() => _loading = true);

    try {
      final createAccountCallable =
      FirebaseFunctions.instance.httpsCallable('createConnectAccountIfNeeded');
      // ✅ نحصل على بيانات الحساب
      final createAccountResult = await createAccountCallable.call();
      final accountData = createAccountResult.data as Map<String, dynamic>?;

      // ✅ نحفظ الـ accountId في قاعدة البيانات إذا وجد
      final stripeAccountId = accountData?['accountId'] as String?;
      if (stripeAccountId != null && stripeAccountId.isNotEmpty) {
        // نستدعي Function ثانية تحفظه في Firestore
        final saveCallable =
        FirebaseFunctions.instance.httpsCallable('saveStripeAccountId');
        await saveCallable.call({'stripeAccountId': stripeAccountId});
      }

      final createLinkCallable =
      FirebaseFunctions.instance.httpsCallable('createOnboardingLink');
      final result = await createLinkCallable.call({
        'refreshUrl': 'https://refq-e43ce.web.app/stripe-refresh',
        'returnUrl': 'https://refq-e43ce.web.app/stripe-success',
      });

      final data = result.data as Map<String, dynamic>;
      final onboardingUrl = data['url'] as String?;

      if (onboardingUrl == null || onboardingUrl.isEmpty) {
        throw Exception('No onboarding URL returned');
      }

      setState(() => _loading = false);

      final resultFromWebView = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StripeWebViewPage(url: onboardingUrl),
        ),
      );

      if (resultFromWebView == true) {
        await _checkPayoutStatus();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Stripe account connected successfully!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _loading = false);
      _showError('Failed to connect Stripe account: ${e.toString()}');
    }
  }


  Future<void> _openDashboard() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('No user logged in');
      return;
    }

    setState(() => _loading = true);

    try {
      final callable =
      FirebaseFunctions.instance.httpsCallable('createDashboardLoginLink');
      final result = await callable.call();
      final data = result.data as Map<String, dynamic>;
      final dashboardUrl = data['url'] as String?;

      if (dashboardUrl == null || dashboardUrl.isEmpty) {
        throw Exception('No dashboard URL returned');
      }

      setState(() => _loading = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StripeWebViewPage(url: dashboardUrl),
        ),
      );
    } catch (e) {
      setState(() => _loading = false);
      _showError('Failed to open dashboard: ${e.toString()}');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Stripe Connect',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF0C1B4D),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ✅ أيقونة كبيرة فقط فوق
              Icon(
                _isConnected
                    ? Icons.check_circle
                    : Icons.account_balance,
                size: 100,
                color: _isConnected
                    ? Colors.green
                    : const Color(0xFF0C1B4D),
              ),
              const SizedBox(height: 24),

              // 🟩 العنوان الرئيسي
              Text(
                _isConnected
                    ? 'Stripe Account Connected'
                    : 'Connect Your Stripe Account',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              // 🩶 سطر حالة بسيط رمادي دائمًا
              if (_statusMessage != null)
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),

              const SizedBox(height: 40),

              // 🔵 الزر الرئيسي
              if (_isConnected)
                ElevatedButton.icon(
                  onPressed: _openDashboard,
                  icon: const Icon(Icons.open_in_new,
                      color: Colors.white),
                  label: const Text(
                    'Open Stripe Dashboard',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C1B4D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 2,
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: _connectStripeAccount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C1B4D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.link),
                  label: const Text(
                    'Connect Stripe Account',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // 🔹 زر التحديث الإضافي
              TextButton(
                onPressed: _checkPayoutStatus,
                child: const Text(
                  'Refresh Status',
                  style: TextStyle(
                    color: Color(0xFF0C1B4D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
