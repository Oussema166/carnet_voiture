import 'package:flutter/material.dart';

import '../data/entretien_repository.dart';
import '../logic/dates.dart';
import '../logic/echeance_logic.dart';
import '../models/intervention.dart';

/// Historique des interventions réalisées (échéances marquées « Faite »).
class InterventionsScreen extends StatefulWidget {
  const InterventionsScreen({
    super.key,
    required this.repository,
    this.vehiculeId,
  });

  final EntretienRepository repository;

  /// `null` = tous les véhicules.
  final String? vehiculeId;

  @override
  State<InterventionsScreen> createState() => _InterventionsScreenState();
}

class _InterventionsScreenState extends State<InterventionsScreen> {
  late final Future<List<Intervention>> _chargement = widget.repository
      .interventions(vehiculeId: widget.vehiculeId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historique des interventions')),
      body: FutureBuilder<List<Intervention>>(
        future: _chargement,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Erreur : ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final liste = snap.data!;
          if (liste.isEmpty) {
            return const _Vide();
          }
          final total = liste.fold<double>(0, (s, i) => s + (i.montant ?? 0));
          return ListView.separated(
            itemCount: liste.length + 1,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return ListTile(
                  title: Text('${liste.length} intervention(s)'),
                  trailing: Text(
                    'Total : ${formatMontant(total)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                );
              }
              final i = liste[index - 1];
              final details = [
                formatDate(i.date),
                if (i.kilometrage != null) formatKm(i.kilometrage!),
                if (i.prestataire != null) i.prestataire!,
                if (widget.vehiculeId == null && i.vehiculeNom != null)
                  i.vehiculeNom!,
              ];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.build_outlined)),
                title: Text(i.typeLibelle ?? 'Intervention'),
                subtitle: Text(
                  [details.join(' · '), if (i.note != null) i.note!].join('\n'),
                ),
                isThreeLine: i.note != null,
                trailing: i.montant == null
                    ? null
                    : Text(formatMontant(i.montant!)),
              );
            },
          );
        },
      ),
    );
  }
}

class _Vide extends StatelessWidget {
  const _Vide();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Text(
          'Aucune intervention pour le moment.\n'
          'Elles apparaissent ici quand une échéance est marquée « Faite ».',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
