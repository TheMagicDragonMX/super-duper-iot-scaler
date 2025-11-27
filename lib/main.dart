import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const SmartPlateApp());
}

class SmartPlateApp extends StatelessWidget {
  const SmartPlateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Plate Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
      ),
      home: const PlateStatusScreen(),
    );
  }
}

class PlateStatusScreen extends StatefulWidget {
  const PlateStatusScreen({super.key});

  @override
  State<PlateStatusScreen> createState() => _PlateStatusScreenState();
}

class _PlateStatusScreenState extends State<PlateStatusScreen> {
  // CONFIGURATION: Replace these with your ThingSpeak details
  static const String channelId = '3108164'; 
  static const String readApiKey = 'BWGXO27ZIJ4VIGXP'; 
  
  // STATUS CODES: 0 = Empty (Red), 1 = Correct (Green), 2 = Wrong Item (Yellow)
  int plate1Status = 0;
  int plate2Status = 0;
  bool isLoading = false;
  String statusMessage = "Press refresh to check plates";

  Future<void> fetchData() async {
    setState(() {
      isLoading = true;
      statusMessage = "Syncing with ThingSpeak...";
    });

    // If the user hasn't set up the API key yet, we simulate data for demonstration
    if (channelId == 'YOUR_CHANNEL_ID') {
      await Future.delayed(const Duration(seconds: 1)); // Fake network delay
      setState(() {
        // Randomly simulating statuses for demo purposes
        plate1Status = (plate1Status + 1) % 3; 
        plate2Status = (plate2Status + 2) % 3;
        isLoading = false;
        statusMessage = "Demo Mode: API Key missing";
      });
      return;
    }

    final url = Uri.parse(
        'http://api.thingspeak.com/channels/$channelId/feeds.json?api_key=$readApiKey&results=500');

    try {
      final response = await http.get(url);

      // --- DEBUGGING PRINTS ---
      // This will print the entire raw JSON string from ThingSpeak
      print('ThingSpeak Raw Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final feeds = data['feeds'] as List;

        if (feeds.isNotEmpty) {
          // Initialize variables for the new values
          int p1 = plate1Status;
          int p2 = plate2Status;

          // LOGIC FIX: Find the most recent non-null value for Field 1
          // We iterate backwards or use lastWhere to find valid data in the batch
          try {
            var lastValidField1 = feeds.lastWhere(
              (feed) => feed['field1'] != null && feed['field1'].toString() != 'null', 
              orElse: () => null
            );
            
            if (lastValidField1 != null) {
              p1 = int.tryParse(lastValidField1['field1'].toString()) ?? 0;
              print('Latest Valid Field 1 Found: $p1');
            }
          } catch (e) {
            print('Error parsing Field 1 history: $e');
          }

          // LOGIC FIX: Find the most recent non-null value for Field 2
          try {
            var lastValidField2 = feeds.lastWhere(
              (feed) => feed['field2'] != null && feed['field2'].toString() != 'null',
              orElse: () => null
            );

            if (lastValidField2 != null) {
              p2 = int.tryParse(lastValidField2['field2'].toString()) ?? 0;
              print('Latest Valid Field 2 Found: $p2');
            }
          } catch (e) {
            print('Error parsing Field 2 history: $e');
          }

          print('Final Display Values -> P1: $p1, P2: $p2');

          setState(() {
            plate1Status = p1;
            plate2Status = p2;
            statusMessage = "Updated: ${DateTime.now().hour}:${DateTime.now().minute}";
            isLoading = false;
          });
        }
      } else {
        setState(() {
          statusMessage = "Error: ${response.statusCode}";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        statusMessage = "Connection Failed";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2E3192), // Deep Purple/Blue
              Color(0xFF1BFFFF), // Cyan/Bright Blue
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Smart Plate Monitor",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: Colors.black45, offset: Offset(2, 2), blurRadius: 4)
                    ]
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  statusMessage,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                
                // Plate 1 Display
                PlateIndicator(
                  label: "Wallet Plate",
                  status: plate1Status,
                  icon: Icons.account_balance_wallet,
                ),
                
                const SizedBox(height: 40),
                
                // Plate 2 Display
                PlateIndicator(
                  label: "Keys Plate",
                  status: plate2Status,
                  icon: Icons.vpn_key,
                ),
                
                const Spacer(),
                
                // Refresh Button
                ElevatedButton.icon(
                  onPressed: isLoading ? null : fetchData,
                  icon: isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                    : const Icon(Icons.refresh),
                  label: Text(isLoading ? "CHECKING..." : "REFRESH STATUS"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.white.withOpacity(0.2),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    side: const BorderSide(color: Colors.white30, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PlateIndicator extends StatelessWidget {
  final String label;
  final int status; // 0=Red, 1=Green, 2=Purple
  final IconData icon;

  const PlateIndicator({
    super.key,
    required this.label,
    required this.status,
    required this.icon,
  });

  Color getStatusColor() {
    switch (status) {
      case 1: return const Color(0xFF00E676); // Bright Green
      case 2: return const Color.fromRGBO(153, 0, 255, 1); // Bright Purple
      default: return const Color(0xFFFF1744); // Bright Red
    }
  }

  String getStatusText() {
    switch (status) {
      case 1: return "Correct Item";
      case 2: return "Wrong Item!";
      default: return "Empty";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
        boxShadow: [
          BoxShadow(
            color: getStatusColor().withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          // The Colored Indicator Square
          Container(
            width: 100,
            decoration: BoxDecoration(
              color: getStatusColor(),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                bottomLeft: Radius.circular(20),
              ),
            ),
            child: Center(
              child: Icon(icon, color: Colors.black54, size: 40),
            ),
          ),
          // Text Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white60,
                      letterSpacing: 1.2,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    getStatusText(),
                    style: TextStyle(
                      color: getStatusColor(),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}