import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

class NetworkService {
  // Singleton pattern
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  Future<bool> isServerReachable() async {
    try {
      if (kIsWeb) {
        // Pour le Web, on fait une requête HEAD vers l'API
        final response = await http.head(
          Uri.parse(ApiConfig.web),
        ).timeout(const Duration(seconds: 5));
        return response.statusCode < 500;
      } else {
        // Pour les appareils mobiles, on vérifie d'abord la connexion Internet
        final result = await InternetAddress.lookup('google.com')
            .timeout(const Duration(seconds: 5));
        if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
          // Ensuite, on vérifie notre serveur API
          final response = await http.head(
            Uri.parse(ApiConfig.baseUrl),
          ).timeout(const Duration(seconds: 5));
          return response.statusCode < 500;
        }
        return false;
      }
    } catch (e) {
      print('Erreur lors de la vérification de la connexion: $e');
      return false;
    }
  }
}