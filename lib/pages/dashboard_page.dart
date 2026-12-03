import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import '../models/stats.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Stats> _future;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = ApiService.instance
        .getStats()
        .then((json) => Stats.fromJson(json));
  }

  Future<void> _refresh() async {
    setState(() => _load());
    await _future;
  }

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      final stats = await _future;
      await PdfService.exportRapport(stats, 'Salon de Coiffure');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Stats>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Erreur: ${snapshot.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                        onPressed: _refresh, child: const Text('Réessayer')),
                  ],
                ),
              ),
            );
          }

          final stats = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ---- KPI cards ----
                GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.0,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _KpiCard(
                      icon: Icons.content_cut,
                      label: 'Services',
                      value: '${stats.totalServices}',
                      color: Colors.deepPurple,
                    ),
                    _KpiCard(
                      icon: Icons.people,
                      label: 'Coiffeurs',
                      value: '${stats.totalCoiffeurs}',
                      color: Colors.blue,
                    ),
                    _KpiCard(
                      icon: Icons.loyalty,
                      label: 'Clients',
                      value: '${stats.totalClients}',
                      color: Colors.teal,
                    ),
                    _KpiCard(
                      icon: Icons.calendar_today,
                      label: 'RDV aujourd\'hui',
                      value: '${stats.todayRdv}',
                      color: Colors.orange,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ---- Revenue banner ----
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_money,
                          color: Colors.white, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chiffre d\'affaires du mois',
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${stats.revenueMonth.toStringAsFixed(0)} FRANCS',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ---- PDF export button ----
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _exporting ? null : _exportPdf,
                    icon: _exporting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.picture_as_pdf),
                    label: Text(_exporting
                        ? 'Génération du PDF...'
                        : 'Exporter le rapport en PDF'),
                  ),
                ),

                const SizedBox(height: 16),

                // ---- Today's appointments ----
                const Text('Rendez-vous du jour',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (stats.todayList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('Aucun rendez-vous aujourd\'hui.'),
                  )
                else
                  ...stats.todayList.map((r) {
                    final hh = r.dateHeure.hour.toString().padLeft(2, '0');
                    final mm = r.dateHeure.minute.toString().padLeft(2, '0');
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: r.statut == 'termine'
                              ? Colors.green
                              : r.statut == 'annule'
                                  ? Colors.red
                                  : Colors.orange,
                          child: Text('$hh:$mm',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        ),
                        title: Text(
                            '${r.clientName ?? "-"} → ${r.serviceName ?? "-"}'),
                        subtitle:
                            Text(r.coiffeurName ?? "-"),
                        trailing: Text(r.statutLabel),
                      ),
                    );
                  }),

                const SizedBox(height: 16),

                // ---- Top services ----
                if (stats.topServices.isNotEmpty) ...[
                  const Text('Services les plus demandés',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...stats.topServices.map((s) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.content_cut),
                        title: Text(s.nom),
                        trailing: Text('${s.count} RDV',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                      )),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(label,
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}