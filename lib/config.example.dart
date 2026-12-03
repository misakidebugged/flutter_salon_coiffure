// lib/config.example.dart
// Copy this file to lib/config.dart and set apiBaseUrl to your PC's LAN IP.
//
// How to find your PC's IP (Windows):
//   1. Tether your phone's connection to the PC
//   2. Open cmd, run:  ipconfig
//   3. Find the IPv4 Address on your tether adapter (e.g. 192.168.43.5)
//   4. Set the URL below using that IP
//
// Test from the PHONE's browser first:
//   http://<YOUR-PC-IP>/salon_api/services.php
// If you see JSON, networking is OK.
class AppConfig {
  // --- CHANGER CETTE LIGNE SEULMENT ---
  static const String apiBaseUrl = 'http://192.168.43.5/salon_api';
  // -----------------------------
}