// lib/services/notification_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/notification_model.dart';
import 'auth_service.dart';

class NotificationService {
  final AuthService _authService = AuthService();

  // Récupérer toutes les notifications de l'utilisateur connecté
  Future<List<NotificationModel>> getUserNotifications() async {
    try {
      // Récupérer le token JWT
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('Token non trouvé');
      }

      // Utiliser la nouvelle route dédiée aux notifications de l'utilisateur
      final response = await http.get(
        Uri.parse(
          '${Config.apiUrl}${Config.notificationsEndpoint}/mes-notifications',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => NotificationModel.fromJson(json)).toList();
      } else {
        throw Exception('Erreur lors de la récupération des notifications');
      }
    } catch (e) {
      Config.log('Erreur lors de la récupération des notifications: $e');
      rethrow;
    }
  }

  // Marquer une notification comme lue
  Future<void> markAsRead(String notificationId) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('Token non trouvé');
      }

      final response = await http
          .put(
            Uri.parse(
              '${Config.apiUrl}${Config.notificationsEndpoint}/$notificationId',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: json.encode({'lu': true}),
          )
          .timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode != 200) {
        throw Exception('Erreur lors de la mise à jour de la notification');
      }
    } catch (e) {
      Config.log('Erreur lors de la mise à jour de la notification: $e');
      rethrow;
    }
  }

  // Supprimer une notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('Token non trouvé');
      }

      final response = await http.delete(
        Uri.parse(
          '${Config.apiUrl}${Config.notificationsEndpoint}/$notificationId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode != 200) {
        throw Exception('Erreur lors de la suppression de la notification');
      }
    } catch (e) {
      Config.log('Erreur lors de la suppression de la notification: $e');
      rethrow;
    }
  }

  // Récupérer le nombre de notifications non lues
  Future<int> getUnreadCount() async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('Token non trouvé');
      }

      final response = await http.get(
        Uri.parse(
          '${Config.apiUrl}${Config.notificationsEndpoint}/non-lues/count',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: Config.requestTimeout));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['count'] ?? 0;
      } else {
        throw Exception('Erreur lors du comptage des notifications non lues');
      }
    } catch (e) {
      Config.log('Erreur lors du comptage des notifications non lues: $e');
      return 0;
    }
  }
}
