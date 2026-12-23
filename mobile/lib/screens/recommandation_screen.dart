import 'package:app_pfe/config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import 'package:lottie/lottie.dart';

class RecommandationScreen extends StatefulWidget {
  const RecommandationScreen({super.key});

  @override
  State<RecommandationScreen> createState() => _RecommandationScreenState();
}

class _RecommandationScreenState extends State<RecommandationScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _sujetController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  
  String _selectedType = 'probleme';
  bool _isSubmitting = false;
  bool _showSuccess = false;
  bool _showError = false;
  String _errorMessage = '';
  bool _isAuthenticated = false;
  bool _checkingAuth = true;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  // Palette de couleurs moderne
  final Color primaryColor = const Color(0xFF4A61DD); // Bleu moderne
  final Color accentColor = const Color(0xFFFF7D54);  // Orange corail
  final Color backgroundColor = const Color(0xFFF8F9FC); // Bleu très pâle
  final Color cardColor = Colors.white;
  final Color textColorPrimary = const Color(0xFF2C3E50); // Bleu foncé
  final Color textColorSecondary = const Color(0xFF7F8C8D); // Gris
  
  // Liste des types de recommandation avec des icônes plus modernes
  final List<Map<String, dynamic>> _types = [
    {'value': 'suggestion', 'label': 'Suggestion', 'icon': Icons.lightbulb, 'color': const Color(0xFFFFD166)},
    {'value': 'probleme', 'label': 'Problème', 'icon': Icons.error, 'color': const Color(0xFFEF476F)},
    {'value': 'question', 'label': 'Question', 'icon': Icons.help, 'color': const Color(0xFF06D6A0)},
    {'value': 'autre', 'label': 'Autre', 'icon': Icons.more_horiz, 'color': const Color(0xFF118AB2)},
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward();
    
    // Vérifier l'authentification au chargement
    _checkAuthentication();
  }

  @override
  void dispose() {
    _sujetController.dispose();
    _messageController.dispose();
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _checkAuthentication() async {
    setState(() {
      _checkingAuth = true;
      _showError = false;
    });
    
    try {
      final isLoggedIn = await _authService.isLoggedIn();
      
      print('Utilisateur connecté: $isLoggedIn');
      
      setState(() {
        _isAuthenticated = isLoggedIn;
        _checkingAuth = false;
        
        if (!isLoggedIn) {
          _showError = true;
          _errorMessage = 'Vous devez être connecté pour envoyer une recommandation';
        }
      });
    } catch (e) {
      print('Erreur lors de la vérification de l\'authentification: $e');
      setState(() {
        _isAuthenticated = false;
        _checkingAuth = false;
        _showError = true;
        _errorMessage = 'Erreur lors de la vérification de l\'authentification';
      });
    }
  }
  
  void _navigateToLogin() {
    Navigator.pushNamed(context, '/login').then((_) {
      _checkAuthentication();
    });
  }

  Future<void> _envoyerRecommandation() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSubmitting = true;
      _showSuccess = false;
      _showError = false;
    });
    
    try {
      final token = await _authService.getToken();
      
      if (token == null) {
        throw Exception('Vous devez être connecté pour envoyer une recommandation');
      }
      
      final data = {
        'sujet': _sujetController.text,
        'message': _messageController.text,
        'type': _selectedType,
      };
      
      final response = await http.post(
        Uri.parse('${Config.apiUrl}/api/recommandations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      );
      
      if (response.statusCode == 201) {
        setState(() {
          _isSubmitting = false;
          _showSuccess = true;
          _sujetController.clear();
          _messageController.clear();
        });
        
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) {
            setState(() {
              _showSuccess = false;
            });
          }
        });
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['message'] ?? 'Une erreur est survenue');
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _showError = true;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Statut transparent
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    
    return Scaffold(
      backgroundColor: backgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: textColorPrimary,
        title: Text(
          'Nous contacter',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: textColorPrimary,
          ),
        ),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: primaryColor,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _checkingAuth
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: primaryColor,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Vérification de votre compte...',
                    style: TextStyle(
                      fontSize: 16,
                      color: textColorSecondary,
                    ),
                  ),
                ],
              ),
            )
          : !_isAuthenticated
              ? _buildAuthenticationRequired()
              : _buildMainContent(),
    );
  }
  
  Widget _buildMainContent() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            backgroundColor,
            const Color(0xFFE7EEFF),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec animation
                  Center(
                    child: Column(
                      children: [
                        // Animation de bus/message envoyé
                        Container(
                          height: 220,
                          width: 220,
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Lottie.network(
                            'https://assets9.lottiefiles.com/packages/lf20_9xRnlw.json', // Animation de bus
                            repeat: true,
                          ),
                        ),
                        Text(
                          'Envoyez-nous votre message',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: textColorPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Vos commentaires sont essentiels pour améliorer notre service de transport. Partagez vos idées et suggestions avec nous.',
                            style: TextStyle(
                              fontSize: 16,
                              color: textColorSecondary,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Messages de succès ou d'erreur
                  if (_showSuccess)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 60,
                            width: 60,
                            child: Lottie.network(
                              'https://assets3.lottiefiles.com/packages/lf20_s2lryxtd.json', // Animation d'envoi de message
                              repeat: false,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Message envoyé avec succès !',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[800],
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Merci pour votre contribution. Nous l\'examinerons dans les plus brefs délais.',
                                  style: TextStyle(color: Colors.green[700]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  if (_showError)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        border: Border.all(color: Colors.red[200]!),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.error, color: Colors.red[600]),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Erreur',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red[800],
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _errorMessage,
                                  style: TextStyle(color: Colors.red[700]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  
                  // Type de recommandation
                  Text(
                    'Type de message',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColorPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Sélection de type améliorée
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _types.length,
                      itemBuilder: (context, index) {
                        final type = _types[index];
                        final bool isSelected = _selectedType == type['value'];
                        
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedType = type['value'];
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.only(right: 16),
                            width: 100,
                            decoration: BoxDecoration(
                              color: isSelected ? type['color'] : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected 
                                    ? type['color'].withOpacity(0.4)
                                    : Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                              border: isSelected
                                  ? null
                                  : Border.all(color: Colors.grey[200]!),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isSelected 
                                        ? Colors.white.withOpacity(0.3)
                                        : type['color'].withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    type['icon'],
                                    color: isSelected ? Colors.white : type['color'],
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  type['label'],
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : textColorPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Champ de sujet amélioré
                  Text(
                    'Sujet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColorPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextFormField(
                      controller: _sujetController,
                      decoration: InputDecoration(
                        hintText: 'Titre de votre message',
                        hintStyle: TextStyle(
                          color: textColorSecondary.withOpacity(0.6),
                        ),
                        prefixIcon: Icon(
                          Icons.title,
                          color: primaryColor,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: primaryColor,
                            width: 2,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        color: textColorPrimary,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un sujet';
                        }
                        if (value.length < 5) {
                          return 'Le sujet doit contenir au moins 5 caractères';
                        }
                        return null;
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Champ de message amélioré
                  Text(
                    'Message',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColorPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextFormField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Détaillez votre message ici...',
                        hintStyle: TextStyle(
                          color: textColorSecondary.withOpacity(0.6),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(20),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: primaryColor,
                            width: 2,
                          ),
                        ),
                      ),
                      maxLines: 8,
                      style: TextStyle(
                        fontSize: 16,
                        color: textColorPrimary,
                        height: 1.5,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un message';
                        }
                        if (value.length < 10) {
                          return 'Le message doit contenir au moins 10 caractères';
                        }
                        return null;
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Bouton d'envoi amélioré
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _envoyerRecommandation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        shadowColor: primaryColor.withOpacity(0.4),
                      ),
                      child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send_rounded, size: 20),
                              SizedBox(width: 12),
                              Text(
                                'Envoyer mon message',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Notice de sécurité améliorée
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield,
                          color: Colors.grey[500],
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Vos messages sont sécurisés et ne seront utilisés que pour améliorer nos services. Nous vous répondrons dans les plus brefs délais.',
                            style: TextStyle(
                              fontSize: 14,
                              color: textColorSecondary,
                              height: MediaQuery.of(context).textScaleFactor * 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildAuthenticationRequired() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            backgroundColor,
            const Color(0xFFE7EEFF),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animation pour l'écran de connexion (bus/transport)
              SizedBox(
                height: 200,
                width: 200,
                child: Lottie.network(
                  'https://assets6.lottiefiles.com/packages/lf20_aw7qgQrfsl.json', // Animation de bus/transport pour la page de login
                  repeat: true,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Connexion requise',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textColorPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Pour envoyer une recommandation, vous devez être connecté à votre compte.',
                  style: TextStyle(
                    fontSize: 16,
                    color: textColorSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 40),
              Container(
                width: double.infinity,
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 32),
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _navigateToLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Se connecter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Retour',
                  style: TextStyle(
                    fontSize: 16,
                    color: primaryColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}