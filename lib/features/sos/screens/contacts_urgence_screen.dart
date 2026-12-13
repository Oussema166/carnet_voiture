
import 'package:flutter/material.dart';

import '../data/sos_repository.dart';
import '../models/contact_urgence.dart';

class ContactsUrgenceScreen extends StatefulWidget {
  const ContactsUrgenceScreen({
    super.key,
    this.repository,
  });

  final SosRepository? repository;

  @override
  State<ContactsUrgenceScreen> createState() =>
      _ContactsUrgenceScreenState();
}

class _ContactsUrgenceScreenState
    extends State<ContactsUrgenceScreen> {
  late final SosRepository _repository =
      widget.repository ?? SosRepository();

  List<ContactUrgence> _contacts = [];
  bool _chargement = true;
  String? _erreur;

  static const Map<String, String> _types = {
    'proche': 'Proche',
    'depanneur': 'Dépanneur',
    'assurance_assistance': 'Assurance / Assistance',
    'garage': 'Garage',
  };

  @override
  void initState() {
    super.initState();
    _chargerContacts();
  }

  Future<void> _chargerContacts() async {
    if (!mounted) return;

    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final contacts = await _repository.obtenirContacts();

      if (!mounted) return;

      setState(() {
        _contacts = contacts;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erreur = e.toString();
        _chargement = false;
      });
    }
  }

  Future<void> _ouvrirFormulaire({
    ContactUrgence? contact,
  }) async {
    final resultat = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return _FormulaireContactDialog(contact: contact);
      },
    );

    if (resultat == null || !mounted) return;

    try {
      if (contact == null) {
        await _repository.ajouterContact(
          nom: resultat['nom'] as String,
          telephone: resultat['telephone'] as String,
          type: resultat['type'] as String,
          prioritaire: resultat['prioritaire'] as bool,
          note: (resultat['note'] as String).isEmpty
              ? null
              : resultat['note'] as String,
        );
      } else {
        final contactModifie = ContactUrgence(
          id: contact.id,
          nom: resultat['nom'] as String,
          telephone: resultat['telephone'] as String,
          type: resultat['type'] as String,
          prioritaire:
          (resultat['prioritaire'] as bool) ? 1 : 0,
          ordre: contact.ordre,
          note: (resultat['note'] as String).isEmpty
              ? null
              : resultat['note'] as String,
        );

        await _repository.modifierContact(contactModifie);
      }

      await _chargerContacts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            contact == null
                ? 'Contact ajouté avec succès.'
                : 'Contact modifié avec succès.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> _supprimerContact(ContactUrgence contact) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer le contact ?'),
        content: Text(
          'Voulez-vous supprimer ${contact.nom} ?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true || !mounted) return;

    try {
      await _repository.supprimerContact(contact.id);
      await _chargerContacts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact supprimé.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  String _nomType(String type) {
    if (type == 'officiel') return 'Numéro officiel';
    return _types[type] ?? type;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts d’urgence'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrirFormulaire(),
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter'),
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text('Erreur : $_erreur'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _chargerContacts,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _chargerContacts,
        child: _contacts.isEmpty
            ? ListView(
          children: const [
            SizedBox(height: 100),
            Icon(
              Icons.contacts_outlined,
              size: 65,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Center(
              child: Text(
                'Aucun contact enregistré.',
              ),
            ),
          ],
        )
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Mes contacts d’urgence',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Les contacts prioritaires apparaissent en premier.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ..._contacts.map((contact) {
              final officiel =
                  contact.type == 'officiel';

              return Card(
                margin: const EdgeInsets.only(
                  bottom: 10,
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: officiel
                        ? Colors.blue.shade50
                        : Colors.red.shade50,
                    child: Icon(
                      officiel
                          ? Icons.local_police_outlined
                          : Icons.person_outline,
                      color: officiel
                          ? Colors.blue
                          : Colors.red,
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          contact.nom,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (contact.estPrioritaire)
                        const Icon(
                          Icons.star,
                          color: Colors.orange,
                          size: 20,
                        ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(
                      top: 5,
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(contact.telephone),
                        Text(
                          _nomType(contact.type),
                          style: const TextStyle(
                            fontSize: 12,
                          ),
                        ),
                        if (contact.note != null &&
                            contact.note!.isNotEmpty)
                          Text(contact.note!),
                      ],
                    ),
                  ),
                  trailing: officiel
                      ? const Icon(
                    Icons.lock_outline,
                    color: Colors.grey,
                  )
                      : PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'modifier') {
                        _ouvrirFormulaire(
                          contact: contact,
                        );
                      } else if (value ==
                          'supprimer') {
                        _supprimerContact(contact);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'modifier',
                        child: Text('Modifier'),
                      ),
                      const PopupMenuItem(
                        value: 'supprimer',
                        child: Text('Supprimer'),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Formulaire indépendant : il gère lui-même ses contrôleurs.
// ---------------------------------------------------------------------------

class _FormulaireContactDialog extends StatefulWidget {
  const _FormulaireContactDialog({this.contact});

  final ContactUrgence? contact;

  @override
  State<_FormulaireContactDialog> createState() =>
      _FormulaireContactDialogState();
}

class _FormulaireContactDialogState
    extends State<_FormulaireContactDialog> {
  late final TextEditingController _nomController;
  late final TextEditingController _telephoneController;
  late final TextEditingController _noteController;

  final _formKey = GlobalKey<FormState>();

  late String _type;
  late bool _prioritaire;

  static const Map<String, String> _types = {
    'proche': 'Proche',
    'depanneur': 'Dépanneur',
    'assurance_assistance': 'Assurance / Assistance',
    'garage': 'Garage',
  };

  @override
  void initState() {
    super.initState();

    final contact = widget.contact;

    _nomController = TextEditingController(
      text: contact?.nom ?? '',
    );
    _telephoneController = TextEditingController(
      text: contact?.telephone ?? '',
    );
    _noteController = TextEditingController(
      text: contact?.note ?? '',
    );

    _type = contact?.type ?? 'proche';
    _prioritaire = contact?.estPrioritaire ?? false;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.contact == null
            ? 'Ajouter un contact'
            : 'Modifier le contact',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                  labelText: 'Nom',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Saisissez un nom.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _telephoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Téléphone',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Saisissez un numéro.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Type de contact',
                  border: OutlineInputBorder(),
                ),
                items: _types.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _type = value);
                  }
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (facultative)',
                  prefixIcon: Icon(Icons.note_outlined),
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _prioritaire,
                title: const Text('Contact prioritaire'),
                secondary: const Icon(
                  Icons.star,
                  color: Colors.orange,
                ),
                onChanged: (value) {
                  setState(() {
                    _prioritaire = value ?? false;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;

            Navigator.pop(context, {
              'nom': _nomController.text.trim(),
              'telephone': _telephoneController.text.trim(),
              'type': _type,
              'note': _noteController.text.trim(),
              'prioritaire': _prioritaire,
            });
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
