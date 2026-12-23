import 'package:flutter/foundation.dart';

class PlatformUtils {
  static bool get isWeb => kIsWeb;
  static bool get isMobile => !kIsWeb;
  
  static void initializeWebDependencies() {
    // Cette méthode ne fait rien sur mobile
    // Sur web, elle serait implémentée différemment
    if (kIsWeb) {
      print('Web dependencies initialization skipped on mobile');
    }
  }
}