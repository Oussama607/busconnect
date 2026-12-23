import 'package:flutter/material.dart';
import 'package:app_pfe/services/auth_service.dart';
import 'package:app_pfe/models/utilisateur.dart';
import 'package:app_pfe/utils/validators.dart';

import '../widgets/custom.text_field.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _numeroTelController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  String? _successMessage;
  Utilisateur? _utilisateur;
  bool _showPasswordFields = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _numeroTelController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.getCurrentUser();
      if (user != null) {
        setState(() {
          _utilisateur = user;
          _nomController.text = user.nom;
          _prenomController.text = user.prenom;
          _emailController.text = user.email;
          _numeroTelController.text = user.numeroTel;
        });
      } else {
        setState(() {
          _errorMessage =
              "Impossible de récupérer les informations de l'utilisateur";
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Erreur: ${e.toString()}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // Préparer les données à mettre à jour
      final updatedData = {
        'nom': _nomController.text,
        'prenom': _prenomController.text,
        'email': _emailController.text,
        'numero_tel': _numeroTelController.text,
      };

      // Vérifier si l'utilisateur souhaite changer de mot de passe
      final changingPassword = _newPasswordController.text.isNotEmpty ||
          _confirmPasswordController.text.isNotEmpty;

      if (changingPassword) {
        // Si les champs de mot de passe sont remplis, valider
        if (_newPasswordController.text != _confirmPasswordController.text) {
          setState(() {
            _errorMessage = "Les nouveaux mots de passe ne correspondent pas";
            _isLoading = false;
          });
          return;
        }

        // Ajouter le mot de passe actuel et le nouveau mot de passe aux données
        // Le mot de passe actuel est nécessaire si on change le mot de passe
        if (_currentPasswordController.text.isEmpty) {
          setState(() {
            _errorMessage =
                "Veuillez entrer votre mot de passe actuel pour changer de mot de passe.";
            _isLoading = false;
          });
          return;
        }

        updatedData['currentPassword'] = _currentPasswordController.text;
        updatedData['newPassword'] = _newPasswordController.text;
      } else {
        // Si l'utilisateur ne change pas de mot de passe, s'assurer que les champs de mot de passe sont vides
        // et ne pas inclure les validations de mot de passe.
        // Les validations des autres champs (_formKey.currentState!.validate()) ont déjà été faites.
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      }

      // Mettre à jour le profil
      // L'endpoint backend doit gérer la mise à jour partielle (sans mot de passe si non fourni)
      final result = await _authService.updateProfile(updatedData);

      setState(() {
        _successMessage = "Profil mis à jour avec succès";
        // Clear password fields only if password was changed successfully or if user was not changing password
        if (changingPassword || _errorMessage == null) {
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
        }
      });

      // Recharger les données utilisateur pour mettre à jour l'interface si nécessaire
      await _loadUserData();
    } catch (e) {
      setState(() {
        _errorMessage = "Erreur lors de la mise à jour: ${e.toString()}";
        _successMessage = null; // Clear success message on error
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Méthode pour afficher une boîte de dialogue de confirmation
  Future<void> _showConfirmationDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer les modifications'),
        content:
            const Text('Êtes-vous sûr de vouloir mettre à jour votre profil ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white, // Assure que le texte est blanc
              textStyle: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _updateProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        title: const Text(
          'Modifier Profil',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo de profil (optionnel)
            Center(
              child: Stack(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Color(0xFFF1F5F9),
                    child:
                        Icon(Icons.person, size: 50, color: Color(0xFF1E3A8A)),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      height: 32,
                      width: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E3A8A),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Message d'erreur
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ),

            // Message de succès
            if (_successMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _successMessage!,
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                    ),
                  ],
                ),
              ),

            // Informations personnelles
            const Text(
              'Informations personnelles',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
            const SizedBox(height: 16),

            // Nom
            CustomTextField(
              controller: _nomController,
              labelText: 'Nom',
              prefixIcon: Icons.person_outline,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer votre nom';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Prénom
            CustomTextField(
              controller: _prenomController,
              labelText: 'Prénom',
              prefixIcon: Icons.person_outline,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer votre prénom';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Email
            CustomTextField(
              controller: _emailController,
              labelText: 'Email',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer votre email';
                }
                if (!Validators.isValidEmail(value)) {
                  return 'Veuillez entrer un email valide';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Numéro de téléphone
            CustomTextField(
              controller: _numeroTelController,
              labelText: 'Numéro de téléphone',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Veuillez entrer votre numéro de téléphone';
                }
                if (!Validators.isValidTunisianPhone(value)) {
                  return 'Veuillez entrer un numéro de téléphone tunisien valide';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Section mot de passe
            const Text(
              'Changer le mot de passe',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
            const SizedBox(height: 16),

            // Button to show/hide password fields
            Center(
              child: OutlinedButton(
                onPressed: () {
                  setState(() {
                    _showPasswordFields = !_showPasswordFields;
                    // Clear password fields when hiding them
                    if (!_showPasswordFields) {
                      _currentPasswordController.clear();
                      _newPasswordController.clear();
                      _confirmPasswordController.clear();
                      // Also clear any password-related validation errors if form was validated while fields were visible
                      _formKey.currentState
                          ?.reset(); // Reset form state to clear validation messages
                    }
                  });
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _showPasswordFields
                      ? Colors.redAccent
                      : const Color(0xFF1E3A8A), // Change color based on state
                  side: BorderSide(
                      color: _showPasswordFields
                          ? Colors.redAccent
                          : const Color(0xFF1E3A8A)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  _showPasswordFields
                      ? 'Annuler la modification du mot de passe'
                      : 'Modifier le mot de passe',
                ),
              ),
            ),

            // Password fields (shown conditionally)
            if (_showPasswordFields) ...[
              const SizedBox(height: 16),

              // Mot de passe actuel
              CustomTextField(
                controller: _currentPasswordController,
                labelText: 'Mot de passe actuel',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                validator: (value) {
                  if (_showPasswordFields && (value == null || value.isEmpty)) {
                    return 'Veuillez entrer votre mot de passe actuel';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Nouveau mot de passe
              CustomTextField(
                controller: _newPasswordController,
                labelText: 'Nouveau mot de passe',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                validator: (value) {
                  if (_showPasswordFields && (value == null || value.isEmpty)) {
                    return 'Veuillez entrer un nouveau mot de passe';
                  }
                  // Utiliser la validation du modèle Utilisateur (min 6 caractères)
                  if (_showPasswordFields &&
                      value != null &&
                      value.isNotEmpty &&
                      value.length < 6) {
                    return 'Le mot de passe doit contenir au moins 6 caractères';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Confirmer le nouveau mot de passe
              CustomTextField(
                controller: _confirmPasswordController,
                labelText: 'Confirmer le nouveau mot de passe',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                validator: (value) {
                  if (_showPasswordFields && (value == null || value.isEmpty)) {
                    return 'Veuillez confirmer votre nouveau mot de passe';
                  }
                  if (_showPasswordFields &&
                      value != null &&
                      value != _newPasswordController.text) {
                    return 'Les mots de passe ne correspondent pas';
                  }
                  return null;
                },
              ),
              const SizedBox(
                  height: 24), // Add spacing after password fields when shown
            ],

            // Bouton de mise à jour
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _showConfirmationDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Mettre à jour',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
