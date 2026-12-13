import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:carnet_voiture/main.dart';

import '../../../core/localization/app_strings.dart';
import '../data/parametres_repository.dart';
import '../logic/enums.dart';
import '../models/parametres.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onChanged});
  final ValueChanged<ParametresVehicule>? onChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _repository = ParametresRepository();
  ParametresVehicule _settings = const ParametresVehicule();
  final _pin = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await _repository.charger();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _pin.text = settings.verrouillagePin ?? '';
      _loaded = true;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final pin = _pin.text.trim();
    final settings = ParametresVehicule(
      langue: _settings.langue,
      theme: _settings.theme,
      heureNotifications: _settings.heureNotifications,
      verrouillagePin: pin.isEmpty ? null : pin,
      vehiculeActifId: _settings.vehiculeActifId,
      versionSchema: _settings.versionSchema,
    );
    setState(() => _saving = true);
    try {
      await _repository.enregistrer(settings);
      if (!mounted) return;
      widget.onChanged?.call(settings);
      CarnetApp.appKey.currentState?.applySettings(settings);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).t('settings_saved'))),
      );
    } on DatabaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).t('save_error'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickNotificationTime() async {
    final parts = _settings.heureNotifications.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(
      () => _settings = ParametresVehicule(
        langue: _settings.langue,
        theme: _settings.theme,
        heureNotifications: value,
        verrouillagePin: _settings.verrouillagePin,
        vehiculeActifId: _settings.vehiculeActifId,
        versionSchema: _settings.versionSchema,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(strings.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<AppLanguage>(
            value: _settings.langue,
            decoration: InputDecoration(labelText: strings.t('language')),
            items: [
              DropdownMenuItem(
                value: AppLanguage.fr,
                child: Text(strings.t('french')),
              ),
              DropdownMenuItem(
                value: AppLanguage.ar,
                child: Text(strings.t('arabic')),
              ),
            ],
            onChanged: (value) => setState(
              () => _settings = ParametresVehicule(
                langue: value ?? _settings.langue,
                theme: _settings.theme,
                heureNotifications: _settings.heureNotifications,
                verrouillagePin: _settings.verrouillagePin,
                vehiculeActifId: _settings.vehiculeActifId,
                versionSchema: _settings.versionSchema,
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AppTheme>(
            value: _settings.theme,
            decoration: InputDecoration(labelText: strings.t('theme')),
            items: [
              DropdownMenuItem(
                value: AppTheme.light,
                child: Text(strings.t('light')),
              ),
              DropdownMenuItem(
                value: AppTheme.dark,
                child: Text(strings.t('dark')),
              ),
              DropdownMenuItem(
                value: AppTheme.system,
                child: Text(strings.t('system')),
              ),
            ],
            onChanged: (value) => setState(
              () => _settings = ParametresVehicule(
                langue: _settings.langue,
                theme: value ?? _settings.theme,
                heureNotifications: _settings.heureNotifications,
                verrouillagePin: _settings.verrouillagePin,
                vehiculeActifId: _settings.vehiculeActifId,
                versionSchema: _settings.versionSchema,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: strings.t('pin_lock')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickNotificationTime,
            icon: const Icon(Icons.notifications_outlined),
            label: Text(
              '${strings.t('notification_time')} · ${_settings.heureNotifications}',
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(strings.t('save')),
          ),
        ],
      ),
    );
  }
}
