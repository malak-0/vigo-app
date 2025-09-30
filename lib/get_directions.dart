import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Background message handler must be a top-level function
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Target location (background): ${message.data}");
  if (message.data.containsKey('place_name')) {
    String placeName = message.data['place_name'];
    print("Received place: $placeName");
    await _handlePlaceNameAndSend(placeName);
  }
}

String cleanInstruction(String instruction) {
  // Remove all non-ASCII characters (like Arabic)
  return instruction.replaceAll(RegExp(r'[^\x00-\x7F]'), '').trim();
}

Future<List<String>> _handlePlaceName(String placeName) async {
  try {
    // 1. Get current location
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    // 2. Geocode destination
    List<Location> locations = await locationFromAddress(placeName);
    Location destination = locations.first;

    print('Device location: (${position.latitude}, ${position.longitude})');
    print('Destination: (${destination.latitude}, ${destination.longitude})');

    // 3. Call directions API
    final response = await http.post(
      Uri.parse('https://api.openrouteservice.org/v2/directions/foot-walking'),
      headers: {
        'Authorization': '5b3ce3597851110001cf6248b3c08ed4f85242f7bb49a27d2515bf47',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'coordinates': [
          [position.longitude, position.latitude],
          [destination.longitude, destination.latitude],
        ],
        'instructions': true,
      }),
    );

    print('Raw API response: ${response.body}');


    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data.containsKey('routes') &&
          data['routes'] is List &&
          data['routes'].isNotEmpty &&
          data['routes'][0]['segments'] != null &&
          data['routes'][0]['segments'].isNotEmpty &&
          data['routes'][0]['segments'][0]['steps'] != null) {

        final steps = data['routes'][0]['segments'][0]['steps'];
        List<String> directions = [];

        for (var step in steps) {
          String rawInstruction = step['instruction'];
          String cleanedInstruction = cleanInstruction(rawInstruction);
          directions.add(cleanedInstruction);
        }



        print('Directions: $directions');
        return directions;
      } else {
        print('Invalid or missing data structure from API');
        return [];
      }
    } else {
      print('Failed to get directions: ${response.statusCode}');
      return [];
    }
  } catch (e) {
    print('Error handling place name: $e');
    return [];
  }
}
Future<void> _handlePlaceNameAndSend(String placeName) async {
  try {
    final directions = await _handlePlaceName(placeName);
    if (directions.isNotEmpty) {
      final response = await http.post(
        Uri.parse('https://web-production-c2ccc.up.railway.app/receive_directions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'directions': directions}),
      );

      if (response.statusCode == 200) {
        print("Directions successfully sent to Flask server");
      } else {
        print("Failed to send directions to Flask server: ${response.statusCode}");
      }
    }
  } catch (e) {
    print("Error in _handlePlaceNameAndSend: $e");
  }
}


// main_app_screen.dart
class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  _MainAppScreenState createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> {
  @override
  void initState() {
    super.initState();

    // Foreground listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("Foreground message received: ${message.data}");

      if (message.data.containsKey('place_name')) {
        String placeName = message.data['place_name'];
        print("Received place: $placeName");
        _handlePlaceNameAndSend(placeName);
      }
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Find target direction")),
      body: Center(child: Text("Waiting...")),
    );
  }
}