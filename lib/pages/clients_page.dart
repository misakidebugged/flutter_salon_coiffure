import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/client.dart';

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  late Future<List<Client>> _future;
  String _search = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _load() {
    _future = ApiService.instance
        .getClients(search: _search.isEmpty ? null : _search)
        .then((list) => list.map((e) => Client.fromJson(e)).toList());
  }

  Future<void> _refresh() async {
    setState(() => _load());
    await _future;
  }

  // Debounced search — 350ms after the user stops typing
  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() {
        _search = v.trim();
        _load();
      });
    });
  }

  Future<void> _openForm({Client? existing}) async {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final telCtrl = TextEditingController(text: existing?.telephone ?? '');
    final pointsCtrl =
        TextEditingController(text: (existing?.pointsFidelite ?? 0).toString());
    final depenseCtrl = TextEditingController(
        text: (existing?.totalDepense ?? 0).toStringAsFixed(0));

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nouveau client' : 'Modifier client'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomCtrl,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: telCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pointsCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Points de fidélité'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: depenseCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Total dépensé (FRANCS)'),
              ),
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
              if (nomCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Nom requis')),
                );
                return;
              }
              final body = {
                'nom': nomCtrl.text.trim(),
                'telephone': telCtrl.text.trim(),
                'points_fidelite': int.tryParse(pointsCtrl.text) ?? 0,
                'total_depense': double.tryParse(depenseCtrl.text) ?? 0,
              };
              try {
                if (existing == null) {
                  await ApiService.instance.addClient(body);
                } else {
                  await ApiService.instance.updateClient(existing.id, body);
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
      ),
    );

    if (saved == true) {
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(existing == null
                  ? 'Client ajouté'
                  : 'Client mis à jour')),
        );
      }
    }
  }

  Future<void> _delete(Client c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce client ?'),
        content: Text('"${c.nom}" sera supprimé définitivement.'),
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
        await ApiService.instance.deleteClient(c.id);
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

  // Loyalty tier → color + label
  ({String label, Color color}) _tier(Client c) {
    if (c.pointsFidelite >= 100) {
      return (label: 'Gold', color: Colors.amber.shade700);
    }
    if (c.pointsFidelite >= 50) {
      return (label: 'Silver', color: Colors.blueGrey);
    }
    return (label: 'Bronze', color: Colors.brown);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher par nom ou téléphone...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Client>>(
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
                  return Center(
                    child: Text(_search.isEmpty
                        ? 'Aucun client'
                        : 'Aucun résultat pour "$_search"'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      final tier = _tier(c);
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: tier.color,
                          child: Text(
                            c.nom.isNotEmpty ? c.nom[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(child: Text(c.nom)),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: tier.color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                tier.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: tier.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${c.telephone.isNotEmpty ? c.telephone : "—"} • '
                          '${c.pointsFidelite} pts • '
                          '${c.totalDepense.toStringAsFixed(0)} FRANCS',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _openForm(existing: c);
                            if (v == 'delete') _delete(c);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                                value: 'edit', child: Text('Modifier')),
                            PopupMenuItem(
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
}