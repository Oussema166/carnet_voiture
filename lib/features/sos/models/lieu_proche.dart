
class LieuProche {
  final String id;
  final String nom;
  final String categorie;
  final double latitude;
  final double longitude;
  final double distanceMetres;
  final String? adresse;

  const LieuProche({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.latitude,
    required this.longitude,
    required this.distanceMetres,
    this.adresse,
  });

  String get distanceFormatee {
    if (distanceMetres < 1000) {
      return '${distanceMetres.round()} m';
    }
    return '${(distanceMetres / 1000).toStringAsFixed(1)} km';
  }

  String get lienGoogleMaps =>
      'https://www.google.com/maps/dir/?api=1'
          '&destination=$latitude,$longitude';
}
