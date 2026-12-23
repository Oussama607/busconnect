import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatbotService {
  final String apiKey;
  
  ChatbotService({required this.apiKey});
  
  Future<String> generateResponse(String prompt) async {
    // Utiliser le modèle gemini-1.5-pro qui fonctionne
    final url = Uri.parse('https://generativelanguage.googleapis.com/v1/models/gemini-1.5-pro:generateContent?key=$apiKey');
    
    try {
      print('Envoi de la requête à l\'API Gemini...');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text': 'Tu es l\'assistant IA de Thniyti, une application de transport. Réponds de manière amicale et concise en français. Question: $prompt'
                }
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 1024,
          },
        }),
      );
      
      print('Statut de la réponse: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        print('Erreur: ${response.statusCode}');
        print('Réponse: ${response.body}');
        
        // Message d'erreur plus détaillé
        Map<String, dynamic> errorData = {};
        try {
          errorData = jsonDecode(response.body);
        } catch (e) {
          // Si la réponse n'est pas du JSON valide
        }
        
        String errorMessage = errorData['error']?['message'] ?? 'Erreur inconnue';
        return "Désolé, je n'ai pas pu générer une réponse. Erreur: ${response.statusCode}\n\nDétails: $errorMessage";
      }
    } catch (e) {
      print('Exception: $e');
      return "Désolé, une erreur s'est produite lors de la communication avec l'API: $e";
    }
  }
}