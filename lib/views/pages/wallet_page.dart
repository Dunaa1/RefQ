
import 'package:flutter/material.dart';

class WalletPage extends StatelessWidget {
  final String userId;
  const WalletPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Wallet")),
      body: Center(
        child: Text("Wallet Page (User: $userId) – coming soon!"),
      ),
    );
  }
}
