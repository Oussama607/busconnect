import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/utilisateur.dart';
import '../config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Singleton pattern
  static final AuthService _instance = AuthService._internal();
  
  factory AuthService() {
    return _instance;
  }
  
  AuthService._internal();
  
  // Clés pour stocker les données dans les préférences partagées
  static const String _userKey = 'current_user';
  static const String _tokenKey = 'jwt_token';
  
  // Méthode pour récupérer l'utilisateur actuel
  Future<Utilisateur?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_userKey);
      
      if (userJson != null) {
        return Utilisateur.fromJson(json.decode(userJson));
      }
      
      return null;
    } catch (e) {
      Config.log('Erreur lors de la récupération de l\'utilisateur: $e');
      return null;
    }
  }
  
  // Méthode pour récupérer le token JWT
  Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    } catch (e) {
      Config.log('Erreur lors de la récupération du token: $e');
      return null;
    }
  }
  
  // Méthode pour se connecter - Strictement avec les identifiants de la base de données
  Future<Utilisateur> login(String email, String password) async {
    try {
      Config.log('Tentative de connexion pour: $email');
      Config.log('URL: ${Config.apiUrl}${Config.authEndpoint}/login');
      
      // Données d'authentification
      final requestBody = {
        'email': email,
        'motDePasse': password,
      };
      
      // Envoi de la requête au serveur
      final response = await http.post(
        Uri.parse('${Config.apiUrl}${Config.authEndpoint}/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );
      
      Config.log('Statut de la réponse: ${response.statusCode}');
      
      // Traitement de la réponse
      if (response.statusCode == 200) {
        // Connexion réussie
        final responseData = json.decode(response.body);
        final utilisateur = Utilisateur.fromJson(responseData['utilisateur']);
        final token = responseData['token'];
        
        // Sauvegarder l'utilisateur et le token dans les préférences partagées
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, json.encode(utilisateur.toJson()));
        
        // Sauvegarder le token si présent
        if (token != null) {
          await prefs.setString(_tokenKey, token);
        }
        
        return utilisateur;
      } else if (response.statusCode == 401) {
        // Identifiants incorrects
        throw Exception('Email ou mot de passe incorrect');
      } else if (response.statusCode == 403) {
        // Email non vérifié ou compte désactivé
        final errorData = json.decode(response.body);
        if (errorData['needsVerification'] == true) {
          throw Exception('Votre email n\'a pas été vérifié. Veuillez vérifier votre boîte de réception.');
        }
        throw Exception('Votre compte a été désactivé. Veuillez contacter l\'administrateur.');
      } else if (response.statusCode == 404) {
        // Utilisateur non trouvé
        throw Exception('Aucun compte n\'existe avec cet email');
      } else {
        // Autre erreur
        throw Exception('Erreur de connexion (${response.statusCode})');
      }
    } catch (e) {
      Config.log('Exception lors de la connexion: $e');
      rethrow;
    }
  }
  
  // Méthode pour vérifier si le serveur est accessible
  Future<bool> checkServerHealth() async {
    try {
      final response = await http.get(
        Uri.parse('${Config.apiUrl}${Config.healthEndpoint}'),
      ).timeout(const Duration(seconds: Config.requestTimeout));
      
      return response.statusCode == 200;
    } catch (e) {
      Config.log('Erreur lors de la vérification de la santé du serveur: $e');
      return false;
    }
  }
  
  // Méthode pour se déconnecter
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
      await prefs.remove(_tokenKey);
    } catch (e) {
      Config.log('Erreur lors de la déconnexion: $e');
    }
  }
  
  // Vérifier si l'utilisateur est connecté
  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    final token = await getToken();
    return user != null && token != null;
  }
  
  // Nouvelle méthode pour demander un code de réinitialisation de mot de passe
  Future<void> requestPasswordReset(String email) async {
    try {
      Config.log('Demande de réinitialisation de mot de passe pour: $email');
      
      // Vérifier si le mode hors ligne est activé
      if (ApiConfig.offlineMode) {
        // Simuler un délai pour le mode hors ligne
        await Future.delayed(const Duration(seconds: 1));
        Config.log('Mode hors ligne: simulation de l\'envoi du code de réinitialisation');
        return;
      }
      
      // Données pour la demande de réinitialisation
      final requestBody = {
        'email': email,
      };
      
      // Envoi de la requête au serveur
      final response = await http.post(
        Uri.parse('${Config.apiUrl}${Config.authEndpoint}/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      ).timeout(const Duration(seconds: Config.requestTimeout));
      
      Config.log('Statut de la réponse: ${response.statusCode}');
      
      // Traitement de la réponse
      if (response.statusCode == 200) {
        // Demande réussie
        Config.log('Code de réinitialisation envoyé avec succès');
        return;
      } else if (response.statusCode == 404) {
        // Email non trouvé
        throw Exception('Aucun compte n\'existe avec cet email');
      } else {
        // Autre erreur
        throw Exception('Erreur lors de la demande de réinitialisation (${response.statusCode})');
      }
    } catch (e) {
      Config.log('Exception lors de la demande de réinitialisation: $e');
      rethrow;
    }
  }
  
  // Nouvelle méthode pour vérifier le code de réinitialisation et définir un nouveau mot de passe
  Future<void> resetPassword(String email, String code, String newPassword) async {
    try {
      Config.log('Réinitialisation du mot de passe pour: $email');
      
      // Vérifier si le mode hors ligne est activé
      if (ApiConfig.offlineMode) {
        // Simuler un délai pour le mode hors ligne
        await Future.delayed(const Duration(seconds: 1));
        Config.log('Mode hors ligne: simulation de la réinitialisation du mot de passe');
        return;
      }
      
      // Données pour la réinitialisation du mot de passe
      final requestBody = {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      };
      
      // Envoi de la requête au serveur
      final response = await http.post(
        Uri.parse('${Config.apiUrl}${Config.authEndpoint}/confirm-reset'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      ).timeout(const Duration(seconds: Config.requestTimeout));
      
      Config.log('Statut de la réponse: ${response.statusCode}');
      
      // Traitement de la réponse
      if (response.statusCode == 200) {
        // Réinitialisation réussie
        Config.log('Mot de passe réinitialisé avec succès');
        return;
      } else if (response.statusCode == 400) {
        // Code invalide
        throw Exception('Code de réinitialisation invalide ou expiré');
      } else if (response.statusCode == 404) {
        // Email non trouvé
        throw Exception('Aucun compte n\'existe avec cet email');
      } else {
        // Autre erreur
        throw Exception('Erreur lors de la réinitialisation du mot de passe (${response.statusCode})');
      }
    } catch (e) {
      Config.log('Exception lors de la réinitialisation du mot de passe: $e');
      rethrow;
    }
  }
  
  // Nouvelle méthode pour mettre à jour le profil utilisateur
  Future<bool> updateProfile(Map<String, dynamic> userData) async {
    try {
      Config.log('Mise à jour du profil utilisateur');
      
      // Récupérer le token d'authentification
      final token = await getToken();
      if (token == null) {
        throw Exception('Non authentifié');
      }
      
      // Récupérer l'utilisateur actuel
      final currentUser = await getCurrentUser();
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }
      
      // Vérifier si le mode hors ligne est activé
      if (ApiConfig.offlineMode) {
        // En mode hors ligne, on simule une mise à jour réussie
        await Future.delayed(const Duration(seconds: 1));
        Config.log('Mode hors ligne: simulation de la mise à jour du profil');
        
        // Mettre à jour les données de l'utilisateur localement
        final updatedUser = Utilisateur(
          id: currentUser.id,
          nom: userData['nom'] ?? currentUser.nom,
          prenom: userData['prenom'] ?? currentUser.prenom,
          email: userData['email'] ?? currentUser.email,
          numeroTel: userData['numero_tel'] ?? currentUser.numeroTel,
          statut: currentUser.statut,
          emailVerifie: currentUser.emailVerifie,
          dateCreation: currentUser.dateCreation,
        );
        
        // Sauvegarder l'utilisateur mis à jour dans les préférences partagées
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, json.encode(updatedUser.toJson()));
        
        return true;
      }
      
      // Envoi de la requête au serveur
      final response = await http.put(
        Uri.parse('${Config.apiUrl}${Config.utilisateursEndpoint}/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(userData),
      ).timeout(const Duration(seconds: Config.requestTimeout));
      
      Config.log('Statut de la réponse: ${response.statusCode}');
      
      // Traitement de la réponse
      if (response.statusCode == 200) {
        // Mise à jour réussie
        final responseData = json.decode(response.body);
        final updatedUser = Utilisateur.fromJson(responseData['utilisateur']);
        
        // Sauvegarder l'utilisateur mis à jour dans les préférences partagées
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, json.encode(updatedUser.toJson()));
        
        return true;
      } else if (response.statusCode == 400) {
        // Données invalides
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Données invalides');
      } else if (response.statusCode == 401) {
        // Non authentifié
        throw Exception('Non authentifié');
      } else if (response.statusCode == 403) {
        // Mot de passe actuel incorrect
        throw Exception('Mot de passe actuel incorrect');
      } else if (response.statusCode == 409) {
        // Conflit (email déjà utilisé)
        throw Exception('Cet email est déjà utilisé par un autre compte');
      } else {
        // Autre erreur
        throw Exception('Erreur lors de la mise à jour du profil (${response.statusCode})');
      }
    } catch (e) {
      Config.log('Exception lors de la mise à jour du profil: $e');
      rethrow;
    }
  }
}
