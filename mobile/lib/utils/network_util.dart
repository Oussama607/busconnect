import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

class NetworkUtil {
  static Future<bool> isConnected() async {
    try {
      if (kIsWeb) {
        // Pour le web, on essaie de faire une requête simple
        final response = await http.head(
          Uri.parse('https://www.google.com'),
        ).timeout(const Duration(seconds: 5));
        
        return response.statusCode < 400;
      } else {
        // Pour mobile, on vérifie d'abord la connexion Internet
        final result = await InternetAddress.lookup('google.com')
            .timeout(const Duration(seconds: 5));
            
        return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }
    } catch (e) {
      Config.log('Erreur de vérification de connexion: $e');
      return false;
    }
  }
  
  static Future<bool> isServerReachable() async {
    try {
      // Essayer d'accéder à l'API
      final response = await http.head(
        Uri.parse('${Config.apiUrl}${Config.busEndpoint}'),
      ).timeout(const Duration(seconds: 5));
      
      return response.statusCode < 500;
    } catch (e) {
      Config.log('Serveur non accessible: $e');
      return false;
    }
  }
}