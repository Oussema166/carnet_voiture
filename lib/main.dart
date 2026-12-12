import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/localization/app_strings.dart';
import 'features/vehicules/data/parametres_repository.dart';
import 'features/vehicules/logic/enums.dart';
import 'features/vehicules/models/parametres.dart';
import 'features/vehicules/screens/vehicles_screen.dart';
import 'features/vehicules/screens/documents_entry_screen.dart';
import 'features/entretien/screens/echeances_screen.dart';

void main() {
  runApp(CarnetApp(key: CarnetApp.appKey));
}

class CarnetApp extends StatefulWidget {
  const CarnetApp({super.key, this.loadSettings});
  static final appKey = GlobalKey<CarnetAppState>();

  final Future<ParametresVehicule> Function()? loadSettings;

  @override
  State<CarnetApp> createState() => CarnetAppState();
}

class CarnetAppState extends State<CarnetApp> {
  Locale _locale = AppStrings.fr;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings =
        await (widget.loadSettings?.call() ?? ParametresRepository().charger());
    if (!mounted) return;
    setState(() {
      _locale =
          settings.langue == AppLanguage.ar ? AppStrings.ar : AppStrings.fr;
      _themeMode = settings.theme == AppTheme.dark
          ? ThemeMode.dark
          : settings.theme == AppTheme.light
              ? ThemeMode.light
              : ThemeMode.system;
    });
  }

  void applySettings(ParametresVehicule? settings) {
    if (settings == null) return;
    setState(() {
      _locale =
          settings.langue == AppLanguage.ar ? AppStrings.ar : AppStrings.fr;
      _themeMode = settings.theme == AppTheme.dark
          ? ThemeMode.dark
          : settings.theme == AppTheme.light
              ? ThemeMode.light
              : ThemeMode.system;
    });
  }

  @override
  Widget build(BuildContext context) {
    final direction =
        _locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: direction,
      child: AppStrings.scope(
        locale: _locale,
        child: MaterialApp(
          title: 'Carnet de la voiture',
          debugShowCheckedModeBanner: false,
          locale: _locale,
          supportedLocales: const [Locale('fr'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: _themeMode,
          theme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
            brightness: Brightness.light,
          ),
          darkTheme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
            brightness: Brightness.dark,
          ),
          home: const AccueilTemporaire(),
        ),
      ),
    );
  }
}

/// Accueil TEMPORAIRE pour lancer chaque module pendant le développement.
/// Il sera remplacé par la navigation de Maram (semaine 1 / intégration).
///
/// Pour brancher votre module : remplacez `null` par l'écran de votre module.
class AccueilTemporaire extends StatelessWidget {
  const AccueilTemporaire({super.key});

  static final List<(String, String, IconData, Widget Function()?)> modules = [
    (
      'vehicles',
      'Maram',
      Icons.directions_car_outlined,
      () => const VehiclesScreen(),
    ),
    (
      'maintenance',
      'Oussema',
      Icons.build_outlined,
      () => const EcheancesScreen(),
    ),
    ('accident_report', 'Adem', Icons.assignment_outlined, null),
    ('assistance', 'Sinda', Icons.sos_outlined, null),
    ('budget', 'Arwa', Icons.account_balance_wallet_outlined, null),
    (
      'documents',
      'Ahmed',
      Icons.folder_outlined,
      () => const DocumentsEntryScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.t('app_title'))),
      body: ListView(
        children: [
          for (final (titre, auteur, icone, ecran) in modules)
            ListTile(
              leading: Icon(icone),
              title: Text(strings.t(titre)),
              subtitle: Text(
                ecran == null
                    ? '$auteur · ${strings.t('coming_soon')}'
                    : titre == 'vehicles'
                        ? strings.t('vehicle_module_description')
                        : auteur,
              ),
              enabled: ecran != null,
              trailing: const Icon(Icons.chevron_right),
              onTap: ecran == null
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ecran()),
                      ),
            ),
        ],
      ),
    );
  }
}
