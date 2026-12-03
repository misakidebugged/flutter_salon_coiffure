// lib/models/client.dart
import '_json_utils.dart';

class Client {
  final int id;
  final String nom;
  final String telephone;
  final int pointsFidelite;
  final double totalDepense;

  Client({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.pointsFidelite,
    required this.totalDepense,
  });

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: asInt(json['id']),
      nom: asString(json['nom']),
      telephone: asString(json['telephone']),
      pointsFidelite: asInt(json['points_fidelite']),
      totalDepense: asDouble(json['total_depense']),
    );
  }

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'telephone': telephone,
        'points_fidelite': pointsFidelite,
        'total_depense': totalDepense,
      };

  String get tier {
    if (pointsFidelite >= 100) return 'Gold';
    if (pointsFidelite >= 50) return 'Silver';
    return 'Bronze';
  }
}