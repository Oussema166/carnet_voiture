
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'features/sos/screens/sos_screen.dart';
import 'features/entretien/screens/echeances_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation SQLite pour Windows, Linux et macOS.
  // Android et iOS continuent d'utiliser sqflite normalement.
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const CarnetApp());
}

class CarnetApp extends StatelessWidget {
  const CarnetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carnet de la voiture',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const AccueilTemporaire(),
    );
  }
}

/// Accueil TEMPORAIRE pour lancer chaque module pendant le développement.
class AccueilTemporaire extends StatelessWidget {
  const AccueilTemporaire({super.key});

  static final List<(String, String, IconData, Widget Function()?)>
  modules = [
    ('Véhicules', 'Maram', Icons.directions_car_outlined, null),
    (
    'Entretien',
    'Oussema',
    Icons.build_outlined,
        () => const EcheancesScreen(),
    ),
    ('Constat amiable', 'Adem', Icons.assignment_outlined, null),
    (
    'SOS et assistance',
    'Sinda',
    Icons.sos_outlined,
        () => const SosScreen(),
    ),
    (
    'Budget et dépenses',
    'Arwa',
    Icons.account_balance_wallet_outlined,
    null,
    ),
    ('Documents', 'Ahmed', Icons.folder_outlined, null),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carnet de la voiture'),
      ),
      body: ListView(
        children: [
          for (final (titre, auteur, icone, ecran) in modules)
            ListTile(
              leading: Icon(icone),
              title: Text(titre),
              subtitle: Text(
                ecran == null ? '$auteur · à venir' : auteur,
              ),
              enabled: ecran != null,
              trailing: const Icon(Icons.chevron_right),
              onTap: ecran == null
                  ? null
                  : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ecran(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
