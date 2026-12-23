// Ce fichier est utilisé uniquement pour le web
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter_web/google_maps_flutter_web.dart';
import 'dart:html' as html;

class GoogleMapsWebConfig {
  static void initialize() {
    if (kIsWeb) {
      // Initialiser l'API Google Maps pour le web
      GoogleMapsPlugin(); // Initialiser le plugin Google Maps pour Flutter Web
      
      // Vous pouvez ajouter ici d'autres configurations spécifiques au web
      const apiKey = 'VOTRE_CLE_GOOGLE_MAPS'; // Remplacez par votre clé API
      
      // Injecter le script Google Maps avec la clé API
      final script = html.ScriptElement()
        ..src = 'https://maps.googleapis.com/maps/api/js?key=$apiKey&libraries=places'
        ..type = 'text/javascript';
      
      html.document.head!.append(script);
    }
  }
}