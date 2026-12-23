class Utilisateur {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final String numeroTel;
  final String statut;
  final bool emailVerifie;
  final DateTime dateCreation;
  
  Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.numeroTel,
    required this.statut,
    required this.emailVerifie,
    required this.dateCreation,
  });
  
  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      id: json['_id'] ?? json['id'] ?? '',
      nom: json['nom'] ?? '',
      prenom: json['prenom'] ?? '',
      email: json['email'] ?? '',
      numeroTel: json['numero_tel'] ?? '',
      statut: json['statut'] ?? 'inactif',
      emailVerifie: json['email_verifie'] ?? false,
      dateCreation: json['date_creation'] != null 
          ? DateTime.parse(json['date_creation']) 
          : DateTime.now(),
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'prenom': prenom,
      'email': email,
      'numero_tel': numeroTel,
      'statut': statut,
      'email_verifie': emailVerifie,
      'date_creation': dateCreation.toIso8601String(),
    };
  }
}
