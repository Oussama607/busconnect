import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<bool> checkAndRequestPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      // Vérifier si les services de localisation sont activés
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Les services de localisation ne sont pas activés, demander à l'utilisateur de les activer
        return false;
      }

      // Vérifier les permissions de localisation
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // L'utilisateur a refusé définitivement l'accès à la localisation
        return false;
      }

      return true;
    } catch (e) {
      print('Erreur lors de la vérification des permissions de localisation: $e');
      return false;
    }
  }

  Future<Position?> getCurrentPosition() async {
    try {
      bool hasPermission = await checkAndRequestPermission();
      if (!hasPermission) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10), // Ajouter un timeout
      );
    } catch (e) {
      print('Erreur lors de la récupération de la position: $e');
      return null;
    }
  }
}
