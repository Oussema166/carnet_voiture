import 'package:flutter/material.dart';

import '../models/echeance.dart';

/// Pastille colorée : En retard (rouge), Bientôt (orange), À jour (vert), Faite (gris).
class StatutBadge extends StatelessWidget {
  const StatutBadge(this.statut, {super.key});

  final StatutEcheance statut;

  static Color couleur(StatutEcheance s) => switch (s) {
        StatutEcheance.enRetard => Colors.red.shade700,
        StatutEcheance.bientot => Colors.orange.shade800,
        StatutEcheance.aJour => Colors.green.shade700,
        StatutEcheance.faite => Colors.blueGrey,
      };

  static IconData icone(StatutEcheance s) => switch (s) {
        StatutEcheance.enRetard => Icons.error_outline,
        StatutEcheance.bientot => Icons.schedule,
        StatutEcheance.aJour => Icons.check_circle_outline,
        StatutEcheance.faite => Icons.task_alt,
      };

  @override
  Widget build(BuildContext context) {
    final c = couleur(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone(statut), size: 14, color: c),
          const SizedBox(width: 4),
          Text(
            statut.libelle,
            style: TextStyle(
                color: c, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
