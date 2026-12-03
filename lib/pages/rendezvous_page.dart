import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/rendezvous.dart';
import '../models/client.dart';
import '../models/coiffeur.dart';
import '../models/service.dart';

class RendezvousPage extends StatefulWidget {
  const RendezvousPage({super.key});

  @override
  State<RendezvousPage> createState() => _RendezvousPageState();
}

class _RendezvousPageState extends State<RendezvousPage> {
  late Future<List<RendezVous>> _future;
  String? _statutFilter; // null = all

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = ApiService.instance
        .getRendezvous(statut: _statutFilter)
        .then((list) => list.map((e) => RendezVous.fromJson(e)).toList());
  }

  Future<void> _refresh() async {
    setState(() => _load());
    await _future;
  }

  // ---------------------------------------------------------
  // ADD / EDIT DIALOG
  // ---------------------------------------------------------
  Future<void> _openForm({RendezVous? existing}) async {
    // Pre-load the 3 dependent lists BEFORE showing the dialog
    List<Client> clients;
    List<Coiffeur> coiffeurs;
    List<Service> services;
    try {
      final results = await Future.wait([
        ApiService.instance.getClients(),
        ApiService.instance.getCoiffeurs(actifOnly: true),
        ApiService.instance.getServices(),
      ]);
      clients = (results[0] as List).map((e) => Client.fromJson(e)).toList();
      coiffeurs =
          (results[1] as List).map((e) => Coiffeur.fromJson(e)).toList();
      services = (results[2] as List).map((e) => Service.fromJson(e)).toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement: $e')),
        );
      }
      return;
    }

    if (clients.isEmpty || coiffeurs.isEmpty || services.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Il faut au moins un client, un coiffeur et un service.'),
          ),
        );
      }
      return;
    }

    // Dialog state
    int? clientId = existing?.clientId;
    int? coiffeurId = existing?.coiffeurId;
    int? serviceId = existing?.serviceId;
    DateTime dateHeure = existing?.dateHeure ?? DateTime.now().add(const Duration(hours: 1));
    String statut = existing?.statut ?? 'planifie';

    // Make sure the currently-selected ids exist in the lists; otherwise
    // (e.g., editing a rendezvous whose client was deleted) fall back to null.
    if (!clients.any((c) => c.id == clientId)) clientId = null;
    if (!coiffeurs.any((c) => c.id == coiffeurId)) coiffeurId = null;
    if (!services.any((s) => s.id == serviceId)) serviceId = null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Future<void> pickDateTime() async {
            final date = await showDatePicker(
              context: ctx,
              initialDate: dateHeure,
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (date == null) return;
            if (!ctx.mounted) return;
            final time = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay.fromDateTime(dateHeure),
            );
            if (time == null) return;
            setLocal(() {
              dateHeure = DateTime(
                  date.year, date.month, date.day, time.hour, time.minute);
            });
          }

          return AlertDialog(
            title: Text(existing == null
                ? 'Nouveau rendez-vous'
                : 'Modifier rendez-vous'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: clientId,
                    decoration: const InputDecoration(labelText: 'Client'),
                    items: clients
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text('${c.nom} (${c.telephone})',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setLocal(() => clientId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: coiffeurId,
                    decoration: const InputDecoration(labelText: 'Coiffeur'),
                    items: coiffeurs
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text('${c.nom} — ${c.specialite}',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setLocal(() => coiffeurId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: serviceId,
                    decoration: const InputDecoration(labelText: 'Service'),
                    items: services
                        .map((s) => DropdownMenuItem(
                              value: s.id,
                              child: Text('${s.nom} — ${s.prixLabel}',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setLocal(() => serviceId = v),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event),
                    title: Text(
                      'Date: ${dateHeure.day}/${dateHeure.month}/${dateHeure.year} '
                      '${dateHeure.hour.toString().padLeft(2, '0')}:'
                      '${dateHeure.minute.toString().padLeft(2, '0')}',
                    ),
                    trailing: TextButton(
                      onPressed: pickDateTime,
                      child: const Text('Choisir'),
                    ),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: statut,
                      decoration: const InputDecoration(labelText: 'Statut'),
                      items: const [
                        DropdownMenuItem(
                            value: 'planifie', child: Text('Planifié')),
                        DropdownMenuItem(
                            value: 'termine', child: Text('Terminé')),
                        DropdownMenuItem(
                            value: 'annule', child: Text('Annulé')),
                      ],
                      onChanged: (v) => setLocal(() => statut = v ?? 'planifie'),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () async {
                  if (clientId == null ||
                      coiffeurId == null ||
                      serviceId == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                          content: Text('Client, coiffeur et service requis')),
                    );
                    return;
                  }
                  final body = RendezVous(
                    id: existing?.id ?? 0,
                    clientId: clientId!,
                    coiffeurId: coiffeurId!,
                    serviceId: serviceId!,
                    dateHeure: dateHeure,
                    statut: statut,
                  ).toJson();
                  try {
                    if (existing == null) {
                      await ApiService.instance.addRendezvous(body);
                    } else {
                      await ApiService.instance
                          .updateRendezvous(existing.id, body);
                    }
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('Erreur: $e')),
                      );
                    }
                  }
                },
                child: Text(existing == null ? 'Ajouter' : 'Enregistrer'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(existing == null
                  ? 'Rendez-vous créé'
                  : 'Rendez-vous mis à jour')),
        );
      }
    }
  }

  // ---------------------------------------------------------
  // QUICK STATUS CHANGE (planifie → termine, etc.)
  // ---------------------------------------------------------
  Future<void> _changeStatus(RendezVous r, String newStatut) async {
    try {
      final body = {
        'client_id': r.clientId,
        'coiffeur_id': r.coiffeurId,
        'service_id': r.serviceId,
        'date_heure': _formatForMySql(r.dateHeure),
        'statut': newStatut,
      };
      await ApiService.instance.updateRendezvous(r.id, body);
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  static String _formatForMySql(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  Future<void> _delete(RendezVous r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce rendez-vous ?'),
        content: Text('${r.clientName ?? "-"} — ${r.serviceName ?? "-"}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiService.instance.deleteRendezvous(r.id);
        _refresh();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e')),
          );
        }
      }
    }
  }

  // ---------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------
  Color _statutColor(String statut) {
    switch (statut) {
      case 'termine':
        return Colors.green;
      case 'annule':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _chip(null, 'Tous'),
                const SizedBox(width: 8),
                _chip('planifie', 'Planifiés'),
                const SizedBox(width: 8),
                _chip('termine', 'Terminés'),
                const SizedBox(width: 8),
                _chip('annule', 'Annulés'),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<RendezVous>>(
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
                              onPressed: _refresh,
                              child: const Text('Réessayer')),
                        ],
                      ),
                    ),
                  );
                }
                final list = snapshot.data ?? [];
                if (list.isEmpty) {
                  return const Center(
                      child: Text('Aucun rendez-vous'));
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final r = list[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _statutColor(r.statut),
                          child: const Icon(Icons.calendar_month,
                              color: Colors.white),
                        ),
                        title: Text(
                            '${r.clientName ?? "Client ?"} → ${r.serviceName ?? "Service ?"}'),
                        subtitle: Text(
                          '${r.coiffeurName ?? "Coiffeur ?"}\n'
                          '${_fmtDate(r.dateHeure)} • ${r.statutLabel}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _openForm(existing: r);
                            if (v == 'delete') _delete(r);
                            if (v == 'done') _changeStatus(r, 'termine');
                            if (v == 'cancel') _changeStatus(r, 'annule');
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                                value: 'edit', child: Text('Modifier')),
                            if (r.statut != 'termine')
                              const PopupMenuItem(
                                  value: 'done',
                                  child: Text('Marquer terminé')),
                            if (r.statut != 'annule')
                              const PopupMenuItem(
                                  value: 'cancel',
                                  child: Text('Annuler')),
                            const PopupMenuItem(
                                value: 'delete', child: Text('Supprimer')),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String? value, String label) {
    final selected = _statutFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _statutFilter = value;
          _load();
        });
      },
    );
  }
}