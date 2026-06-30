import 'package:flutter/material.dart';
import 'presentation/screens/permission_screen.dart';

void main() {
  runApp(const BleTrackerApp());
}

class BleTrackerApp extends StatelessWidget {
  const BleTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BLE Proximity Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const PermissionScreen(),
    );
  }
}
