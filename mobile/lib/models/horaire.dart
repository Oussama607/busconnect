class Horaire {
  final String id;
  final String busNumber;
  final String destination;
  final String heure;
  final int minutesUntil;
  final bool isLate;
  final int delay;
  final int tempsArret;
  final String bus_id;
  final int minutesFromStart;
  final bool isStartStation;
  final bool isEndStation;
  final DateTime time;

  Horaire({
    required this.id,
    required this.busNumber,
    required this.destination,
    required this.heure,
    required this.time,
    required this.minutesUntil,
    required this.isLate,
    required this.delay,
    required this.tempsArret,
    required this.bus_id,
    required this.minutesFromStart,
    required this.isStartStation,
    required this.isEndStation,
  });

  factory Horaire.fromJson(Map<String, dynamic> json) {
    return Horaire(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      busNumber: json['busNumber'] ?? '',
      destination: json['destination'] ?? '',
      heure: json['heure'] ?? '',
      time: DateTime.now(),
      minutesUntil: json['minutesUntil'] ?? 0,
      isLate: json['isLate'] ?? false,
      delay: json['delay'] ?? 0,
      tempsArret: json['tempsArret'] ?? 5,
      bus_id: json['bus_id'] ?? '',
      minutesFromStart: json['minutesFromStart'] ?? 0,
      isStartStation: json['isStartStation'] ?? false,
      isEndStation: json['isEndStation'] ?? false,
    );
  }
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Horaire && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
