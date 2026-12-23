import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app_pfe/models/ticket.dart';
import 'package:app_pfe/config.dart';
import 'package:app_pfe/models/bus.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:qr_flutter/qr_flutter.dart';

class TicketService {
  // Singleton pattern
  static final TicketService _instance = TicketService._internal();

  factory TicketService() {
    return _instance;
  }

  TicketService._internal();

  // Créer un nouveau ticket
  Future<Ticket> createTicket({
    required String userId,
    required String type,
    required DateTime dateValidite,
    String? busNumber,
    String? busRoute,
    required double distance,
    required int quantity,
    String? horaireId,
  }) async {
    try {
      final url = '${Config.apiUrl}${Config.ticketsEndpoint}';
      print('URL de création du ticket: $url');

      // Calculer le prix sur le frontend pour satisfaire la validation backend
      final calculatedPrice = calculateTicketPrice(distance, quantity);
      print('Prix calculé sur le frontend: $calculatedPrice');

      // Construire le corps de la requête
      final Map<String, dynamic> requestBody = {
        'utilisateur': userId,
        'type': type,
        'date_validite': dateValidite.toIso8601String(),
        'est_valide': true,
        'prix': calculatedPrice,
        'distance': distance,
        'quantity': quantity,
      };

      // Inclure horaireId uniquement s'il n'est pas null ou vide
      if (horaireId != null && horaireId.isNotEmpty) {
        requestBody['horaire'] = horaireId;
      }

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      print('Statut de la réponse: ${response.statusCode}');
      print('Corps de la réponse: ${response.body}');

      if (response.statusCode == 201) {
        final ticketData = json.decode(response.body);
        if (ticketData['prix'] == null) {
          print(
              'Warning: Backend response for ticket creation did not include "prix"');
        }
        return Ticket.fromJson(ticketData);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la création du ticket',
        );
      }
    } catch (e) {
      print('Exception lors de la création du ticket: $e');
      throw Exception('Erreur lors de la création du ticket: $e');
    }
  }

  // Récupérer tous les tickets d'un utilisateur
  Future<List<Ticket>> getUserTickets(String userId) async {
    try {
      final url =
          '${Config.apiUrl}${Config.ticketsEndpoint}/utilisateur/$userId';
      print('URL de récupération des tickets: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> ticketsData = json.decode(response.body);
        print('Raw tickets data received: ${response.body}');
        return ticketsData
            .map((ticketData) => Ticket.fromJson(ticketData))
            .toList();
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la récupération des tickets',
        );
      }
    } catch (e) {
      print('Exception lors de la récupération des tickets: $e');
      throw Exception('Erreur lors de la récupération des tickets: $e');
    }
  }

  // Récupérer un ticket spécifique
  Future<Ticket> getTicket(String ticketId) async {
    try {
      final url = '${Config.apiUrl}${Config.ticketsEndpoint}/$ticketId';
      print('URL de récupération du ticket: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final ticketData = json.decode(response.body);
        return Ticket.fromJson(ticketData);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la récupération du ticket',
        );
      }
    } catch (e) {
      print('Exception lors de la récupération du ticket: $e');
      throw Exception('Erreur lors de la récupération du ticket: $e');
    }
  }

  // Valider un ticket
  Future<Ticket> validateTicket(String ticketId, bool isValid) async {
    try {
      final url = '${Config.apiUrl}${Config.ticketsEndpoint}/$ticketId';
      print('URL de validation du ticket: $url');

      final response = await http.put(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'est_valide': isValid}),
      );

      if (response.statusCode == 200) {
        final ticketData = json.decode(response.body);
        return Ticket.fromJson(ticketData);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la validation du ticket',
        );
      }
    } catch (e) {
      print('Exception lors de la validation du ticket: $e');
      throw Exception('Erreur lors de la validation du ticket: $e');
    }
  }

  // Supprimer un ticket
  Future<void> deleteTicket(String ticketId) async {
    try {
      final url = '${Config.apiUrl}${Config.ticketsEndpoint}/$ticketId';
      print('URL de suppression du ticket: $url');

      final response = await http.delete(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        final errorData = json.decode(response.body);
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la suppression du ticket',
        );
      }
    } catch (e) {
      print('Exception lors de la suppression du ticket: $e');
      throw Exception('Erreur lors de la suppression du ticket: $e');
    }
  }

  // Récupérer un bus spécifique par son ID
  Future<Bus> getBusDetails(String busId) async {
    try {
      final url = '${Config.apiUrl}${Config.busEndpoint}/$busId';
      print('URL de récupération du bus: $url');

      final response = await http.get(Uri.parse(url), headers: {
        'Content-Type': 'application/json'
      }).timeout(const Duration(seconds: 10));

      print('Statut de la réponse: ${response.statusCode}');
      print('Corps de la réponse: ${response.body}');

      if (response.statusCode == 200) {
        final busData = json.decode(response.body);
        final bus = Bus.fromJson(busData);
        print('Bus récupéré avec succès:');
        print('- ID: ${bus.id}');
        print('- Numéro: ${bus.numero}');
        print('- Distance: ${bus.distance}');
        return bus;
      } else {
        final errorData = json.decode(response.body);
        print('Erreur API: ${response.statusCode} - ${errorData}');
        throw Exception(
          errorData['message'] ?? 'Erreur lors de la récupération du bus',
        );
      }
    } catch (e) {
      print('Exception lors de la récupération du bus: $e');
      throw Exception('Erreur lors de la récupération du bus: $e');
    }
  }

  // Méthode de calcul du prix (pour l'affichage avant l'achat)
  double calculateTicketPrice(double distance, int quantity) {
    double unitPrice;
    if (distance <= 15.0) {
      unitPrice = 0.5; // Prix fixe pour les trajets ≤ 15 km
    } else {
      unitPrice = distance * 0.1; // 0.1 DT par km pour les trajets > 15 km
    }
    return double.parse((unitPrice * quantity).toStringAsFixed(2));
  }

  Future<void> markTicketAsUsed(String ticketId) async {
    try {
      // Appel à l'API pour marquer le ticket comme utilisé
      final response = await http.put(
        Uri.parse('${Config.apiUrl}/tickets/$ticketId/use'),
        headers: {
          'Content-Type': 'application/json',
          // Ajouter les headers d'authentification si nécessaire
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la mise à jour du ticket: ${response.body}');
      }
    } catch (e) {
      print('Erreur lors de la mise à jour du ticket: $e');
      throw Exception('Impossible de marquer le ticket comme utilisé');
    }
  }

  // Nouvelle méthode pour générer l'image QR en tant qu'octets PNG
  Future<Uint8List> generateQrCodeImage(String data) async {
    try {
      final qrPainter = QrPainter(
        data: data,
        version: QrVersions.auto,
        gapless: true,
        // Ajoutez des options de style si nécessaire (couleur, etc.)
      );

      // Crée une image de taille suffisante pour le QR code
      final ui.Image qrImage = await qrPainter.toImage(200); // Taille en pixels

      // Convertit l'image en octets PNG
      final ByteData? byteData =
          await qrImage.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        throw Exception('Impossible de convertir l\'image QR en octets.');
      }

      return byteData.buffer.asUint8List();
    } catch (e) {
      print('Erreur lors de la génération de l\'image QR: $e');
      throw Exception('Échec de la génération de l\'image QR');
    }
  }
}
