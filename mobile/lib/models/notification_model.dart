// lib/models/notification_model.dart
class NotificationModel {
  final String id;
  final String titre;
  final String message;
  final String destinataire;
  final DateTime dateEnvoi;
  final bool secure;
  final bool lu;

  NotificationModel({
    required this.id,
    required this.titre,
    required this.message,
    required this.destinataire,
    required this.dateEnvoi,
    this.secure = false,
    this.lu = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['_id'] ?? '',
      titre: json['titre'] ?? '',
      message: json['message'] ?? '',
      destinataire: json['destinataire'] ?? json['destinataire_id'] ?? '',
      dateEnvoi: DateTime.parse(json['date_envoi'] ?? DateTime.now().toIso8601String()),
      secure: json['secure'] ?? false,
      lu: json['lu'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'titre': titre,
      'message': message,
      'destinataire': destinataire,
      'date_envoi': dateEnvoi.toIso8601String(),
      'secure': secure,
      'lu': lu,
    };
  }

  // Copie avec modification
  NotificationModel copyWith({
    String? id,
    String? titre,
    String? message,
    String? destinataire,
    DateTime? dateEnvoi,
    bool? secure,
    bool? lu,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      titre: titre ?? this.titre,
      message: message ?? this.message,
      destinataire: destinataire ?? this.destinataire,
      dateEnvoi: dateEnvoi ?? this.dateEnvoi,
      secure: secure ?? this.secure,
      lu: lu ?? this.lu,
    );
  }
}