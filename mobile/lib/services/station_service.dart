import 'dart:convert';
import 'dart:math';
import 'package:app_pfe/models/horaire.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../config.dart';
import '../models/stations.dart';
import '../models/trajet_details.dart';
import '../models/bus_position.dart';
import '../utils/geo_utils.dart';

class StationService {
  Future<List<Station>> getStations() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}${Config.stationsEndpoint}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Station.fromJson(json)).toList();
      } else {
        return _generateRandomStations();
      }
    } catch (e) {
      print('Erreur lors de la récupération des stations: $e');
      return _generateRandomStations();
    }
  }

  List<Station> _generateRandomStations() {
    final List<Station> stations = [];
    final Random random = Random();

    final stationData = [
      {'id': '1', 'nom': 'Station ZEN', 'code': '01012', 'adresse': 'beb bhar'},
      {
        'id': '2',
        'nom': 'Station Essobkha',
        'code': '01016',
        'adresse': 'Essobkha'
      },
      {
        'id': '3',
        'nom': 'Station sidi boulbaba',
        'code': '01018',
        'adresse': 'Gabes Medina'
      },
      {
        'id': '4',
        'nom': 'Station Teboulbou',
        'code': '01010',
        'adresse': 'Teboulbou'
      },
      {
        'id': '5',
        'nom': 'Station ISG gabes',
        'code': '01015',
        'adresse': 'Al Manzel-gabes'
      },
    ];

    for (var data in stationData) {
      final lat = 33.881866 + (random.nextDouble() - 0.5) * 0.02;
      final lng = 10.095794 + (random.nextDouble() - 0.5) * 0.02;

      stations.add(
        Station(
          id: data['id']!,
          nom: data['nom']!,
          adresse: data['adresse']!,
          code: data['code']!,
          distance: GeoUtils.calculateDistance(33.881866, 10.095794, lat, lng),
          position: {'lat': lat, 'lng': lng},
          statut: 'active',
          ligne: 'L${random.nextInt(3) + 1}',
          type: 'standard',
          busNumbers: [
            'L${random.nextInt(3) + 1}',
            'L${random.nextInt(3) + 1}'
          ],
          localisation: data['adresse'],
        ),
      );
    }

    stations.sort((a, b) => a.distance!.compareTo(b.distance!));
    return stations;
  }

  Future<List<String>> getBusIds() async {
    final response = await http.get(Uri.parse('${Config.apiUrl}/api/bus'));
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map<String>((bus) => bus['_id'].toString()).toList();
    } else {
      throw Exception('Impossible de récupérer les bus');
    }
  }

  Future<List<Station>> getNearbyStations([Position? userPosition]) async {
    try {
      Position? position = userPosition;
      if (position == null) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            throw Exception('Permission de localisation refusée');
          }
        }

        if (permission == LocationPermission.deniedForever) {
          return _generateRandomStations();
        }

        try {
          position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 10),
          );
          print(
              'Position obtenue: ${position.latitude}, ${position.longitude}');
        } catch (e) {
          print('Erreur position: $e');
          return _generateRandomStations();
        }
      }

      List<Station> stations = await getStations();
      if (stations.isEmpty) {
        return _generateRandomStations();
      }

      List<Station> nearbyStations = [];

      for (var station in stations) {
        double distanceInKm;
        double? stationLat;
        double? stationLng;

        if (station.position != null) {
          if (station.position!.containsKey('lat') &&
              station.position!.containsKey('lng')) {
            stationLat = _parseDouble(station.position!['lat']);
            stationLng = _parseDouble(station.position!['lng']);
          } else if (station.position!.containsKey('coordinates') &&
              station.position!.containsKey('type')) {
            var coordinates = station.position!['coordinates'];
            if (coordinates is List && coordinates.length >= 2) {
              stationLng = _parseDouble(coordinates[0]);
              stationLat = _parseDouble(coordinates[1]);
            }
          }

          if (stationLat != null && stationLng != null) {
            distanceInKm = GeoUtils.calculateDistance(
              position.latitude,
              position.longitude,
              stationLat,
              stationLng,
            );

            // Vérifier si le calcul a échoué
            if (distanceInKm < 0) {
              distanceInKm = 0.5 + Random().nextDouble() * 4.5;
            }

            distanceInKm = double.parse(distanceInKm.toStringAsFixed(1));
            if (distanceInKm == 0.0) distanceInKm = 0.1;
          } else {
            distanceInKm = 0.5 + Random().nextDouble() * 4.5;
            distanceInKm = double.parse(distanceInKm.toStringAsFixed(1));
          }
        } else {
          distanceInKm = 0.5 + Random().nextDouble() * 4.5;
          distanceInKm = double.parse(distanceInKm.toStringAsFixed(1));
        }

        nearbyStations.add(Station(
          id: station.id,
          nom: station.nom,
          adresse: station.adresse,
          code: station.code,
          distance: distanceInKm,
          position: station.position,
          statut: station.statut,
          ligne: station.ligne,
          type: station.type,
          busNumbers: station.busNumbers,
          localisation: station.localisation,
        ));
      }

      nearbyStations
          .sort((a, b) => (a.distance ?? 0.0).compareTo(b.distance ?? 0.0));
      return nearbyStations;
    } catch (e) {
      print('Erreur lors de la récupération des stations à proximité: $e');
      return _generateRandomStations();
    }
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  // Get details for a specific station
  Future<Station> getStationDetails(String stationId) async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '${Config.apiUrl}${Config.stationsEndpoint}/$stationId/details',
            ),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return Station.fromJson(json.decode(response.body));
      } else {
        // Si l'API échoue, générer une station fictive
        final stations = _generateRandomStations();
        return stations.firstWhere(
          (station) => station.id == stationId,
          orElse: () => stations.first,
        );
      }
    } catch (e) {
      print('Erreur lors de la récupération des détails de la station: $e');

      // En cas d'erreur, générer une station fictive
      final stations = _generateRandomStations();
      return stations.firstWhere(
        (station) => station.id == stationId,
        orElse: () => stations.first,
      );
    }
  }

  // Méthode modifiée pour accepter le paramètre heureDepart
  Future<List<TrajetDetails>> getTrajetDetails(String stationId,
      [String? busId, String? heureDepart]) async {
    try {
      // Construction de l'URL avec les paramètres
      String url =
          '${Config.apiUrl}${Config.stationsEndpoint}/$stationId/trajet';
      List<String> queryParams = [];

      if (busId != null && busId.isNotEmpty) {
        queryParams.add('bus_id=$busId');
        print('Ajout du paramètre bus_id=$busId à la requête');
      }

      if (heureDepart != null && heureDepart.isNotEmpty) {
        queryParams.add('heure_depart=$heureDepart');
        print('Ajout du paramètre heure_depart=$heureDepart à la requête');
      }

      if (queryParams.isNotEmpty) {
        url += '?${queryParams.join('&')}';
      }

      print('Appel API pour trajet: GET $url');

      // Ajouter un paramètre pour éviter le cache
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      url += url.contains('?') ? '&t=$timestamp' : '?t=$timestamp';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final now = DateTime.now();

        // Debug: imprimer quelques informations sur les données reçues
        if (data.isNotEmpty && data[0] is Map) {
          final firstItem = data[0];
          print(
              'Premier trajet reçu: Bus=${firstItem['ligne']?['numero'] ?? 'non spécifié'}, ' +
                  'Départ=${firstItem['horaire']?['depart'] ?? 'non spécifié'}');

          // IMPORTANT: Afficher les heures d'arrivée de chaque station
          if (firstItem['stations'] != null && firstItem['stations'] is List) {
            print('Heures d\'arrivée calculées par le backend:');
            for (var station in firstItem['stations']) {
              print(
                  '- ${station['nom']}: ${station['heureArrivee'] ?? 'non défini'}');
            }
          }
        }

        // CORRECTION: Ne pas modifier les heures d'arrivée reçues du backend
        List<TrajetDetails> trajets = data.map((json) {
          // Vérifier la présence du numéro de bus
          if (json['ligne'] != null && busId != null && busId.isNotEmpty) {
            // S'assurer que le numéro de bus est correctement défini dans les données
            json['ligne']['numero'] = busId;
          }

          // Traiter l'horaire
          if (json['horaire'] != null) {
            json['horaire']['jour'] = json['horaire']['jour'] ?? "Aujourd'hui";

            // FORCER l'utilisation de l'heureDepart si fournie MAIS uniquement pour le départ
            if (heureDepart != null && heureDepart.isNotEmpty) {
              json['horaire']['depart'] = heureDepart;
            }
            // Valider l'heure de départ
            else if (json['horaire']['depart'] == null ||
                json['horaire']['depart'].toString().isEmpty) {
              // Générer une heure de départ dans le futur si non définie
              final futureTime = now.add(const Duration(minutes: 30));
              json['horaire']['depart'] =
                  '${futureTime.hour.toString().padLeft(2, '0')}:${futureTime.minute.toString().padLeft(2, '0')}';
            }
          }

          // Traiter les stations
          if (json['stations'] != null && json['stations'] is List) {
            // IMPORTANT: Ne pas recalculer les heures d'arrivée des stations
            // Juste assurer que statut et statutTexte sont correctement définis
            for (var i = 0; i < json['stations'].length; i++) {
              var station = json['stations'][i];

              // Si c'est la station sélectionnée
              if (station['id'] == stationId) {
                station['statut'] = 'selectionnee';

                // Mettre à jour le texte uniquement si l'heure d'arrivée est définie
                if (station['heureArrivee'] != null &&
                    station['heureArrivee'].toString().isNotEmpty) {
                  try {
                    final arrivalParts = station['heureArrivee'].split(':');
                    final arrivalTime = DateTime(now.year, now.month, now.day,
                        int.parse(arrivalParts[0]), int.parse(arrivalParts[1]));

                    int minutesUntil = arrivalTime.difference(now).inMinutes;

                    // Si l'heure est dans le passé aujourd'hui
                    if (minutesUntil < 0) {
                      // Soit c'est pour demain, soit le bus est déjà passé
                      DateTime tomorrowArrival =
                          arrivalTime.add(const Duration(days: 1));
                      minutesUntil = tomorrowArrival.difference(now).inMinutes;

                      station['statutTexte'] =
                          'Station sélectionnée (Arrivée à ${station['heureArrivee']} - dans $minutesUntil min, demain)';
                    } else {
                      station['statutTexte'] =
                          'Station sélectionnée (Arrivée à ${station['heureArrivee']} - dans $minutesUntil min)';
                    }
                  } catch (e) {
                    station['statutTexte'] =
                        'Station sélectionnée (Arrivée à ${station['heureArrivee']})';
                  }
                } else {
                  station['statutTexte'] = 'Station sélectionnée';
                }
              }
            }
          }

          return TrajetDetails.fromJson(json);
        }).toList();

        return trajets;
      } else {
        Config.log('Erreur API: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      Config.log('Erreur lors de la récupération des détails du trajet: $e');
      return [];
    }
  }

  Future<List<Horaire>> getHorairesForStation(String stationId) async {
    try {
      final url =
          '${Config.apiUrl}${Config.stationsEndpoint}/$stationId/horaires';
      print('Récupération des horaires pour la station: GET $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Horaires récupérés: ${data.length}');

        // Obtenir l'heure actuelle
        final now = DateTime.now();

        // Convertir les données JSON en objets Horaire
        List<Horaire> horaires = data.map((json) {
          // S'assurer que l'heure est au bon format
          if (json['heure'] != null) {
            String heure = json['heure'];

            // Vérifier si l'heure est au format HH:mm
            final List<String> timeParts = heure.split(':');
            if (timeParts.length == 2) {
              int? hour = int.tryParse(timeParts[0]);
              int? minute = int.tryParse(timeParts[1]);

              // Vérifier que l'heure et les minutes sont valides
              if (hour == null ||
                  minute == null ||
                  hour < 0 ||
                  hour > 23 ||
                  minute < 0 ||
                  minute > 59) {
                // Corriger avec l'heure actuelle plus un décalage aléatoire
                final Random random = Random();
                final int minutesOffset =
                    5 + random.nextInt(55); // Entre 5 et 60 minutes

                final DateTime futureTime =
                    now.add(Duration(minutes: minutesOffset));
                heure =
                    '${futureTime.hour.toString().padLeft(2, '0')}:${futureTime.minute.toString().padLeft(2, '0')}';

                // Mettre à jour minutesUntil
                json['minutesUntil'] = minutesOffset;

                print('Heure corrigée: $heure');
              } else {
                // Calculer les minutes jusqu'à l'heure spécifiée
                final DateTime scheduleTime = DateTime(
                  now.year,
                  now.month,
                  now.day,
                  hour,
                  minute,
                );

                // Si l'heure est dans le passé aujourd'hui, considérer que c'est pour demain
                DateTime targetTime = scheduleTime;
                if (scheduleTime.isBefore(now)) {
                  targetTime = scheduleTime.add(const Duration(days: 1));
                }

                // Calculer la différence en minutes
                final int minutesUntil = targetTime.difference(now).inMinutes;
                json['minutesUntil'] = minutesUntil;

                print('Minutes jusqu\'au prochain passage: $minutesUntil');
              }

              // Mettre à jour l'heure dans le JSON
              json['heure'] = heure;
            } else {
              // Format d'heure invalide, créer une heure future aléatoire
              final Random random = Random();
              final int minutesOffset =
                  5 + random.nextInt(55); // Entre 5 et 60 minutes

              final DateTime futureTime =
                  now.add(Duration(minutes: minutesOffset));
              json['heure'] =
                  '${futureTime.hour.toString().padLeft(2, '0')}:${futureTime.minute.toString().padLeft(2, '0')}';
              json['minutesUntil'] = minutesOffset;

              print('Format d\'heure invalide corrigé: ${json['heure']}');
            }
          } else {
            // Pas d'heure définie, créer une heure future aléatoire
            final Random random = Random();
            final int minutesOffset =
                5 + random.nextInt(55); // Entre 5 et 60 minutes

            final DateTime futureTime =
                now.add(Duration(minutes: minutesOffset));
            json['heure'] =
                '${futureTime.hour.toString().padLeft(2, '0')}:${futureTime.minute.toString().padLeft(2, '0')}';
            json['minutesUntil'] = minutesOffset;

            print(
                'Heure non définie, création d\'une valeur: ${json['heure']}');
          }

          // Créer l'objet DateTime pour time
          DateTime time;
          try {
            final String timeStr = json['heure'];
            final List<String> timeParts = timeStr.split(':');
            final int hour = int.parse(timeParts[0]);
            final int minute = int.parse(timeParts[1]);

            time = DateTime(now.year, now.month, now.day, hour, minute);
            if (time.isBefore(now)) {
              time = time.add(const Duration(days: 1));
            }
          } catch (e) {
            // En cas d'erreur, utiliser l'heure actuelle + 30 minutes
            time = now.add(const Duration(minutes: 30));
            print('Erreur lors de la création de DateTime: $e');
          }

          // Mettre à jour le retard si nécessaire
          bool isLate = json['isLate'] ?? false;
          int delay = json['delay'] ?? 0;

          // Si le délai n'est pas défini, générer une valeur aléatoire avec une faible probabilité
          if (!isLate && delay == 0) {
            final Random random = Random();
            if (random.nextDouble() < 0.2) {
              // 20% de chances d'avoir un retard
              isLate = true;
              delay = 1 + random.nextInt(10); // Retard entre 1 et 10 minutes
            }
          }

          return Horaire(
            id: json['_id'] ?? '', // ✅ très important
            busNumber: json['busNumber'] ?? 'N/A',
            destination: json['destination'] ?? 'Inconnu',
            heure: json['heure'],
            time: time,
            minutesUntil: json['minutesUntil'],
            isLate: isLate,
            delay: delay,
            isStartStation: json['isStartStation'] ?? false,
            isEndStation: json['isEndStation'] ?? false,
            minutesFromStart: json['minutesFromStart'] ?? 0,
            tempsArret: json['tempsArret'] ?? 5,
            bus_id: json['bus_id'] ?? '',
          );
        }).toList();

        // Trier les horaires par minutes d'attente
        horaires.sort((a, b) => a.minutesUntil.compareTo(b.minutesUntil));

        return horaires;
      } else {
        print(
            'Erreur lors de la récupération des horaires: ${response.statusCode}');
        return _generateSampleHoraires(); // Retourner des horaires de test
      }
    } catch (e) {
      print('Exception lors de la récupération des horaires: $e');
      return _generateSampleHoraires(); // Retourner des horaires de test
    }
  }

  // Méthode pour générer des horaires de test
  Future<List<Horaire>> _generateSampleHoraires() async {
    final now = DateTime.now();
    final Random random = Random();
    final List<Horaire> horaires = [];

    final List<String> busIds = await getBusIds(); // ✅ obtenir des vrais ID

    for (int i = 0; i < 5; i++) {
      final String busId = busIds[random.nextInt(busIds.length)];

      final int minutesOffset = 5 + random.nextInt(115);
      final DateTime futureTime = now.add(Duration(minutes: minutesOffset));
      final String heure =
          '${futureTime.hour.toString().padLeft(2, '0')}:${futureTime.minute.toString().padLeft(2, '0')}';

      horaires.add(
        Horaire(
          id: 'test_${i}',
          busNumber: 'Bus ${i + 1}',
          destination: 'Station aléatoire',
          heure: heure,
          time: futureTime,
          minutesUntil: minutesOffset,
          isLate: false,
          delay: 0,
          isStartStation: false,
          isEndStation: false,
          minutesFromStart: i * 10,
          tempsArret: 5,
          bus_id: busId, // ✅ ID réel
        ),
      );
    }

    return horaires;
  }

  // Get real-time position of a bus
  Future<BusPosition?> getBusPosition(String busId) async {
    try {
      final url = '${Config.apiUrl}/api/bus/$busId/position';
      print('Récupération de la position du bus: GET $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return BusPosition.fromJson(data);
      } else {
        print(
            'Erreur lors de la récupération de la position du bus: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Exception lors de la récupération de la position du bus: $e');
      return null;
    }
  }

  // Search for stations by name or address
  Future<List<Station>> searchStations(String query) async {
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}${Config.stationsEndpoint}/search?q=$query'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Station.fromJson(json)).toList();
      } else {
        throw Exception('Failed to search stations');
      }
    } catch (e) {
      print('Error searching stations: $e');
      return [];
    }
  }

  // Obtenir les informations sur une ligne
  Future<Map<String, dynamic>> getLigneById(String ligneId) async {
    try {
      if (ligneId.isEmpty) {
        return {'numero': '1', 'nom': 'Ligne 1', 'couleur': '#1976D2'};
      }

      final url = '${Config.apiUrl}/api/lignes/$ligneId';
      print('Récupération des informations de ligne: GET $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Informations de ligne récupérées: ${data['numero']}');
        return data;
      } else {
        print(
            'Erreur lors de la récupération des informations de ligne: ${response.statusCode}');
        return {'numero': '1', 'nom': 'Ligne 1', 'couleur': '#1976D2'};
      }
    } catch (e) {
      print('Exception lors de la récupération des informations de ligne: $e');
      return {'numero': '1', 'nom': 'Ligne 1', 'couleur': '#1976D2'};
    }
  }

  Future<List<TrajetDetails>> getTrajetParHoraire(
      int stationId, int idHoraire) async {
    try {
      final response = await http
          .get(Uri.parse('${Config.apiUrl}/api/trajet/$idHoraire/$stationId'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => TrajetDetails.fromJson(json)).toList();
      } else {
        throw Exception('Erreur lors du chargement du trajet par horaire');
      }
    } catch (e) {
      throw Exception('Exception dans getTrajetParHoraire: \$e');
    }
  }

  Future<List<TrajetDetails>> getTrajetDetailsByHoraireId(
    String stationId,
    String busId, // 🟢 ID Mongo du bus, pas son numéro
    String heureDepart,
  ) async {
    try {
      // Construction de l'URL avec les bons paramètres
      String url =
          '${Config.apiUrl}${Config.stationsEndpoint}/$stationId/trajet?bus_id=$busId&heure_depart=$heureDepart';

      // Ajouter un timestamp pour éviter les problèmes de cache
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      url += '&t=$timestamp';

      print('📡 Récupération du trajet par horaire avec URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('✅ Trajet récupéré: ${data.length} entrées');

        // Vérifier si les données sont vides
        if (data.isEmpty) {
          print('⚠️ Aucun trajet retourné par l\'API');
          return [];
        }

        // Vérifier si les données contiennent les informations nécessaires
        if (data[0]['stations'] == null ||
            !(data[0]['stations'] is List) ||
            (data[0]['stations'] as List).isEmpty) {
          print('⚠️ Les données de trajet ne contiennent pas de stations');
          return [];
        }

        // CORRECTION: S'assurer que le bus_id est correctement défini dans les données
        for (var item in data) {
          if (item['bus_id'] != busId) {
            print(
                '⚠️ Correction du bus_id dans les données: ${item['bus_id']} -> $busId');
            item['bus_id'] = busId;
          }

          // S'assurer que le numéro de bus est cohérent
          if (item['busNumber'] == null ||
              item['busNumber'].toString().isEmpty) {
            if (item['ligne'] != null && item['ligne']['numero'] != null) {
              item['busNumber'] = item['ligne']['numero'];
            }
          }
        }

        return data.map((json) => TrajetDetails.fromJson(json)).toList();
      } else {
        Config.log('❌ Erreur API: ${response.statusCode} - ${response.body}');
        return [];
      }
    } catch (e) {
      Config.log('❌ Exception: $e');
      return [];
    }
  }
}
