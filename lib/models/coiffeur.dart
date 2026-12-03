// lib/models/coiffeur.dart
import '_json_utils.dart';

class Coiffeur {
  final int id;
  final String nom;
  final String specialite;
  final String telephone;
  final bool actif;

  Coiffeur({
    required this.id,
    required this.nom,
    required this.specialite,
    required this.telephone,
    required this.actif,
  });

  factory Coiffeur.fromJson(Map<String, dynamic> json) {
    return Coiffeur(
      id: asInt(json['id']),
      nom: asString(json['nom']),
      specialite: asString(json['specialite']),
      telephone: asString(json['telephone']),
      actif: asBool(json['actif']),
    );
  }

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'specialite': specialite,
        'telephone': telephone,
        'actif': actif ? 1 : 0,
      };
}