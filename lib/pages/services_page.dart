import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/service.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  // ---- State ----
  late Future<List<Service>> _future;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = ApiService.instance
        .getServices()
        .then((list) => list.map((e) => Service.fromJson(e)).toList());
  }

  Future<void> _refresh() async {
    setState(() => _load());
    await _future; // let RefreshIndicator spin until done
  }

  // ---------------------------------------------------------
  // ADD / EDIT DIALOG
  // ---------------------------------------------------------
  Future<void> _openForm({Service? existing}) async {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final prixCtrl = TextEditingController(
        text: existing?.prix.toStringAsFixed(0) ?? '');
    final dureeCtrl = TextEditingController(
        text: existing?.dureeMin.toString() ?? '30');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nouveau service' : 'Modifier service'),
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
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: prixCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Prix (FRANCS)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dureeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Durée (min)'),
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
              // Minimal validation
              if (nomCtrl.text.trim().isEmpty ||
                  prixCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Nom et prix requis')),
                );
                return;
              }
              final body = {
                'nom': nomCtrl.text.trim(),
                'description': descCtrl.text.trim(),
                'prix': double.tryParse(prixCtrl.text) ?? 0,
                'duree_min': int.tryParse(dureeCtrl.text) ?? 30,
              };
              try {
                if (existing == null) {
                  await ApiService.instance.addService(body);
                } else {
                  await ApiService.instance.updateService(existing.id, body);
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
                  ? 'Service ajouté'
                  : 'Service mis à jour')),
        );
      }
    }
  }

  // ---------------------------------------------------------
  // DELETE
  // ---------------------------------------------------------
  Future<void> _delete(Service s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce service ?'),
        content: Text('"${s.nom}" sera supprimé définitivement.'),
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
        await ApiService.instance.deleteService(s.id);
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
  // BUILD
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // NOTE: this Scaffold lives INSIDE HomeShell's Scaffold.
      // That's fine — nested Scaffold is allowed and gives each page
      // its own FloatingActionButton + AppBar-less content.
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher un service...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),

          // List
          Expanded(
            child: FutureBuilder<List<Service>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _ErrorView(
                    message: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }
                final all = snapshot.data ?? [];
                final filtered = _search.isEmpty
                    ? all
                    : all
                        .where((s) => s.nom.toLowerCase().contains(_search))
                        .toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('Aucun service trouvé'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final s = filtered[i];
                      return ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.content_cut),
                        ),
                        title: Text(s.nom),
                        subtitle: Text(
                          '${s.prixLabel} • ${s.dureeMin} min'
                          '${s.description.isNotEmpty ? "\n${s.description}" : ""}',
                        ),
                        isThreeLine: s.description.isNotEmpty,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _openForm(existing: s);
                            if (v == 'delete') _delete(s);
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

// Small reusable error widget — copy this into other pages
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}