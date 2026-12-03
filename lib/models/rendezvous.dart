// lib/models/rendezvous.dart
import '_json_utils.dart';

class RendezVous {
  final int id;
  final int clientId;
  final int coiffeurId;
  final int serviceId;
  final DateTime dateHeure;
  final String statut;

  // Joined display fields (may be null if a FK was deleted)
  final String? clientName;
  final String? coiffeurName;
  final String? serviceName;
  final double? prix;

  RendezVous({
    required this.id,
    required this.clientId,
    required this.coiffeurId,
    required this.serviceId,
    required this.dateHeure,
    required this.statut,
    this.clientName,
    this.coiffeurName,
    this.serviceName,
    this.prix,
  });

  factory RendezVous.fromJson(Map<String, dynamic> json) {
    return RendezVous(
      id: asInt(json['id']),
      clientId: asInt(json['client_id']),
      coiffeurId: asInt(json['coiffeur_id']),
      serviceId: asInt(json['service_id']),
      dateHeure: asDateTime(json['date_heure']),
      statut: asString(json['statut']).isEmpty
          ? 'planifie'
          : asString(json['statut']),
      clientName: json['client_name'] == null ? null : asString(json['client_name']),
      coiffeurName:
          json['coiffeur_name'] == null ? null : asString(json['coiffeur_name']),
      serviceName:
          json['service_name'] == null ? null : asString(json['service_name']),
      prix: json['prix'] == null ? null : asDouble(json['prix']),
    );
  }

  Map<String, dynamic> toJson() => {
        'client_id': clientId,
        'coiffeur_id': coiffeurId,
        'service_id': serviceId,
        'date_heure': _formatForMySql(dateHeure),
        'statut': statut,
      };

  static String _formatForMySql(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  String get statutLabel {
    switch (statut) {
      case 'planifie':
        return 'Planifié';
      case 'termine':
        return 'Terminé';
      case 'annule':
        return 'Annulé';
      default:
        return statut;
    }
  }
}