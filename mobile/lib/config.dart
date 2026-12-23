import 'package:flutter/foundation.dart';
import 'dart:io';

class ApiConfig {
  // Pour les tests locaux
  static const String web = 'http://localhost:4000';
  static const String emulator = 'http://172.20.10.2:4000';

  // Adresse IP de votre serveur sur le réseau local
  static const String physicalDevice = ' http://192.168.79.215:4000';

  // Pour le débogage, vous pouvez forcer un environnement
  static const bool forceEmulator = false;
  static const bool forcePhysicalDevice =
      true; // Activé pour forcer l'utilisation de l'adresse IP physique

  // Désactiver complètement le mode hors ligne
  static const bool offlineMode = false;

  // Détecte si l'application s'exécute sur un émulateur
  static bool isEmulator() {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        // Ces vérifications peuvent aider à détecter un émulateur Android
        if (Platform.environment.containsKey('ANDROID_EMULATOR_LOCALHOST') ||
            Platform.environment.containsKey('ANDROID_EMU')) {
          return true;
        }
        return false;
      } catch (e) {
        return false;
      }
    } else if (!kIsWeb && Platform.isIOS) {
      // Pour iOS, cette vérification est moins fiable
      try {
        if (Platform.environment.containsKey('SIMULATOR_DEVICE_NAME') ||
            Platform.environment.containsKey('SIMULATOR_HOST_HOME')) {
          return true;
        }
        return false;
      } catch (e) {
        return false;
      }
    }
    return false;
  }

  static String get baseUrl {
    // Si les options de forçage sont activées, elles ont priorité
    if (forceEmulator) return emulator;
    if (forcePhysicalDevice) return physicalDevice;

    if (kIsWeb) {
      return web;
    } else if (Platform.isAndroid || Platform.isIOS) {
      // Utiliser l'adresse de l'émulateur ou de l'appareil physique selon le contexte
      bool isRunningOnEmulator = isEmulator();
      return isRunningOnEmulator ? emulator : physicalDevice;
    }
    return web; // Fallback pour desktop
  }
}

class Config {
  // Nom de l'application pour les logs
  static const String appName = 'APP_PFE';
  static const String googleMapsApiKey =
      'VOTRE_CLE_GOOGLE_MAPS';

  // Utilise la méthode baseUrl de ApiConfig
  static String get apiUrl => ApiConfig.baseUrl;

  // Endpoints API - Avec le préfixe /api
  // Endpoints API - Avec le préfixe /api
  static String get stationsEndpoint => '/api/stations';
  static String get lignesEndpoint => '/api/lignes';
  static String get busEndpoint => '/api/bus';
  static String get ticketsEndpoint => '/api/tickets';
  static String get horairesEndpoint => '/api/horaires';
  static String get authEndpoint => '/api/auth';
  static String get utilisateursEndpoint => '/api/utilisateurs';
  static String get notificationsEndpoint => '/api/notifications';
  static const String trajetEndpoint = '/trajet'; // Nouvel endpoint
// Endpoint de santé pour vérifier la connexion au serveur
  static String get healthEndpoint => '/api/health';
  static const String seatsEndpoint = 'api/seats';

  // Délai de timeout pour les requêtes (en secondes)
  static const int requestTimeout = 10;

  // Mode de débogage
  static const bool debugMode = true;

  // Mode hors ligne - Désactivé
  static bool get offlineMode => false;

  // Fonction pour afficher les logs de débogage
  static void log(String message) {
    if (debugMode) {
      print('[$appName] $message');
    }
  }

  // Fonction utilitaire pour afficher l'URL complète d'un endpoint
  static String getFullUrl(String endpoint) {
    return apiUrl + endpoint;
  }

  // Fonction pour vérifier la connectivité au serveur
  static Future<bool> checkServerConnectivity() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = Duration(seconds: 5);

      final request = await client.getUrl(Uri.parse(apiUrl + healthEndpoint));
      final response = await request.close();

      client.close();
      return response.statusCode == 200;
    } catch (e) {
      log('Erreur de connectivité au serveur: $e');
      return false;
    }
  }
}
