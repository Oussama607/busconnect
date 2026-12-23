// lib/models/ligne.dart
class Ligne {
  final String id;
  final String nom;
  String numero; // Non-final pour permettre la modification
  final String statut;
  final String? couleur;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  
  Ligne({
    required this.id,
    required this.nom,
    required this.numero,
    required this.statut,
    this.couleur,
    this.createdAt,
    this.updatedAt,
  });
  
  factory Ligne.fromJson(Map<String, dynamic> json) {
    return Ligne(
      id: json['_id'] ?? json['id'] ?? '', // Accepter les deux formats
      nom: json['nom'] ?? '',
      numero: json['numero'] ?? '',
      statut: json['statut'] ?? 'active',
      couleur: json['couleur'] ?? '#1976D2', // Valeur par défaut
      createdAt:
          json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt:
          json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'nom': nom,
      'numero': numero, // Inclure dans le JSON
      'statut': statut,
      'couleur': couleur,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
  
  // Méthode pour créer une copie avec des valeurs mises à jour
  Ligne copyWith({
    String? id,
    String? nom,
    String? numero,
    String? statut,
    String? couleur,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Ligne(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      numero: numero ?? this.numero,
      statut: statut ?? this.statut,
      couleur: couleur ?? this.couleur,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}