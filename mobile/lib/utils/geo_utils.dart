import 'dart:math';
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;

class GeoUtils {
  /// Convertit les coordonnées GeoJSON en Map<String, double>
  static Map<String, double>? geoJsonToMap(Map<String, dynamic>? geoJson) {
    if (geoJson == null) return null;

    // Format GeoJSON standard
    if (geoJson.containsKey('coordinates') && geoJson.containsKey('type')) {
      final type = geoJson['type'];
      final coordinates = geoJson['coordinates'];

      if (type == 'Point' && coordinates is List && coordinates.length >= 2) {
        // GeoJSON utilise [longitude, latitude]
        return {
          'lng': coordinates[0].toDouble(),
          'lat': coordinates[1].toDouble(),
        };
      }
    }

    // Format simplifié avec lat/lng directement
    if (geoJson.containsKey('lat') && geoJson.containsKey('lng')) {
      final lat = geoJson['lat'];
      final lng = geoJson['lng'];

      if (lat != null && lng != null) {
        return {
          'lat': lat is double ? lat : double.tryParse(lat.toString()) ?? 0.0,
          'lng': lng is double ? lng : double.tryParse(lng.toString()) ?? 0.0,
        };
      }
    }

    return null;
  }

  /// Convertit les coordonnées GeoJSON en maps.LatLng pour Google Maps
  static maps.LatLng? geoJsonToLatLng(Map<String, dynamic>? geoJson) {
    if (geoJson == null) return null;

    // Format GeoJSON standard
    if (geoJson.containsKey('coordinates') && geoJson.containsKey('type')) {
      final type = geoJson['type'];
      final coordinates = geoJson['coordinates'];

      if (type == 'Point' && coordinates is List && coordinates.length >= 2) {
        // GeoJSON utilise [longitude, latitude]
        return maps.LatLng(
          coordinates[1].toDouble(),
          coordinates[0].toDouble(),
        );
      }
    }

    // Format simplifié avec lat/lng directement
    if (geoJson.containsKey('lat') && geoJson.containsKey('lng')) {
      final lat = geoJson['lat'];
      final lng = geoJson['lng'];

      if (lat != null && lng != null) {
        final double latValue = lat is double ? lat : double.tryParse(lat.toString()) ?? 0.0;
        final double lngValue = lng is double ? lng : double.tryParse(lng.toString()) ?? 0.0;
        
        return maps.LatLng(latValue, lngValue);
      }
    }

    return null;
  }

  /// Calcule la distance entre deux points en kilomètres
 static double calculateDistance(
  double lat1, double lon1,
  double lat2, double lon2
) {
  // Vérifier que toutes les coordonnées sont valides
  if (lat1.isNaN || lon1.isNaN || lat2.isNaN || lon2.isNaN ||
      lat1 < -90 || lat1 > 90 || lon1 < -180 || lon1 > 180 ||
      lat2 < -90 || lat2 > 90 || lon2 < -180 || lon2 > 180) {
    return -1.0; // Retourner -1 pour indiquer une erreur
  }

  const double earthRadius = 6371.0;
  final double dLat = _degToRad(lat2 - lat1);
  final double dLon = _degToRad(lon2 - lon1);

  final double a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_degToRad(lat1)) * cos(_degToRad(lat2)) *
      sin(dLon / 2) * sin(dLon / 2);
  final double c = 2 * atan2(sqrt(a), sqrt(1 - a));

  return earthRadius * c;
}

static double _degToRad(double degree) => degree * (pi / 180);

}
