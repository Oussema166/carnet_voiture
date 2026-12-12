import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/entretien_repository.dart';
import '../logic/dates.dart';
import '../logic/echeance_logic.dart';
import '../models/echeance.dart';

/// Résultat renvoyé à l'écran précédent après une clôture.
typedef ResultatCloture = ({Echeance? suivante});

/// « Marquer comme faite » : saisie de l'intervention réalisée.
class ClotureScreen extends StatefulWidget {
  const ClotureScreen({
    super.key,
    required this.repository,
    required this.echeance,
    required this.typeLibelle,
    this.kmActuel,
  });

  final EntretienRepository repository;
  final Echeance echeance;
  final String typeLibelle;
  final int? kmActuel;

  @override
  State<ClotureScreen> createState() => _ClotureScreenState();
}

class _ClotureScreenState extends State<ClotureScreen> {
  final _form = GlobalKey<FormState>();
  late final _km = TextEditingController(
    text: widget.kmActuel?.toString() ?? '',
  );
  final _montant = TextEditingController();
  final _prestataire = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = jourSeul(DateTime.now());
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _km.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_km, _montant, _prestataire, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _kmSaisi => int.tryParse(_km.text.trim());

  double? get _montantSaisi {
    final t = _montant.text.trim().replaceAll(' ', '').replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  Future<void> _choisirDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Date de l\'intervention',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _valider() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _enregistrement = true);
    try {
      final suivante = await widget.repository.cloturer(
        widget.echeance.id,
        date: _date,
        kilometrage: _kmSaisi,
        montant: _montantSaisi,
        prestataire: _prestataire.text,
        note: _note.text,
      );
      if (mounted)
        Navigator.pop<ResultatCloture>(context, (suivante: suivante));
    } catch (e) {
      if (!mounted) return;
      setState(() => _enregistrement = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final prochaine = calculerProchaine(
      widget.echeance,
      dateFaite: _date,
      kmFait: _kmSaisi,
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.typeLibelle} faite')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InkWell(
              onTap: _choisirDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date de l\'intervention',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event),
                ),
                child: Text(formatDate(_date)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Kilométrage au compteur',
                suffixText: 'km',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.speed),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _montant,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Montant',
                suffixText: 'DT',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) =>
                  (v != null && v.trim().isNotEmpty && _montantSaisi == null)
                  ? 'Montant invalide'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _prestataire,
              decoration: const InputDecoration(
                labelText: 'Prestataire',
                hintText: 'Garage, centre de visite, assureur…',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.store_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(
                  prochaine == null ? Icons.info_outline : Icons.autorenew,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  prochaine == null
                      ? 'Pas de récurrence'
                      : 'Prochaine échéance créée automatiquement',
                ),
                subtitle: Text(
                  prochaine == null
                      ? 'Aucune nouvelle échéance ne sera créée.'
                      : [
                          if (prochaine.date != null)
                            'le ${formatDate(prochaine.date!)}',
                          if (prochaine.km != null)
                            'à ${formatKm(prochaine.km!)}',
                        ].join(' ou '),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _enregistrement ? null : _valider,
              icon: const Icon(Icons.task_alt),
              label: const Text('Marquer comme faite'),
            ),
          ],
        ),
      ),
    );
  }
}
