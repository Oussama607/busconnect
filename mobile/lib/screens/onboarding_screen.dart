import 'package:app_pfe/screens/WelcomeScreen%20.dart';
import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  _OnboardingScreenState createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      "image": "images/image1.png",
      "title": "Thnyiti: Votre e-Guide\nde Transport Public",
      "subtitle":
          "Découvrez Thniyti qui simplifie vos déplacements à Gabès, Tunisie. Accédez aux horaires en temps réel et aux itinéraires optimisés.",
      "color": const Color(0xFF04112A), // Bleu nuit très profond
    },
    {
      "image": "images/image2.png",
      "title": "Thnyiti : Votre\nCompagnon de Voyage",
      "subtitle":
          "Bienvenue sur Thniyti, l'application de transport public qui vous accompagne à chaque étape de votre trajet à Gabès.",
      "color": const Color(0xFF0C1F45), // Bleu marine foncé
    },
    {
      "image": "images/image3.png",
      "title": "Thnyiti Transit: L'Appli\nQui Simplifie Vos Déplacements",
      "subtitle": "Simplifiez votre quotidien avec Thniyti Transit !",
      "color": const Color(0xFF16567F), // Bleu pétrole modéré
    },
    {
      "image": "images/image4.png",
      "title": "Votre Pass Pour Une\nVille Connectée",
      "subtitle":
          "Connectez-vous à Gabès avec BusConnect, votre passe-partout pour explorer la ville en toute simplicité!",
      "color": const Color(0xFF8FA9D1), // Bleu lavande doux mais moins saturé
    },
  ];

  /// Déterminer la couleur du texte en fonction du fond
  Color _getTextColor(Color backgroundColor) {
    return backgroundColor.computeLuminance() > 0.5
        ? const Color.fromARGB(255, 251, 253, 254)
        : Colors.white;
  }

  void _onNextPressed() {
    if (_currentIndex == _pages.length - 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      );
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _pages[_currentIndex]["color"];
    final textColor = _getTextColor(currentColor);

    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemCount: _pages.length,
            itemBuilder: (context, index) {
              final page = _pages[index];
              return Container(
                color: page["color"],
                child: SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Image.asset(
                          page["image"],
                          width: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.bottomCenter,
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Column(
                            children: [
                              Text(
                                page["title"],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                page["subtitle"],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: textColor.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                GestureDetector(
                  onTap: _onNextPressed,
                  child: Container(
                    width: 180,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: textColor,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Center(
                      child: Text(
                        _currentIndex == _pages.length - 1
                            ? "Commencer!"
                            : "Suivant",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: currentColor,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: _currentIndex == index ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: _currentIndex == index
                            ? textColor
                            : textColor.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
