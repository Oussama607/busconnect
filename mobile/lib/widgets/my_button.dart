import 'package:flutter/material.dart';
import 'dart:math' as math;

class CircularRotatingButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color borderColor;
  final Color backgroundColor;
  final Color iconColor;

  const CircularRotatingButton({
    super.key,
    required this.onTap,
    required this.borderColor,
    required this.backgroundColor,
    required this.iconColor,
  });

  @override
  _CircularRotatingButtonState createState() => _CircularRotatingButtonState();
}

class _CircularRotatingButtonState extends State<CircularRotatingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500), // Temps de rotation
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _rotateButton() {
    _controller.forward(from: 0.0); // Lance l'animation de rotation
    widget.onTap(); // Exécute l'action du bouton
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _rotateButton,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.rotate(
            angle: _controller.value * 2 * math.pi, // Rotation complète
            child: child,
          );
        },
        child: Container(
          width: 80, // Taille du cercle extérieur
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.borderColor, // Couleur du contour
              width: 3,
            ),
          ),
          child: Center(
            child: Container(
              width: 65, // Taille du bouton interne
              height: 65,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.backgroundColor, // Fond du bouton
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_forward_ios, // Icône de flèche
                  size: 26,
                  color: widget.iconColor, // Couleur de l'icône
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
