import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/coiffeur.dart';

class CoiffeursPage extends StatefulWidget {
  const CoiffeursPage({super.key});

  @override
  State<CoiffeursPage> createState() => _CoiffeursPageState();
}

class _CoiffeursPageState extends State<CoiffeursPage> {
  late Future<List<Coiffeur>> _future;
  bool _actifsOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = ApiService.instance
        .getCoiffeurs(actifOnly: _actifsOnly)
        .then((list) => list.map((e) => Coiffeur.fromJson(e)).toList());
  }

  Future<void> _refresh() async {
    setState(() => _load());
    await _future;
  }

  // ---------------------------------------------------------
  // ADD / EDIT DIALOG — note the Switch for `actif`
  // ---------------------------------------------------------
  Future<void> _openForm({Coiffeur? existing}) async {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final specCtrl = TextEditingController(text: existing?.specialite ?? '');
    final telCtrl = TextEditingController(text: existing?.telephone ?? '');
    bool actif = existing?.actif ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            title: Text(existing == null ? 'Nouveau coiffeur' : 'Modifier coiffeur'),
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
                    controller: specCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Spécialité'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Téléphone'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Actif'),
                    subtitle: const Text('Un coiffeur inactif n\'apparaît pas dans les rendez-vous'),
                    value: actif,
                    onChanged: (v) => setLocal(() => actif = v),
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
                    'specialite': specCtrl.text.trim(),
                    'telephone': telCtrl.text.trim(),
                    'actif': actif ? 1 : 0,
                  };
                  try {
                    if (existing == null) {
                      await ApiService.instance.addCoiffeur(body);
                    } else {
                      await ApiService.instance
                          .updateCoiffeur(existing.id, body);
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
                  ? 'Coiffeur ajouté'
                  : 'Coiffeur mis à jour')),
        );
      }
    }
  }

  Future<void> _delete(Coiffeur c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce coiffeur ?'),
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
        await ApiService.instance.deleteCoiffeur(c.id);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          // Filter chip
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Actifs seulement'),
                  selected: _actifsOnly,
                  onSelected: (v) {
                    setState(() {
                      _actifsOnly = v;
                      _load();
                    });
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Coiffeur>>(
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
                  return const Center(child: Text('Aucun coiffeur'));
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              c.actif ? Colors.green : Colors.grey,
                          child: const Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(c.nom),
                        subtitle: Text(
                          '${c.specialite.isNotEmpty ? c.specialite : "—"}'
                          '${c.telephone.isNotEmpty ? " • ${c.telephone}" : ""}',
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