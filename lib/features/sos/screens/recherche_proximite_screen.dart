
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/lieu_proche.dart';
import '../services/recherche_proximite_service.dart';

class RechercheProximiteScreen extends StatefulWidget {
  const RechercheProximiteScreen({
    super.key,
    this.service,
  });

  final RechercheProximiteService? service;

  @override
  State<RechercheProximiteScreen> createState() =>
      _RechercheProximiteScreenState();
}

class _RechercheProximiteScreenState
    extends State<RechercheProximiteScreen> {
  late final RechercheProximiteService _service;

  List<LieuProche> _lieux = [];
  String _categorieSelectionnee = 'Tous';
  bool _chargement = false;
  String? _erreur;
  bool _rechercheEffectuee = false;

  final List<String> _categories = [
    'Tous',
    'Garage',
    'Dépanneur',
    'Hôpital',
  ];

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? RechercheProximiteService();
  }

  @override
  void dispose() {
    if (widget.service == null) {
      _service.fermer();
    }
    super.dispose();
  }

  List<LieuProche> get _lieuxFiltres {
    if (_categorieSelectionnee == 'Tous') {
      return _lieux;
    }

    return _lieux
        .where((lieu) => lieu.categorie == _categorieSelectionnee)
        .toList();
  }

  Future<void> _rechercher() async {
    setState(() {
      _chargement = true;
      _erreur = null;
      _rechercheEffectuee = true;
    });

    try {
      final resultats = await _service.rechercherAutourDeMoi();

      if (!mounted) return;

      setState(() {
        _lieux = resultats;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _chargement = false;
        _erreur = e.toString().replaceFirst('Exception: ', '');
        _lieux = [];
      });
    }
  }

  Future<void> _ouvrirItineraire(LieuProche lieu) async {
    final uri = Uri.parse(lieu.lienGoogleMaps);

    try {
      final ouvert = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!ouvert && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d’ouvrir Google Maps.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de l’ouverture de la carte.'),
        ),
      );
    }
  }

  IconData _iconeCategorie(String categorie) {
    switch (categorie) {
      case 'Garage':
        return Icons.car_repair;
      case 'Dépanneur':
        return Icons.car_crash;
      case 'Hôpital':
        return Icons.local_hospital;
      default:
        return Icons.place;
    }
  }

  Color _couleurCategorie(String categorie) {
    switch (categorie) {
      case 'Garage':
        return Colors.blue;
      case 'Dépanneur':
        return Colors.orange;
      case 'Hôpital':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _construireCarteLieu(LieuProche lieu) {
    final couleur = _couleurCategorie(lieu.categorie);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: couleur.withValues(alpha: 0.12),
                  child: Icon(
                    _iconeCategorie(lieu.categorie),
                    color: couleur,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lieu.nom,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lieu.categorie,
                        style: TextStyle(
                          color: couleur,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.location_on, size: 18),
                Text(
                  lieu.distanceFormatee,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (lieu.adresse != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.location_city,
                    size: 18,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lieu.adresse!,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _ouvrirItineraire(lieu),
                icon: const Icon(Icons.directions),
                label: const Text('Voir l’itinéraire'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construireEtatVide() {
    if (_chargement) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_off,
                size: 48,
                color: Colors.orange,
              ),
              const SizedBox(height: 12),
              Text(
                _erreur!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _rechercher,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_rechercheEffectuee) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off,
                size: 48,
                color: Colors.grey,
              ),
              SizedBox(height: 12),
              Text(
                'Aucun établissement trouvé dans un rayon de 5 km.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                'Essayez à nouveau ou vérifiez votre connexion Internet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.travel_explore,
              size: 64,
              color: Colors.blueGrey,
            ),
            SizedBox(height: 16),
            Text(
              'Trouvez les établissements autour de vous',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Garages, dépanneurs et hôpitaux à proximité.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('À proximité'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _chargement ? null : _rechercher,
                icon: const Icon(Icons.my_location),
                label: const Text('Rechercher autour de moi'),
              ),
            ),
          ),
          if (_rechercheEffectuee && !_chargement && _erreur == null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: _categories.map((categorie) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(categorie),
                      selected: _categorieSelectionnee == categorie,
                      onSelected: (_) {
                        setState(() {
                          _categorieSelectionnee = categorie;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          if (_rechercheEffectuee && !_chargement && _erreur == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_lieuxFiltres.length} établissement(s) trouvé(s)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          Expanded(
            child: _lieuxFiltres.isNotEmpty
                ? ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _lieuxFiltres.length,
              itemBuilder: (context, index) =>
                  _construireCarteLieu(_lieuxFiltres[index]),
            )
                : _construireEtatVide(),
          ),
        ],
      ),
    );
  }
}
