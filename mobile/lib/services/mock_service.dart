import 'dart:math';
import '../models/stations.dart';
import '../models/horaire.dart';

class MockService {
  // Générer des stations fictives pour les tests
  static List<Station> generateMockStations() {
    final List<Station> stations = [];
    final List<String> stationNames = [
      'Gare Centrale',
      'Place de la République',
      'Université',
      'Hôpital',
      'Centre Commercial',
      'Parc des Sports',
      'Bibliothèque',
      'Marché',
      'Mairie',
      'Théâtre',
    ];

    final List<String> adresses = [
      'Avenue de la Gare',
      'Place de la République',
      'Rue des Étudiants',
      'Boulevard de la Santé',
      'Rue du Commerce',
      'Avenue des Sports',
      'Rue des Livres',
      'Place du Marché',
      'Place de l\'Hôtel de Ville',
      'Boulevard des Arts',
    ];

    final Random random = Random();

    for (int i = 0; i < stationNames.length; i++) {
      // Générer des coordonnées aléatoires autour d'un point central
      const double baseLat = 33.881866;
      const double baseLng = 10.095794;
      final double lat = baseLat + (random.nextDouble() - 0.5) * 0.05;
      final double lng = baseLng + (random.nextDouble() - 0.5) * 0.05;

      // Générer une distance aléatoire entre 0.5 et 5 km
      final double distance = 0.5 + random.nextDouble() * 4.5;

      stations.add(
        Station(
          id: 'station_$i',
          nom: stationNames[i],
          adresse: adresses[i],
          code: 'S${(i + 1).toString().padLeft(2, '0')}',
          distance: distance,
          position: {
            'lat': lat,
            'lng': lng,
          },
          statut: 'active',
          ligne: 'L${(i % 3) + 1}',
          type: 'standard',
          busNumbers: ['L${(i % 3) + 1}', 'L${((i + 1) % 3) + 1}'],
          localisation: 'Zone ${(i % 5) + 1}',
        ),
      );
    }

    // Trier par distance
    stations.sort((a, b) => a.distance!.compareTo(b.distance!));

    return stations;
  }

  // Générer des horaires fictifs pour une station
  static List<Horaire> generateMockHoraires(String stationId) {
    final List<Horaire> horaires = [];
    final Random random = Random();

    // Générer entre 5 et 10 horaires
    final int count = 5 + random.nextInt(6);

    for (int i = 0; i < count; i++) {
      // Temps d'attente croissant
      final int minutesUntil = 5 + i * 10 + random.nextInt(5);
      
      // Déterminer l'heure d'arrivée
      final DateTime now = DateTime.now();
      final DateTime arrivalTime = now.add(Duration(minutes: minutesUntil));
      final String heure = '${arrivalTime.hour.toString().padLeft(2, '0')}:${arrivalTime.minute.toString().padLeft(2, '0')}';
      
      // Temps d'arrêt aléatoire entre 2 et 5 minutes
      final int tempsArret = 2 + random.nextInt(4);
      
      // Numéro de bus aléatoire
      final String busNumber = 'L${random.nextInt(5) + 1}';
      
      // Destination aléatoire
      final List<String> destinations = [
        'Gare Centrale',
        'Centre Ville',
        'Université',
        'Zone Industrielle',
        'Aéroport',
      ];
      final String destination = destinations[random.nextInt(destinations.length)];
      
      // Retard aléatoire (20% de chance d'être en retard)
      final bool isLate = random.nextDouble() < 0.2;
      final int delay = isLate ? 1 + random.nextInt(10) : 0;

     
    }

    // Trier par temps d'attente
    horaires.sort((a, b) => a.minutesUntil.compareTo(b.minutesUntil));

    return horaires;
  }
}
