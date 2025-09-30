import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'get_permission.dart';
import 'get_directions.dart';

final storage = FlutterSecureStorage();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  // Background handling
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const MyApp());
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
    initFCM();
    // Listen to token refreshes
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      sendTokenToServer(newToken);
    });
  }

  Future<void> initFCM() async {
    String? token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      print("FCM Token: $token");
      await sendTokenToServer(token);
    }
  }

  Future<String> getDeviceId() async {
    final savedId = await storage.read(key: 'device_id');
    if (savedId != null) {
      return savedId;
    }

    String newDeviceId;
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        newDeviceId = androidInfo.id ?? const Uuid().v4();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await deviceInfo.iosInfo;
        newDeviceId = iosInfo.identifierForVendor ?? const Uuid().v4();
      } else {
        newDeviceId = const Uuid().v4();
      }
    } catch (e) {
      print('Error retrieving device info: $e');
      newDeviceId = const Uuid().v4();
    }

    await storage.write(key: 'device_id', value: newDeviceId);
    return newDeviceId;
  }

  Future<void> sendTokenToServer(String token) async {
    final deviceId = await getDeviceId();

    final response = await http.post(
      Uri.parse('https://web-production-c2ccc.up.railway.app/register-token'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': '#011',
      },
      body: jsonEncode({'token': token, 'device_id': deviceId}),
    );

    print('Server response: ${response.body}');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'VIGO',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: LocationPermissionScreen(),
    );
  }
}
