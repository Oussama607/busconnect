import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/bus.dart';

class BusService {
  Future<Bus?> getBusByNumber(String number) async {
    try {
      print('Recherche du bus numéro: $number');
      final url = '${Config.apiUrl}${Config.busEndpoint}/by-number/$number';      print('URL de l\'API: $url');

      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      print('Statut de la réponse: ${response.statusCode}');

      if (response.statusCode == 200) {
        print('Réponse reçue: ${response.body}');
        final dynamic data = json.decode(response.body);
        return Bus.fromJson(data);
      } else if (response.statusCode == 404) {
        print('Bus non trouvé');
        return null; // Bus non trouvé
      } else {
        print('Erreur API: ${response.statusCode} - ${response.body}');
        throw Exception('Échec du chargement du bus: ${response.statusCode}');
      }
    } catch (e) {
      print('Exception lors de la recherche du bus: $e');
      throw Exception('Erreur lors de la recherche du bus: $e');
    }
  }
}
