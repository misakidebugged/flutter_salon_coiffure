// lib/models/stats.dart
import 'rendezvous.dart';
import '_json_utils.dart';

class Stats {
  final int totalServices;
  final int totalCoiffeurs;
  final int totalClients;
  final int todayRdv;
  final double revenueMonth;
  final List<StatusCount> byStatus;
  final List<TopService> topServices;
  final List<RendezVous> todayList;

  Stats({
    required this.totalServices,
    required this.totalCoiffeurs,
    required this.totalClients,
    required this.todayRdv,
    required this.revenueMonth,
    required this.byStatus,
    required this.topServices,
    required this.todayList,
  });

  factory Stats.fromJson(Map<String, dynamic> json) {
    final totals = (json['totals'] as Map?) ?? const {};

    final rawByStatus = (json['by_status'] as List?) ?? const [];
    final rawTopServices = (json['top_services'] as List?) ?? const [];
    final rawTodayList = (json['today_list'] as List?) ?? const [];

    return Stats(
      totalServices: asInt(totals['services']),
      totalCoiffeurs: asInt(totals['coiffeurs']),
      totalClients: asInt(totals['clients']),
      todayRdv: asInt(totals['today_rdv']),
      revenueMonth: asDouble(json['revenue_month']),
      byStatus: rawByStatus
          .whereType<Map>()
          .map((e) => StatusCount.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      topServices: rawTopServices
          .whereType<Map>()
          .map((e) => TopService.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      todayList: rawTodayList
          .whereType<Map>()
          .map((e) => RendezVous.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class StatusCount {
  final String statut;
  final int count;

  StatusCount({required this.statut, required this.count});

  factory StatusCount.fromJson(Map<String, dynamic> j) => StatusCount(
        statut: asString(j['statut']),
        count: asInt(j['count']),
      );
}

class TopService {
  final String nom;
  final int count;

  TopService({required this.nom, required this.count});

  factory TopService.fromJson(Map<String, dynamic> j) => TopService(
        nom: asString(j['nom']),
        count: asInt(j['count']),
      );
}