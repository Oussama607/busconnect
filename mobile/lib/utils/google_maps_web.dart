import 'package:flutter/foundation.dart';

// Cette classe est une version simplifiée qui ne fait rien sur mobile
class GoogleMapsWebConfig {
  static void initialize() {
    if (kIsWeb) {
      // Sur le web, cette méthode serait implémentée différemment
      // Mais comme nous avons supprimé les dépendances web, ce code ne sera jamais exécuté
      print('GoogleMapsWebConfig.initialize() appelé sur le web - non implémenté');
    } else {
      print('GoogleMapsWebConfig.initialize() appelé sur mobile - ignoré');
    }
  }
}