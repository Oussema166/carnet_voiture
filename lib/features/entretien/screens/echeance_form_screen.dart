import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/entretien_repository.dart';
import '../logic/dates.dart';
import '../models/echeance.dart';
import '../models/intervention.dart';
import '../models/type_echeance.dart';

/// Formulaire de création (depuis un modèle du catalogue) ou de modification
/// d'une échéance. Renvoie `true` si l'échéance a été enregistrée.
class EcheanceFormScreen extends StatefulWidget {
  const EcheanceFormScreen({
    super.key,
    required this.repository,
    required this.vehicules,
    required this.types,
    required this.vehiculeId,
    this.echeance,
  });

  final EntretienRepository repository;
  final List<VehiculeResume> vehicules;
  final List<TypeEcheance> types;
  final String vehiculeId;

  /// `null` = création.
  final Echeance? echeance;

  @override
  State<EcheanceFormScreen> createState() => _EcheanceFormScreenState();
}

class _EcheanceFormScreenState extends State<EcheanceFormScreen> {
  static const _choixRappels = [60, 30, 15, 7, 3, 1, 0];

  final _form = GlobalKey<FormState>();
  final _km = TextEditingController();
  final _intervalleMois = TextEditingController();
  final _intervalleKm = TextEditingController();
  final _note = TextEditingController();

  late String _vehiculeId;
  TypeEcheance? _type;
  DateTime? _date;
  late Set<int> _rappels;
  bool _erreurSeuil = false;
  bool _enregistrement = false;

  bool get _creation => widget.echeance == null;

  @override
  void initState() {
    super.initState();
    final e = widget.echeance;
    _vehiculeId = e?.vehiculeId ?? widget.vehiculeId;
    _rappels = {...(e?.delaisRappel ?? Echeance.delaisRappelParDefaut)};
    if (e != null) {
      _type = widget.types.where((t) => t.id == e.typeEcheanceId).firstOrNull;
      _date = e.dateEcheance;
      _km.text = e.kmEcheance?.toString() ?? '';
      _intervalleMois.text = e.intervalleMois?.toString() ?? '';
      _intervalleKm.text = e.intervalleKm?.toString() ?? '';
      _note.text = e.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_km, _intervalleMois, _intervalleKm, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Choisir un modèle préremplit la récurrence par défaut.
  void _choisirType(TypeEcheance? t) {
    setState(() {
      _type = t;
      if (t != null && _creation) {
        _intervalleMois.text = t.intervalleMoisDefaut?.toString() ?? '';
        _intervalleKm.text = t.intervalleKmDefaut?.toString() ?? '';
      }
    });
  }

  Future<void> _choisirDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Date limite',
    );
    if (d != null) setState(() => _date = d);
  }

  int? _entier(TextEditingController c) =>
      c.text.trim().isEmpty ? null : int.parse(c.text.trim());

  Future<void> _enregistrer() async {
    final km = _entier(_km);
    setState(() => _erreurSeuil = _date == null && km == null);
    if (!_form.currentState!.validate() || _erreurSeuil) return;

    setState(() => _enregistrement = true);
    try {
      final rappels = _rappels.toList();
      if (_creation) {
        await widget.repository.creer(
          vehiculeId: _vehiculeId,
          typeEcheanceId: _type!.id,
          dateEcheance: _date,
          kmEcheance: km,
          intervalleMois: _entier(_intervalleMois),
          intervalleKm: _entier(_intervalleKm),
          delaisRappel: rappels,
          note: _note.text,
        );
      } else {
        final e = widget.echeance!;
        await widget.repository.modifier(
          Echeance(
            id: e.id,
            vehiculeId: e.vehiculeId,
            typeEcheanceId: _type!.id,
            dateEcheance: _date,
            kmEcheance: km,
            intervalleMois: _entier(_intervalleMois),
            intervalleKm: _entier(_intervalleKm),
            delaisRappel: rappels,
            statut: e.statut,
            note: _note.text,
            googleEventId: e.googleEventId,
          ),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enregistrement = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur : $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final numerique = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(
        title: Text(_creation ? 'Nouvelle échéance' : 'Modifier l\'échéance'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_creation && widget.vehicules.length > 1) ...[
              DropdownButtonFormField<String>(
                value: _vehiculeId,
                decoration: const InputDecoration(
                  labelText: 'Véhicule',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final v in widget.vehicules)
                    DropdownMenuItem(
                      value: v.id,
                      child: Text('${v.nom} (${v.immatriculation})'),
                    ),
                ],
                onChanged: (v) => setState(() => _vehiculeId = v!),
              ),
              const SizedBox(height: 16),
            ],
            DropdownButtonFormField<TypeEcheance>(
              value: _type,
              decoration: const InputDecoration(
                labelText: 'Type d\'échéance',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final t in widget.types)
                  DropdownMenuItem(value: t, child: Text(t.libelle)),
              ],
              onChanged: _choisirType,
              validator: (t) => t == null ? 'Choisissez un type' : null,
            ),
            const SizedBox(height: 24),
            Text(
              'Limite (date et/ou kilométrage)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _choisirDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Date limite',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.event),
                  suffixIcon: _date == null
                      ? null
                      : IconButton(
                          tooltip: 'Effacer la date',
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(() => _date = null),
                        ),
                ),
                child: Text(_date == null ? 'Aucune' : formatDate(_date!)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _km,
              keyboardType: TextInputType.number,
              inputFormatters: numerique,
              decoration: const InputDecoration(
                labelText: 'Kilométrage limite',
                suffixText: 'km',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.speed),
              ),
            ),
            if (_erreurSeuil)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Indiquez une date limite ou un kilométrage limite.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Récurrence (pour créer la suivante automatiquement)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _intervalleMois,
                    keyboardType: TextInputType.number,
                    inputFormatters: numerique,
                    decoration: const InputDecoration(
                      labelText: 'Tous les',
                      suffixText: 'mois',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _intervalleKm,
                    keyboardType: TextInputType.number,
                    inputFormatters: numerique,
                    decoration: const InputDecoration(
                      labelText: 'Tous les',
                      suffixText: 'km',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Rappels', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final j in _choixRappels)
                  FilterChip(
                    label: Text(j == 0 ? 'Jour J' : 'J-$j'),
                    selected: _rappels.contains(j),
                    onSelected: (oui) => setState(
                      () => oui ? _rappels.add(j) : _rappels.remove(j),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note',
                hintText: 'Assureur, n° de police, garage…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _enregistrement ? null : _enregistrer,
              icon: const Icon(Icons.save),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
