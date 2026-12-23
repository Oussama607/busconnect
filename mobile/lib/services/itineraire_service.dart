import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ItineraireService {
  // Singleton pattern
  static final ItineraireService _instance = ItineraireService._internal();
  
  factory ItineraireService() {
    return _instance;
  }
  
  ItineraireService._internal();

  /// Récupère l'itinéraire complet pour une ligne spécifique
  Future<Map<String, dynamic>?> getItineraireForLigne(String ligneId) async {
    try {
      final url = '${Config.apiUrl}/api/lignes/$ligneId/itineraire';
      Config.log('Récupération de l\'itinéraire pour la ligne: $ligneId');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else if (response.statusCode == 404) {
        Config.log('Itinéraire non trouvé pour la ligne: $ligneId');
        return null;
      } else {
        throw Exception('Erreur lors de la récupération de l\'itinéraire: ${response.statusCode}');
      }
    } catch (e) {
      Config.log('Erreur dans getItineraireForLigne: $e');
      throw Exception('Erreur lors de la récupération de l\'itinéraire: $e');
    }
  }

  /// Récupère les stations d'un itinéraire spécifique
  Future<List<dynamic>> getStationsForItineraire(String itineraireId) async {
    try {
      final url = '${Config.apiUrl}/api/itineraires/$itineraireId/stations';
      Config.log('Récupération des stations pour l\'itinéraire: $itineraireId');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data;
      } else if (response.statusCode == 404) {
        Config.log('Stations non trouvées pour l\'itinéraire: $itineraireId');
        return [];
      } else {
        throw Exception('Erreur lors de la récupération des stations: ${response.statusCode}');
      }
    } catch (e) {
      Config.log('Erreur dans getStationsForItineraire: $e');
      throw Exception('Erreur lors de la récupération des stations: $e');
    }
  }

  /// Récupère l'itinéraire entre deux stations
  Future<Map<String, dynamic>?> getItineraireBetweenStations(
    String departStationId, 
    String arrivalStationId,
    {String? ligneId}
  ) async {
    try {
      String url = '${Config.apiUrl}/api/itineraires/stations?depart=$departStationId&arrivee=$arrivalStationId';
      
      // Ajouter l'ID de la ligne si fourni
      if (ligneId != null) {
        url += '&ligne=$ligneId';
      }
      
      Config.log('Récupération de l\'itinéraire entre stations: $departStationId -> $arrivalStationId');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data;
      } else if (response.statusCode == 404) {
        Config.log('Itinéraire non trouvé entre les stations');
        return null;
      } else {
        throw Exception('Erreur lors de la récupération de l\'itinéraire: ${response.statusCode}');
      }
    } catch (e) {
      Config.log('Erreur dans getItineraireBetweenStations: $e');
      throw Exception('Erreur lors de la récupération de l\'itinéraire: $e');
    }
  }

  /// Calcule le temps de trajet estimé entre deux stations
  Future<int> calculateTravelTime(String departStationId, String arrivalStationId, {String? ligneId}) async {
    try {
      // Essayer d'obtenir l'itinéraire entre les stations
      final itineraire = await getItineraireBetweenStations(
        departStationId, 
        arrivalStationId,
        ligneId: ligneId
      );
      
      if (itineraire != null && itineraire['duree'] != null) {
        // Si l'API fournit directement la durée
        return itineraire['duree'] as int;
      } else if (itineraire != null && itineraire['stations'] != null) {
        // Calculer la durée basée sur la distance et une vitesse moyenne
        final List<dynamic> stations = itineraire['stations'];
        double totalDistance = 0.0;
        
        for (int i = 0; i < stations.length - 1; i++) {
          if (stations[i]['position'] != null && stations[i+1]['position'] != null) {
            final double lat1 = stations[i]['position']['lat'];
            final double lng1 = stations[i]['position']['lng'];
            final double lat2 = stations[i+1]['position']['lat'];
            final double lng2 = stations[i+1]['position']['lng'];
            
            totalDistance += _calculateDistance(lat1, lng1, lat2, lng2);
          }
        }
        
        // Vitesse moyenne en km/h
        const double averageSpeed = 30.0;
        
        // Temps en minutes = (distance en km / vitesse en km/h) * 60
        final int travelTimeMinutes = ((totalDistance / averageSpeed) * 60).round();
        
        return travelTimeMinutes;
      }
      
      // Valeur par défaut si aucun calcul n'est possible
      return 30;
    } catch (e) {
      Config.log('Erreur dans calculateTravelTime: $e');
      // Retourner une estimation par défaut en cas d'erreur
      return 30;
    }
  }
  
  /// Calcule la distance en kilomètres entre deux points géographiques (formule de Haversine)
  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371; // Rayon de la Terre en km
    
    // Convertir en radians
    final double dLat = _toRadians(lat2 - lat1);
    final double dLng = _toRadians(lng2 - lng1);
    
    // Formule de Haversine
    final double a = 
      _sin(dLat/2) * _sin(dLat/2) +
      _cos(_toRadians(lat1)) * _cos(_toRadians(lat2)) * 
      _sin(dLng/2) * _sin(dLng/2);
    
    final double c = 2 * _atan2(_sqrt(a), _sqrt(1-a));
    final double distance = earthRadius * c;
    
    return distance;
  }
  
  // Fonctions mathématiques utilitaires
  double _toRadians(double degree) {
    return degree * (3.141592653589793 / 180);
    
  }
  
  double _sin(double x) {
    return double.parse(x.sin().toStringAsFixed(10));
  }
  
  double _cos(double x) {
    return double.parse(x.abs().toStringAsFixed(10));
  }
  
  double _sqrt(double x) {
    return double.parse(x.x.sqrt().toStringAsFixed(10));
  }
  
  double _atan2(double y, double x) {
    return double.parse(y.x.atan2(x).toStringAsFixed(10));
  }
}

extension on double {
  get x => null;

  sin() {}
}
