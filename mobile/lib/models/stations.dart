class Station {
  final String id;
  final String nom;
  final String adresse;
  final String code;
  final double? distance;
  final Map<String, dynamic>? position;
  final String statut;
  final String? ligne;
  final String? ligne_id; // Ajout du champ ligne_id
  final String? type;
  final List<String>? busNumbers;
  final String? localisation;

  Station({
    required this.id,
    required this.nom,
    required this.adresse,
    required this.code,
    this.distance,
    this.position,
    this.statut = 'active',
    this.ligne,
    this.ligne_id, // Inclure dans le constructeur
    this.type,
    this.busNumbers,
    this.localisation,
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    print('Création d\'une station à partir du JSON:');
    print('JSON reçu: $json');

    try {
      // Extraire la position directement
      Map<String, dynamic>? positionData = json['position'];
      print('Données de position: $positionData');

      // Si la position est au format GeoJSON
      if (positionData != null &&
          positionData['type'] == 'Point' &&
          positionData['coordinates'] is List) {
        final coordinates = positionData['coordinates'] as List;
        if (coordinates.length >= 2) {
          // GeoJSON utilise [longitude, latitude]
          positionData = {
            'lat': coordinates[1].toDouble(),
            'lng': coordinates[0].toDouble(),
          };
          print('Position convertie en lat/lng: $positionData');
        }
      }

      final station = Station(
        id: json['_id'] ?? json['id'] ?? '',
        nom: json['nom'] ?? '',
        adresse: json['adresse'] ?? '',
        code: json['code'] ?? '',
        position: positionData,
        statut: json['statut'] ?? 'active',
        ligne: json['ligne'] != null
            ? (json['ligne'] is String ? json['ligne'] : json['ligne']['_id'])
            : null,
        ligne_id: json['ligne_id'],
        type: json['type'],
        busNumbers: json['busNumbers'] != null
            ? List<String>.from(json['busNumbers'])
            : null,
        localisation: json['localisation'] ?? '',
      );

      print('Station créée avec succès:');
      print('- ID: ${station.id}');
      print('- Nom: ${station.nom}');
      print(
          '- Coordonnées: ${station.coordonnees?.latitude}, ${station.coordonnees?.longitude}');
      return station;
    } catch (e) {
      print('Erreur lors de la création de la station: $e');
      print('JSON problématique: $json');
      rethrow;
    }
  }

  // Créer une station vide
  factory Station.empty() {
    return Station(
      id: '',
      nom: 'Station inconnue',
      adresse: '',
      code: '',
      statut: 'inactive',
    );
  }

  // Ajouter ce getter pour obtenir les coordonnées
  Coordinates? get coordonnees {
    if (position == null) return null;

    // Vérifier si la position est au format standard lat/lng
    if (position!.containsKey('lat') && position!.containsKey('lng')) {
      final dynamic latValue = position!['lat'];
      final dynamic lngValue = position!['lng'];

      if (latValue == null || lngValue == null) return null;

      double? lat;
      double? lng;

      // Conversion selon le type
      if (latValue is double) {
        lat = latValue;
      } else if (latValue is int) {
        lat = latValue.toDouble();
      } else if (latValue is String) {
        lat = double.tryParse(latValue);
      }

      if (lngValue is double) {
        lng = lngValue;
      } else if (lngValue is int) {
        lng = lngValue.toDouble();
      } else if (lngValue is String) {
        lng = double.tryParse(lngValue);
      }

      // Vérifier que les coordonnées sont valides
      if (lat != null &&
          lng != null &&
          lat != 0 &&
          lng != 0 &&
          lat >= -90 &&
          lat <= 90 &&
          lng >= -180 &&
          lng <= 180) {
        return Coordinates(latitude: lat, longitude: lng);
      }
    }

    // Vérifier si la position est au format GeoJSON
    if (position!.containsKey('coordinates') && position!.containsKey('type')) {
      final type = position!['type'];
      final coordinates = position!['coordinates'];

      if (type == 'Point' && coordinates is List && coordinates.length >= 2) {
        // GeoJSON utilise [longitude, latitude]
        final double lng = coordinates[0].toDouble();
        final double lat = coordinates[1].toDouble();

        if (lat != 0 &&
            lng != 0 &&
            lat >= -90 &&
            lat <= 90 &&
            lng >= -180 &&
            lng <= 180) {
          return Coordinates(latitude: lat, longitude: lng);
        }
      }
    }

    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'adresse': adresse,
      'code': code,
      'position': position,
      'statut': statut,
      'ligne': ligne,
      'ligne_id': ligne_id, // Inclure dans le JSON
      'type': type,
      'localisation': localisation,
    };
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
