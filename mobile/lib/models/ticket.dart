import 'package:intl/intl.dart';

class Ticket {
  final String id;
  final DateTime dateAchat;
  final DateTime dateValidite;
  final double prix;
  final bool estValide;
  final String type;
  final String utilisateurId;
  final String? busNumber;
  final String? busRoute;
  final double? distance;
  final int quantity;
  final bool estUtilise;

  Ticket({
    required this.id,
    required this.dateAchat,
    required this.dateValidite,
    required this.prix,
    required this.estValide,
    required this.type,
    required this.utilisateurId,
    this.busNumber,
    this.busRoute,
    this.distance,
    this.quantity = 1,
    this.estUtilise = false,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    // Helper function to safely get nested bus details
    String? getBusDetail(String key) {
      // Check if 'horaire' and 'horaire.bus' exist and are Maps
      final horaireData = json['horaire'];
      if (horaireData != null && horaireData is Map<String, dynamic>) {
        final busData = horaireData['bus'];
        if (busData != null && busData is Map<String, dynamic>) {
          // Safely get the detail from the bus object, ensuring it's a String
          final detail = busData[key];
          if (detail != null && detail is String) {
            return detail;
          }
          // Handle case where the detail is not a String (e.g., null, number, object)
          print('Warning: Bus detail "$key" is not a String in JSON: $detail');
          return null; // Return null if not a String
        }
      }
      // Return null if horaire or bus data is missing or not in expected format
      return null;
    }

    return Ticket(
      id: json['_id'] ?? json['id'] ?? '',
      dateAchat: DateTime.parse(json['date_achat']),
      dateValidite: DateTime.parse(json['date_validite']),
      prix: (json['prix'] ?? 0.0).toDouble(),
      estValide: json['est_valide'] ?? true,
      type: json['type'] ?? 'simple',
      // Extraire l'ID de l'utilisateur de l'objet utilisateur imbriqué
      utilisateurId: json['utilisateur'] != null &&
              json['utilisateur'] is Map<String, dynamic>
          ? json['utilisateur']['_id'] ??
              '' // Accéder à '_id' dans l'objet utilisateur
          : json['utilisateurId'] ??
              '', // Fallback au cas où c'est juste l'ID (moins probable selon JSON)
      // Extraire busNumber et busRoute du bus populé dans l'horaire
      busNumber: getBusDetail('numero'), // Clé dans le modèle Bus backend
      busRoute:
          getBusDetail('trajetDescription'), // Clé dans le modèle Bus backend
      distance: json['distance']?.toDouble(),
      quantity: json['quantity'] ?? 1,
      estUtilise: json['est_utilise'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    final DateFormat dateFormat = DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
    return {
      'date_achat': dateFormat.format(dateAchat),
      'date_validite': dateFormat.format(dateValidite),
      'prix': prix,
      'est_valide': estValide,
      'type': type,
      'utilisateur': utilisateurId,
      'busNumber': busNumber,
      'busRoute': busRoute,
      'distance': distance,
      'quantity': quantity,
      'est_utilise': estUtilise,
    };
  }

  // Méthode statique pour calculer le prix basé sur la distance
  static double calculatePrice(double distance, int quantity) {
    double unitPrice;
    if (distance <= 15.0) {
      unitPrice = 0.5; // Prix fixe pour les trajets ≤ 15 km
    } else {
      unitPrice = distance * 0.1; // 0.1 DT par km pour les trajets > 15 km
    }
    return unitPrice * quantity;
  }

  String getFormattedDateAchat() {
    final DateFormat formatter = DateFormat('dd/MM/yyyy à HH:mm');
    return formatter.format(dateAchat);
  }

  String getFormattedDateValidite() {
    final DateFormat formatter = DateFormat('dd/MM/yyyy à HH:mm');
    return formatter.format(dateValidite);
  }

  String getFormattedPrice() {
    return '${prix.toStringAsFixed(2)} DT';
  }

  bool isExpired() {
    return DateTime.now().isAfter(dateValidite);
  }

  Ticket copyWith({
    String? id,
    String? userId,
    String? type,
    DateTime? dateAchat,
    DateTime? dateValidite,
    double? prix,
    int? quantity,
    String? busNumber,
    String? busRoute,
    bool? estValide,
    bool? estUtilise,
  }) {
    return Ticket(
      id: id ?? this.id,
      dateAchat: dateAchat ?? this.dateAchat,
      dateValidite: dateValidite ?? this.dateValidite,
      prix: prix ?? this.prix,
      estValide: estValide ?? this.estValide,
      type: type ?? this.type,
      utilisateurId: userId ?? this.utilisateurId,
      busNumber: busNumber ?? this.busNumber,
      busRoute: busRoute ?? this.busRoute,
      distance: this.distance,
      quantity: quantity ?? this.quantity,
      estUtilise: estUtilise ?? this.estUtilise,
    );
  }
}
