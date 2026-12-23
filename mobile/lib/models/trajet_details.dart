import 'package:app_pfe/models/bus.dart';
import 'package:app_pfe/models/stations.dart';
import 'package:app_pfe/models/ligne.dart';
import 'package:app_pfe/models/bus_position.dart';

class TrajetDetails {
  String bus_id;
  Ligne ligne;
  final Bus bus; // ✅ Bus complet
  final Station station_depart;
  final Station station_arrivee;
  HoraireTrajet horaire;
  final Station stationActuelle;
  final int stationActuelleIndex;
  final int stationSelectionneeIndex;
  final int minutesDepuisDepart;
  final List<StationInfo> stations;
  final String destination;
  final BusPosition? busPosition;
  String busNumber;

  TrajetDetails({
    required this.bus_id,
    required this.ligne,
    required this.bus,
    required this.busNumber,
    required this.station_depart,
    required this.station_arrivee,
    required this.horaire,
    required this.stationActuelle,
    required this.stationActuelleIndex,
    required this.stationSelectionneeIndex,
    required this.minutesDepuisDepart,
    required this.stations,
    required this.destination,
    this.busPosition,
  });

  factory TrajetDetails.fromJson(Map<String, dynamic> json) {
    try {
      // Extraire correctement l'ID du bus et le numéro de bus
      final String busId = json['horaire']?['bus_id'] ?? json['bus_id'] ?? '';

      // Extraire le numéro de bus de plusieurs sources possibles
      final String busNumber = json['ligne']?['numero'] ??
          json['busNumber'] ??
          json['horaire']?['busNumber'] ??
          json['bus']?['numero'] ??
          '';

      // Créer l'objet Bus avec le nouveau constructeur
      final Bus bus = json['bus'] is Map<String, dynamic>
          ? Bus.fromJson(json['bus'])
          : Bus.empty();

      // Créer l'objet Ligne
      final Ligne ligne = json['ligne'] is Map<String, dynamic>
          ? Ligne.fromJson(json['ligne'])
          : Ligne(
              id: '',
              nom: 'Ligne inconnue',
              numero: busNumber.isNotEmpty ? busNumber : '1',
              statut: 'unknown',
            );

      // Créer les objets Station
      final Station stationDepart =
          json['station_depart'] is Map<String, dynamic>
              ? Station.fromJson(json['station_depart'])
              : Station.empty();

      final Station stationArrivee =
          json['station_arrivee'] is Map<String, dynamic>
              ? Station.fromJson(json['station_arrivee'])
              : Station.empty();

      // Créer l'objet HoraireTrajet
      final HoraireTrajet horaire = json['horaire'] is Map<String, dynamic>
          ? HoraireTrajet.fromJson(json['horaire'])
          : HoraireTrajet(
              jour: 'Aujourd\'hui', depart: '08:00', arrivee: '09:00');

      // Créer la station actuelle
      Station stationActuelle = Station.empty();
      int stationActuelleIndex = json['stationActuelleIndex'] ?? -1;
      int stationSelectionneeIndex = json['stationSelectionneeIndex'] ?? -1;
      int minutesDepuisDepart = json['minutesDepuisDepart'] ?? 0;

      if (json['stationActuelle'] is Map<String, dynamic>) {
        stationActuelle = Station.fromJson(json['stationActuelle']);
      } else if (json['stations'] is List &&
          stationActuelleIndex >= 0 &&
          stationActuelleIndex < (json['stations'] as List).length) {
        stationActuelle = Station.fromJson(
          json['stations'][stationActuelleIndex],
        );
      }

      // Extraire la destination
      String destination = json['destination'] ??
          json['bus']?['stationArrivee']?['nom'] ??
          bus.stationArrivee.nom ??
          'Destination inconnue';

      // Créer la liste des stations
      List<StationInfo> stations = [];
      if (json['stations'] is List) {
        stations = (json['stations'] as List)
            .map((station) => StationInfo.fromJson(station))
            .toList();
      }

      // Créer la position du bus
      BusPosition? busPosition;
      if (json['busPosition'] is Map<String, dynamic>) {
        busPosition = BusPosition.fromJson(json['busPosition']);
      }

      // Créer et retourner l'objet TrajetDetails
      return TrajetDetails(
        bus_id: busId,
        busNumber: busNumber,
        bus: bus,
        ligne: ligne,
        station_depart: stationDepart,
        station_arrivee: stationArrivee,
        horaire: horaire,
        stationActuelle: stationActuelle,
        stationActuelleIndex: stationActuelleIndex,
        stationSelectionneeIndex: stationSelectionneeIndex,
        minutesDepuisDepart: minutesDepuisDepart,
        stations: stations,
        destination: destination,
        busPosition: busPosition,
      );
    } catch (e) {
      print('Erreur lors de la création du TrajetDetails: $e');
      // Retourner un objet par défaut en cas d'erreur
      return TrajetDetails(
        bus_id: '',
        busNumber: '',
        bus: Bus.empty(),
        ligne: Ligne(id: '', nom: 'Ligne 1', numero: '1', statut: 'unknown'),
        station_depart: Station.empty(),
        station_arrivee: Station.empty(),
        horaire: HoraireTrajet(
            jour: 'Aujourd\'hui', depart: '08:00', arrivee: '09:00'),
        stationActuelle: Station.empty(),
        stationActuelleIndex: -1,
        stationSelectionneeIndex: -1,
        minutesDepuisDepart: 0,
        stations: [],
        destination: 'Destination inconnue',
        busPosition: null,
      );
    }
  }

  // Add an empty factory constructor for TrajetDetails
  factory TrajetDetails.empty() {
    return TrajetDetails(
      bus_id: '',
      busNumber: '',
      bus: Bus.empty(), // Assuming Bus model has an empty factory
      ligne: Ligne(
          id: '',
          nom: 'Ligne inconnue',
          numero: '',
          statut: 'unknown'), // Assuming Ligne model has a suitable constructor
      station_depart:
          Station.empty(), // Assuming Station model has an empty factory
      station_arrivee:
          Station.empty(), // Assuming Station model has an empty factory
      horaire: HoraireTrajet(
          jour: 'Aujourd\'hui',
          depart: '00:00',
          arrivee:
              '00:00'), // Assuming HoraireTrajet model has a suitable constructor
      stationActuelle: Station.empty(),
      stationActuelleIndex: -1,
      stationSelectionneeIndex: -1,
      minutesDepuisDepart: 0,
      stations: [],
      destination: 'Destination inconnue',
      busPosition: null,
    );
  }

  // Getter pour obtenir la distance du trajet
  double? get distance => bus.distance;

  // Getter pour vérifier si le bus a des coordonnées valides
  bool get hasValidCoordinates => bus.hasValidCoordinates;

  // Getter pour obtenir la description du trajet
  String get trajetDescription => bus.trajetDescription;
}

class StationInfo {
  final String id;
  final String nom;
  int tempsArret; // Temps d'arrêt à cette station (en minutes)
  String statut;
  String? statutTexte; // Texte descriptif du statut pour l'UI
  // Statuts possibles: 'visitee', 'actuelle', 'prochaine', 'a_venir', 'selectionnee'
  final Coordinates coordonnees;

  // Champs modifiables
  String? heureArrivee;
  int minutesDepuisDepart = 0; // Temps depuis le départ en minutes

  StationInfo({
    required this.id,
    required this.nom,
    required this.tempsArret,
    required this.statut,
    this.statutTexte,
    required this.coordonnees,
    this.heureArrivee,
    this.minutesDepuisDepart = 0,
  });

  factory StationInfo.fromJson(Map<String, dynamic> json) {
    // Extraire les coordonnées (avec valeurs par défaut au centre de Gabès)
    double latitude = 33.881866;
    double longitude = 10.095794;

    // Vérifier si la position est au format standard lat/lng
    if (json['position'] != null) {
      Map<String, dynamic> position = json['position'];
      if (position.containsKey('lat') && position.containsKey('lng')) {
        // Conversion sécurisée avec valeurs par défaut
        latitude = _parseCoordinate(position['lat']) ?? latitude;
        longitude = _parseCoordinate(position['lng']) ?? longitude;
      }
      // Vérifier si la position est au format GeoJSON
      else if (position.containsKey('coordinates') &&
          position.containsKey('type')) {
        final coordinates = position['coordinates'];
        if (coordinates is List && coordinates.length >= 2) {
          // GeoJSON utilise [longitude, latitude]
          longitude = _parseCoordinate(coordinates[0]) ?? longitude;
          latitude = _parseCoordinate(coordinates[1]) ?? latitude;
        }
      }
    }

    // Vérifier si les coordonnées sont dans le champ 'coordonnees'
    else if (json['coordonnees'] != null) {
      Map<String, dynamic> coords = json['coordonnees'];
      if (coords.containsKey('latitude') && coords.containsKey('longitude')) {
        latitude = _parseCoordinate(coords['latitude']) ?? latitude;
        longitude = _parseCoordinate(coords['longitude']) ?? longitude;
      }
    }

    // Valider les coordonnées
    if (latitude == 0.0 ||
        longitude == 0.0 ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      // Réinitialiser aux valeurs par défaut si invalides
      latitude = 33.881866;
      longitude = 10.095794;
    }

    return StationInfo(
      id: json['id'] ?? json['_id'] ?? '',
      nom: json['nom'] ?? 'Station inconnue',
      tempsArret: json['tempsArret'] ?? 5,
      statut: json['statut'] ?? 'a_venir',
      statutTexte: json['statutTexte'],
      coordonnees: Coordinates(latitude: latitude, longitude: longitude),
      heureArrivee: json['heureArrivee'],
      minutesDepuisDepart: json['minutesDepuisDepart'] ?? 0,
    );
  }

  // Méthode utilitaire pour la conversion sécurisée en double
  static double? _parseCoordinate(dynamic value) {
    if (value == null) return null;

    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (_) {
        return null;
      }
    }

    return null;
  }
}

class Coordinates {
  final double latitude;
  final double longitude;

  Coordinates({
    required this.latitude,
    required this.longitude,
  });
}

class HoraireTrajet {
  String jour; // Non-final pour permettre la modification
  String depart; // Non-final pour permettre la modification
  late final String arrivee;

  HoraireTrajet({
    required this.jour,
    required this.depart,
    required this.arrivee,
  });

  factory HoraireTrajet.fromJson(Map<String, dynamic> json) {
    // Extraire le jour, avec valeur par défaut
    String jour = json['jour'] ?? 'Aujourd\'hui';

    // Extraire l'heure de départ, avec valeur par défaut
    String depart = json['depart'] ?? '08:00';

    // Si heure_depart est présent, l'utiliser en priorité (format MongoDB)
    if (json['heure_depart'] != null) {
      depart = json['heure_depart'];
    }

    // Extraire l'heure d'arrivée, avec valeur par défaut
    String arrivee = json['arrivee'] ?? '09:00';

    return HoraireTrajet(
      jour: jour,
      depart: depart,
      arrivee: arrivee,
    );
  }

  Map<String, dynamic> toJson() {
    return {'jour': jour, 'depart': depart, 'arrivee': arrivee};
  }
}
