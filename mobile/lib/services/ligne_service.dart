import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/ligne.dart';

class LigneService {
  Future<List<Ligne>> getLignes() async {
    try {
      Config.log('Récupération des lignes');
      Config.log('URL: ${Config.apiUrl}${Config.lignesEndpoint}');
      
      final response = await http.get(
        Uri.parse('${Config.apiUrl}${Config.lignesEndpoint}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: Config.requestTimeout));

      Config.log('Statut de la réponse: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        Config.log('Nombre de lignes récupérées: ${data.length}');
        return data.map((json) => Ligne.fromJson(json)).toList();
      } else {
        throw Exception(
            'Échec du chargement des lignes: ${response.statusCode}');
      }
    } catch (e) {
      Config.log('Erreur lors du chargement des lignes: $e');
      throw Exception('Erreur lors du chargement des lignes: $e');
    }
  }

  Future<Ligne?> getLigneById(String id) async {
    try {
      Config.log('Récupération de la ligne: $id');
      Config.log('URL: ${Config.apiUrl}${Config.lignesEndpoint}/$id');
      
      final response = await http.get(
        Uri.parse('${Config.apiUrl}${Config.lignesEndpoint}/$id'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: Config.requestTimeout));

      Config.log('Statut de la réponse: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        return Ligne.fromJson(data);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception(
            'Échec du chargement de la ligne: ${response.statusCode}');
      }
    } catch (e) {
      Config.log('Erreur lors du chargement de la ligne: $e');
      throw Exception('Erreur lors du chargement de la ligne: $e');
    }
  }

  // Méthode pour obtenir les lignes desservant une station spécifique
  Future<List<dynamic>> getLignesForStation(String stationId) async {
  try {
    final url = '${Config.apiUrl}/api/stations/$stationId/lignes';
    Config.log('Récupération des lignes pour la station: $stationId');
    
    final response = await http.get(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
    ).timeout(const Duration(seconds: Config.requestTimeout));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      return [];
    }
  } catch (e) {
    Config.log('Erreur dans getLignesForStation: $e');
    return [];
  }
}
  // Méthode pour générer des données de test pour les lignes
  List<dynamic> _getTestLignes() {
    return [
      {
        'id': 'test_ligne_1',
        'numero': 'L1',
        'nom': 'Ligne 1',
        'statut': 'active',
        'couleur': '#4A61DD',
      },
      {
        'id': 'test_ligne_2',
        'numero': 'L2',
        'nom': 'Ligne 2',
        'statut': 'active',
        'couleur': '#FF5733',
      },
    ];
  }

  // Fonction utilitaire pour limiter la longueur d'une chaîne
  int min(int a, int b) {
    return a < b ? a : b;
  }
}
