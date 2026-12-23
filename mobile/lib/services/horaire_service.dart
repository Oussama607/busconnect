import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/horaire.dart';

class HoraireService {
  // Dans horaire_service.dart
  // Modification de la méthode getHorairesForStation dans le fichier horaire_service.dart
  Future<List<Horaire>> getHorairesForStation(String stationId) async {
    try {
      final response = await http.get(
        Uri.parse(
          '${Config.apiUrl}${Config.stationsEndpoint}/$stationId/horaires',
        ),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        // Convertir les données JSON en objets Horaire sans aucun ajustement
        List<Horaire> horaires =
            data.map((json) => Horaire.fromJson(json)).toList();

        // Trier les horaires par minutes d'attente
        horaires.sort((a, b) => a.minutesUntil.compareTo(b.minutesUntil));

        return horaires;
      } else {
        throw Exception(
          'Échec du chargement des horaires: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getHorairesForBusStation({
    required String busNumber,
    required String stationId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '${Config.apiUrl}/api/bus/$busNumber/stations/$stationId/horaires',
        ),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        throw Exception(
          'Échec du chargement des horaires: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Erreur de connexion: $e');
    }
  }
}
