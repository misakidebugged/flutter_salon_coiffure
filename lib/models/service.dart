// lib/models/service.dart
import '_json_utils.dart';

class Service {
  final int id;
  final String nom;
  final String description;
  final double prix;
  final int dureeMin;

  Service({
    required this.id,
    required this.nom,
    required this.description,
    required this.prix,
    required this.dureeMin,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: asInt(json['id']),
      nom: asString(json['nom']),
      description: asString(json['description']),
      prix: asDouble(json['prix']),
      dureeMin: asInt(json['duree_min']),
    );
  }

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'description': description,
        'prix': prix,
        'duree_min': dureeMin,
      };

  String get prixLabel => '${prix.toStringAsFixed(0)} FRANCS';
}