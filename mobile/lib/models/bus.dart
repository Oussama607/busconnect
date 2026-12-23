import 'dart:math';
import 'stations.dart';

class Bus {
  final String id;
  final String numero;
  final String matricule;
  final int capacite;
  final String type;
  final String statut;
  final Station stationDepart;
  final Station stationArrivee;
  final List<Station>? trajet;
  final Map<String, dynamic>? ligne_id;

  Bus({
    required this.id,
    required this.numero,
    required this.matricule,
    required this.capacite,
    required this.type,
    required this.statut,
    required this.stationDepart,
    required this.stationArrivee,
    this.trajet,
    this.ligne_id,
  });

  factory Bus.fromJson(Map<String, dynamic> json) {
    print('Création d\'un bus à partir du JSON:');
    print('JSON reçu: $json');

    try {
      final bus = Bus(
        id: json['_id'] ?? json['id'] ?? '',
        numero: json['numero'] ?? '',
        matricule: json['matricule'] ?? '',
        capacite: json['capacite'] ?? 0,
        type: json['type'] ?? '',
        statut: json['statut'] ?? 'disponible',
        stationDepart: json['station_depart'] != null
            ? Station.fromJson(json['station_depart'])
            : Station.empty(),
        stationArrivee: json['station_arrivee'] != null
            ? Station.fromJson(json['station_arrivee'])
            : Station.empty(),
        trajet: json['trajet'] != null
            ? (json['trajet'] as List)
                .map((station) => Station.fromJson(station))
                .toList()
            : null,
        ligne_id: json['ligne_id'] is Map ? json['ligne_id'] : null,
      );

      print('Bus créé avec succès:');
      print('- ID: ${bus.id}');
      print('- Numéro: ${bus.numero}');
      print('- Distance: ${bus.distance}');
      return bus;
    } catch (e) {
      print('Erreur lors de la création du bus: $e');
      print('JSON problématique: $json');
      rethrow;
    }
  }

  // Factory constructor pour créer un bus vide
  factory Bus.empty() {
    return Bus(
      id: '',
      numero: '',
      matricule: '',
      capacite: 0,
      type: '',
      statut: 'hors service',
      stationDepart: Station.empty(),
      stationArrivee: Station.empty(),
      trajet: null,
      ligne_id: null,
    );
  }

  // Calculer la distance entre les stations de départ et d'arrivée
  double? get distance {
    final coordDepart = stationDepart.coordonnees;
    final coordArrivee = stationArrivee.coordonnees;

    if (coordDepart == null || coordArrivee == null) {
      return null;
    }

    return calculateHaversineDistance(
      coordDepart.latitude,
      coordDepart.longitude,
      coordArrivee.latitude,
      coordArrivee.longitude,
    );
  }

  // Formule de Haversine pour calculer la distance entre deux points GPS
  static double calculateHaversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371; // Rayon de la Terre en kilomètres

    // Conversion des degrés en radians
    double dLat = _degreesToRadians(lat2 - lat1);
    double dLon = _degreesToRadians(lon2 - lon1);

    // Formule de Haversine
    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    // Distance en kilomètres
    return earthRadius * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * (pi / 180);
  }

  // Méthode pour obtenir une description du trajet
  String get trajetDescription {
    return '${stationDepart.nom} → ${stationArrivee.nom}';
  }

  // Méthode pour vérifier si le bus a des coordonnées valides
  bool get hasValidCoordinates {
    return stationDepart.coordonnees != null &&
        stationArrivee.coordonnees != null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numero': numero,
      'matricule': matricule,
      'capacite': capacite,
      'type': type,
      'statut': statut,
      'station_depart': stationDepart.toJson(),
      'station_arrivee': stationArrivee.toJson(),
      'trajet': trajet?.map((station) => station.toJson()).toList(),
      'ligne_id': ligne_id,
      'distance': distance,
    };
  }
}
