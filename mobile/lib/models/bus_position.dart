
class BusPosition {
  final String lastStationId;      // ID de la dernière station visitée
  final String nextStationId;      // ID de la prochaine station
  final double progressPercentage; // Pourcentage de progression entre les stations (0-100)
  late final int tempsEstime;           // Temps estimé avant d'arriver à la prochaine station (en minutes)
  final String? nomRue;            // Nom de la rue où se trouve actuellement le bus
  final bool enRoute;              // Indique si le bus est en transit entre des stations
  final double? latitude;          // Latitude actuelle du bus
  final double? longitude;         // Longitude actuelle du bus
  final int delay;                 // Retard éventuel en minutes

  BusPosition({
    required this.lastStationId,
    required this.nextStationId,
    required this.progressPercentage,
    required this.tempsEstime,
    this.nomRue,
    this.enRoute = true,
    this.latitude,
    this.longitude,
    this.delay = 0,
  });
  
  factory BusPosition.fromJson(Map<String, dynamic> json) {
    return BusPosition(
      lastStationId: json['lastStationId'] ?? json['last_station_id'] ?? '',
      nextStationId: json['nextStationId'] ?? json['next_station_id'] ?? '',
      progressPercentage: (json['progressPercentage'] ?? json['progress_percentage'] ?? 0).toDouble(),
      tempsEstime: json['tempsEstime'] ?? json['temps_estime'] ?? 0,
      nomRue: json['nomRue'] ?? json['nom_rue'],
      enRoute: json['enRoute'] ?? json['en_route'] ?? true,
      latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
      delay: json['delay'] ?? json['retard'] ?? 0,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'lastStationId': lastStationId,
      'nextStationId': nextStationId,
      'progressPercentage': progressPercentage,
      'tempsEstime': tempsEstime,
      'nomRue': nomRue,
      'enRoute': enRoute,
      'latitude': latitude,
      'longitude': longitude,
      'delay': delay,
    };
  }
}