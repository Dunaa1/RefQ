import 'package:flutter/material.dart';
class LocationPage extends StatelessWidget {
  final String userId;
  const LocationPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Location")),
      body: Center(
        child: Text("Location Page (User: $userId) – coming soon!"),
      ),
    );
  }
}