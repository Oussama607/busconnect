import 'package:flutter/material.dart';
import 'package:app_pfe/screens/chat_screen.dart';
import 'package:app_pfe/screens/recommandation_screen.dart';
import 'package:app_pfe/screens/edit_profile_screen.dart'; // Importer le nouvel écran
import 'package:app_pfe/screens/privacy_policy_screen.dart'; // Importer l\'écran de politique de confidentialité
import 'package:app_pfe/services/auth_service.dart'; // Importer AuthService
import 'package:app_pfe/screens/LoginScreen.dart'; // Importer LoginScreen

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  _AccountScreenState createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final AuthService _authService = AuthService();

  Future<void> _handleLogout() async {
    try {
      await _authService.logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la déconnexion: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A),
      body: SafeArea(
        child: Column(
          children: [
            // Top header section
            const SizedBox(height: 20),
            _buildHeader(),
            const SizedBox(height: 20),

            // Main options section taking remaining vertical space, split into two cards
            Expanded(
              child: SingleChildScrollView(
                // Permet le défilement si le contenu total dépasse la hauteur
                child: Column(
                  children: [
                    // Premier cadre blanc
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20), // Garder la marge latérale
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _buildTopOptionsList(context),
                    ),
                    const SizedBox(
                        height: 16), // Espacement entre les deux cadres
                    // Deuxième cadre blanc
                    Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20), // Garder la marge latérale
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: _buildBottomOptionsList(context),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom navigation (commenté)
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: Colors.white,
            child: Icon(Icons.person, color: Colors.blue, size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Bienvenue sur votre espace Thnyiti ',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          InkWell(
            onTap: () {
              print('Bouton mode sombre cliqué');
            },
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: const Icon(Icons.dark_mode, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  // Méthode pour construire la première liste d'options
  Widget _buildTopOptionsList(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Modifier Profil
        _buildOptionItem(
          Icons.edit_outlined,
          ' Profil',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const EditProfileScreen()),
            );
          },
        ),
        // AI Chat-Thnyiti
        _buildOptionItem(
          Icons.chat_bubble_outline,
          'AI Chat-Thnyiti',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ChatScreen()),
            );
          },
        ),
        // Nous contacter
        _buildOptionItem(
          Icons.headset_mic_outlined,
          'Nous contacter',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const RecommandationScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  // Méthode pour construire la deuxième liste d'options
  Widget _buildBottomOptionsList(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Politique de confidentialité
        _buildOptionItem(
          Icons.security_outlined,
          'Politique de confidentialité',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PrivacyPolicyScreen(),
              ),
            );
          },
        ),
        // Déconnexion
        _buildOptionItem(
          Icons.logout, // Icône de déconnexion
          'Déconnexion',
          onTap: () {
            _handleLogout();
          },
        ),
      ],
    );
  }

  Widget _buildOptionItem(
    IconData icon,
    String title, {
    bool hasCounter = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: Colors.blueGrey.shade700),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (hasCounter)
              Container(
                width: 25,
                height: 25,
                decoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '0',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              )
            else
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isSelected) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? Colors.blue : Colors.grey, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.blue : Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
