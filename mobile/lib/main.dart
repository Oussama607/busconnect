import 'package:flutter/material.dart';
import 'package:app_pfe/screens/onboarding_screen.dart';
import 'package:app_pfe/widgets/mainnavigator.dart';
import 'package:app_pfe/services/auth_service.dart';
import 'package:app_pfe/utils/platform_utils.dart';
import 'package:permission_handler/permission_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser les dépendances web si nécessaire
  PlatformUtils.initializeWebDependencies();

  // Vérifier si l'utilisateur est déjà connecté
  final authService = AuthService();
  final isLoggedIn = await authService.isLoggedIn();

  await requestNotificationPermission();

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

// Fonction pour demander la permission de notification
Future<void> requestNotificationPermission() async {
  // Vérifier le statut actuel de la permission de notification
  final status = await Permission.notification.status;

  // Si le statut est Denied (l'utilisateur a refusé mais peut être redemandé) ou Restricted/PermanentlyDenied
  if (status.isDenied || status.isRestricted || status.isPermanentlyDenied) {
    // Demander la permission
    final result = await Permission.notification.request();

    // Gérer le résultat (optionnel, mais utile pour le débogage ou l'interface utilisateur)
    if (result.isGranted) {
      print("Notification permission granted");
    } else if (result.isDenied) {
      print("Notification permission denied");
      // Vous pouvez afficher un message à l'utilisateur expliquant pourquoi la permission est nécessaire
    } else if (result.isPermanentlyDenied) {
      print("Notification permission permanently denied");
      // Vous pouvez diriger l'utilisateur vers les paramètres de l'application
      // openAppSettings();
    }
  } else if (status.isGranted) {
    print("Notification permission already granted");
  } else if (status.isProvisional) {
    print("Notification permission granted provisionally");
  }
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, this.isLoggedIn = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Thniyti App',
      theme: ThemeData(
        primaryColor: const Color(0xFF2D3C7E),
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: const Color(0xFF2D3C7E),
          secondary: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
      ),
      // Choisir l'écran de démarrage en fonction de l'état de connexion
      home: isLoggedIn
          ? const MainNavigator(initialIndex: 0)
          : const OnboardingScreen(),
      routes: {
        '/main_navigator': (context) => const MainNavigator(initialIndex: 0),
        '/home': (context) => const MainNavigator(initialIndex: 0),
        '/schedule': (context) => const MainNavigator(initialIndex: 2),
        '/tickets': (context) => const MainNavigator(initialIndex: 2),
        '/account': (context) => const MainNavigator(initialIndex: 3),
      },
    );
  }
}
