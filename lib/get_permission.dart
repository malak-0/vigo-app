import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'get_directions.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  _LocationPermissionScreenState createState() => _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  bool isRequesting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      requestLocationPermission();
    });
  }

  Future<void> requestLocationPermission() async {
    setState(() => isRequesting = true);

    final status = await Permission.location.request();

    if (status.isGranted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => MainAppScreen()),
      );
    } else {
      setState(() => isRequesting = false);
      // Optionally show a message or allow retry
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Location permission not granted. Please enable it to continue.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Text(
          isRequesting ? "Requesting location permission..." : "Welcome to VIGO",
          style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
