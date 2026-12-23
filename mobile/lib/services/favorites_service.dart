// Créer un nouveau fichier: services/favorites_service.dart
import 'package:shared_preferences/shared_preferences.dart';
import '../models/stations.dart';
import '../models/ligne.dart';
import 'dart:convert';

class FavoritesService {
  static const String _stationsKey = 'favorite_stations';
  static const String _busesKey = 'favorite_buses';
  static const String _lignesKey = 'favorite_lignes';
  static const String _lignesDataKey = 'favorite_lignes_data';

  // Méthodes pour gérer les stations favorites
  Future<List<String>> getFavoriteStationIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_stationsKey) ?? [];
  }

  Future<bool> addFavoriteStation(Station station) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(_stationsKey) ?? [];

    if (!favorites.contains(station.id)) {
      favorites.add(station.id);
      return prefs.setStringList(_stationsKey, favorites);
    }
    return true;
  }

  Future<bool> removeFavoriteStation(String stationId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(_stationsKey) ?? [];
    favorites.remove(stationId);
    return prefs.setStringList(_stationsKey, favorites);
  }

  // Méthodes pour gérer les lignes favorites
  Future<List<String>> getFavoriteLigneIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_lignesKey) ?? [];
  }

  Future<List<Ligne>> getFavoriteLignes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? lignesData = prefs.getString(_lignesDataKey);
    if (lignesData == null) {
      print('ℹ️ Aucune ligne favorite trouvée');
      return [];
    }

    try {
      final List<dynamic> decoded = json.decode(lignesData);
      final lignes = decoded.map((data) => Ligne.fromJson(data)).toList();
      print('✅ ${lignes.length} lignes favorites récupérées');
      for (var ligne in lignes) {
        print('   - Ligne ${ligne.numero}: ${ligne.nom}');
      }
      return lignes;
    } catch (e) {
      print('❌ Erreur lors du décodage des lignes favorites: $e');
      return [];
    }
  }

  Future<bool> addFavoriteLigne(Ligne ligne) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favorites = prefs.getStringList(_lignesKey) ?? [];
      final List<Ligne> lignes = await getFavoriteLignes();

      if (!favorites.contains(ligne.id)) {
        favorites.add(ligne.id);
        lignes.add(ligne);

        // Sauvegarder les IDs
        await prefs.setStringList(_lignesKey, favorites);

        // Sauvegarder les données complètes
        final String encodedData =
            json.encode(lignes.map((l) => l.toJson()).toList());
        await prefs.setString(_lignesDataKey, encodedData);

        print('✅ Ligne ${ligne.numero} ajoutée aux favoris avec succès');
        print('   ID: ${ligne.id}');
        print('   Nom: ${ligne.nom}');
        print('   Couleur: ${ligne.couleur}');
        return true;
      }
      return true;
    } catch (e) {
      print('❌ Erreur lors de l\'ajout de la ligne aux favoris: $e');
      return false;
    }
  }

  Future<bool> removeFavoriteLigne(String ligneId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favorites = prefs.getStringList(_lignesKey) ?? [];
      final List<Ligne> lignes = await getFavoriteLignes();

      favorites.remove(ligneId);
      lignes.removeWhere((l) => l.id == ligneId);

      // Sauvegarder les IDs
      await prefs.setStringList(_lignesKey, favorites);

      // Sauvegarder les données complètes
      final String encodedData =
          json.encode(lignes.map((l) => l.toJson()).toList());
      await prefs.setString(_lignesDataKey, encodedData);

      print('✅ Ligne retirée des favoris avec succès');
      return true;
    } catch (e) {
      print('❌ Erreur lors du retrait de la ligne des favoris: $e');
      return false;
    }
  }

  Future<bool> isLigneFavorite(String ligneId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = prefs.getStringList(_lignesKey) ?? [];
    return favorites.contains(ligneId);
  }
}
