
class ContactUrgence {
  final String id;
  final String nom;
  final String telephone;
  final String type;
  final int prioritaire;
  final int ordre;
  final String? note;

  const ContactUrgence({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.type,
    this.prioritaire = 0,
    this.ordre = 0,
    this.note,
  });

  bool get estPrioritaire => prioritaire == 1;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'telephone': telephone,
      'type': type,
      'prioritaire': prioritaire,
      'ordre': ordre,
      'note': note,
    };
  }

  factory ContactUrgence.fromMap(Map<String, dynamic> map) {
    return ContactUrgence(
      id: map['id'] as String,
      nom: map['nom'] as String,
      telephone: map['telephone'] as String,
      type: map['type'] as String,
      prioritaire: map['prioritaire'] as int? ?? 0,
      ordre: map['ordre'] as int? ?? 0,
      note: map['note'] as String?,
    );
  }

  ContactUrgence copyWith({
    String? nom,
    String? telephone,
    String? type,
    int? prioritaire,
    int? ordre,
    String? note,
  }) {
    return ContactUrgence(
      id: id,
      nom: nom ?? this.nom,
      telephone: telephone ?? this.telephone,
      type: type ?? this.type,
      prioritaire: prioritaire ?? this.prioritaire,
      ordre: ordre ?? this.ordre,
      note: note ?? this.note,
    );
  }
}
