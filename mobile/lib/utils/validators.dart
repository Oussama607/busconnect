class Validators {
  // Validation d'email
  static bool isValidEmail(String email) {
    final emailRegExp = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegExp.hasMatch(email);
  }
  
  // Validation de numéro de téléphone tunisien
  static bool isValidTunisianPhone(String phone) {
    // Format: +216 XX XXX XXX ou 2X XXX XXX ou 5X XXX XXX ou 9X XXX XXX
    final phoneRegExp = RegExp(r'^(\+216)?[2459]\d{7}$');
    return phoneRegExp.hasMatch(phone.replaceAll(' ', ''));
  }
  
  // Validation de mot de passe fort
  static bool isStrongPassword(String password) {
    // Au moins 8 caractères, une majuscule, une minuscule, un chiffre et un caractère spécial
    final passwordRegExp = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$'
    );
    return passwordRegExp.hasMatch(password);
  }
}
