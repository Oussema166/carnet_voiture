import 'package:flutter/widgets.dart';

class AppStrings {
  AppStrings(this.locale);
  final Locale locale;

  static const fr = Locale('fr');
  static const ar = Locale('ar');

  static final Map<String, Map<String, String>> _values = {
    'vehicles': {'fr': 'Véhicules', 'ar': 'المركبات'},
    'quick_access': {'fr': 'Accès rapide', 'ar': 'الوصول السريع'},
    'missing_document': {'fr': 'Manquant', 'ar': 'مفقود'},
    'active_vehicle': {'fr': 'Véhicule actif', 'ar': 'المركبة النشطة'},
    'add_vehicle': {'fr': 'Ajouter un véhicule', 'ar': 'إضافة مركبة'},
    'edit': {'fr': 'Modifier', 'ar': 'تعديل'},
    'archive': {'fr': 'Archiver', 'ar': 'أرشفة'},
    'delete': {'fr': 'Supprimer', 'ar': 'حذف'},
    'mileage': {'fr': 'Kilométrage', 'ar': 'المسافة المقطوعة'},
    'documents': {'fr': 'Documents', 'ar': 'الوثائق'},
    'settings': {'fr': 'Paramètres', 'ar': 'الإعدادات'},
    'nickname': {'fr': 'Nom du véhicule', 'ar': 'اسم المركبة'},
    'plate': {'fr': 'Immatriculation', 'ar': 'رقم التسجيل'},
    'chassis': {'fr': 'Numéro de chassis', 'ar': 'رقم الهيكل'},
    'year': {'fr': 'Année', 'ar': 'السنة'},
    'fuel': {'fr': 'Carburant', 'ar': 'الوقود'},
    'horsepower': {'fr': 'Puissance fiscale', 'ar': 'القوة الجبائية'},
    'save': {'fr': 'Enregistrer', 'ar': 'حفظ'},
    'saving': {'fr': 'Enregistrement…', 'ar': 'جارٍ الحفظ…'},
    'add_document': {'fr': 'Ajouter un document', 'ar': 'إضافة وثيقة'},
    'pages': {'fr': 'pages', 'ar': 'صفحات'},
    'ocr_review_hint': {
      'fr': 'Texte détecté (à vérifier)',
      'ar': 'النص المكتشف (يرجى التحقق)',
    },
    'document_details': {'fr': 'Détails du document', 'ar': 'تفاصيل الوثيقة'},
    'document_information': {
      'fr': 'Informations du document',
      'ar': 'معلومات الوثيقة',
    },
    'no_extracted_data': {
      'fr': 'Aucune information reconnue.',
      'ar': 'لم يتم التعرف على معلومات.',
    },
    'invalid_vehicle': {
      'fr': 'Vérifiez les informations saisies puis réessayez.',
      'ar': 'تحقق من المعلومات المدخلة ثم حاول مرة أخرى.',
    },
    'remove_photo': {'fr': 'Retirer la photo', 'ar': 'إزالة الصورة'},
    'cancel': {'fr': 'Annuler', 'ar': 'إلغاء'},
    'manual_entry': {'fr': 'Saisie manuelle', 'ar': 'إدخال يدوي'},
    'scan_registration_title': {
      'fr': 'Ajouter depuis la carte grise',
      'ar': 'الإضافة من البطاقة الرمادية',
    },
    'scan_registration_hint': {
      'fr':
          'Scannez ou importez la carte grise : les informations reconnues seront préremplies et resteront modifiables.',
      'ar':
          'امسح البطاقة الرمادية أو استورد صورتها: ستُملأ المعلومات المكتشفة ويمكنك تعديلها.',
    },
    'scan_registration_action': {
      'fr': 'Scanner / importer la carte grise',
      'ar': 'مسح / استيراد البطاقة الرمادية',
    },
    'ocr_vehicle_review': {
      'fr':
          'Informations détectées. Vérifiez-les : la reconnaissance peut se tromper.',
      'ar': 'تم اكتشاف المعلومات. تحقق منها فقد تخطئ القراءة الآلية.',
    },
    'remove_document': {
      'fr': 'Retirer le document',
      'ar': 'إزالة الوثيقة',
    },
    'camera_scan': {'fr': 'Scanner le compteur', 'ar': 'مسح عداد المسافات'},
    'add_reading': {'fr': 'Ajouter un relevé', 'ar': 'إضافة قراءة'},
    'language': {'fr': 'Langue', 'ar': 'اللغة'},
    'theme': {'fr': 'Thème', 'ar': 'المظهر'},
    'notification_time': {
      'fr': 'Heure des notifications',
      'ar': 'وقت الإشعارات',
    },
    'pin_lock': {'fr': 'Verrouillage PIN', 'ar': 'قفل برمز PIN'},
    'empty_vehicles': {
      'fr': 'Aucun véhicule enregistré',
      'ar': 'لا توجد مركبات مسجلة',
    },
    'vin_status_prefilled': {
      'fr': 'Données préremplies depuis le VIN.',
      'ar': 'تمت تعبئة البيانات من رقم الهيكل.',
    },
    'vin_status_manual': {
      'fr':
          'VIN indisponible ou hors ligne : remplissez les champs manuellement.',
      'ar': 'رقم الهيكل غير متاح أو بلا اتصال: أكمل الحقول يدويًا.',
    },
    'odometer_frame': {
      'fr': 'Alignez les chiffres du compteur dans le cadre',
      'ar': 'حاذِ أرقام عداد المسافات داخل الإطار',
    },
    'required': {'fr': 'Champ obligatoire', 'ar': 'حقل مطلوب'},
    'photo': {'fr': 'Photo du véhicule', 'ar': 'صورة المركبة'},
    'delete_vehicle': {'fr': 'Supprimer le véhicule ?', 'ar': 'حذف المركبة؟'},
    'delete_vehicle_warning': {
      'fr':
          'Tous les relevés, documents, échéances, interventions, constats, alertes et dépenses liés seront supprimés définitivement.',
      'ar':
          'سيتم حذف جميع القراءات والوثائق والمواعيد والتدخلات والمحاضر والتنبيهات والمصاريف المرتبطة نهائيًا.',
    },
    'deleted': {'fr': 'Véhicule supprimé', 'ar': 'تم حذف المركبة'},
    'archived': {'fr': 'Archivé', 'ar': 'مؤرشفة'},
    'active': {'fr': 'Actif', 'ar': 'نشطة'},
    'activate': {'fr': 'Activer', 'ar': 'تفعيل'},
    'active_set': {
      'fr': 'Véhicule actif enregistré',
      'ar': 'تم تعيين المركبة النشطة',
    },
    'km_per_day': {'fr': 'km/j', 'ar': 'كم/يوم'},
    'pace_90_days': {
      'fr': 'Rythme moyen sur 90 jours',
      'ar': 'المعدل المتوسط خلال 90 يومًا',
    },
    'camera_denied': {
      'fr': 'Accès à la caméra refusé',
      'ar': 'تم رفض الوصول إلى الكاميرا',
    },
    'open_settings': {'fr': 'Ouvrir les réglages', 'ar': 'فتح الإعدادات'},
    'lower_mileage_title': {'fr': 'Kilométrage inférieur', 'ar': 'مسافة أقل'},
    'lower_mileage_warning': {
      'fr': 'Le nouveau relevé est inférieur au relevé précédent.',
      'ar': 'القراءة الجديدة أقل من القراءة السابقة.',
    },
    'confirm': {'fr': 'Confirmer', 'ar': 'تأكيد'},
    'reading_saved': {'fr': 'Relevé enregistré', 'ar': 'تم حفظ القراءة'},
    'delete_reading': {
      'fr': 'Supprimer ce relevé ?',
      'ar': 'حذف هذه القراءة؟',
    },
    'delete_reading_warning': {
      'fr':
          'Le kilométrage courant sera recalculé à partir du dernier relevé restant.',
      'ar': 'سيُعاد حساب المسافة الحالية من آخر قراءة متبقية.',
    },
    'reading_deleted': {
      'fr': 'Relevé supprimé.',
      'ar': 'تم حذف القراءة.',
    },
    'document': {'fr': 'Document', 'ar': 'وثيقة'},
    'title': {'fr': 'Titre', 'ar': 'العنوان'},
    'document_type': {'fr': 'Type de document', 'ar': 'نوع الوثيقة'},
    'expiration_optional': {'fr': 'Date d’expiration', 'ar': 'تاريخ الانتهاء'},
    'remove_expiration': {
      'fr': 'Retirer la date d’expiration',
      'ar': 'إزالة تاريخ الانتهاء',
    },
    'filter': {'fr': 'Filtrer', 'ar': 'تصفية'},
    'all': {'fr': 'Tous', 'ar': 'الكل'},
    'scan_document': {'fr': 'Scanner un document', 'ar': 'مسح وثيقة'},
    'empty_documents': {'fr': 'Aucun document', 'ar': 'لا توجد وثائق'},
    'delete_document': {'fr': 'Supprimer le document ?', 'ar': 'حذف الوثيقة؟'},
    'replace': {'fr': 'Remplacer', 'ar': 'استبدال'},
    'no_pages': {'fr': 'Aucune page', 'ar': 'لا توجد صفحات'},
    'missing_document_page': {
      'fr': 'Cette page est introuvable sur cet appareil.',
      'ar': 'هذه الصفحة غير موجودة على هذا الجهاز.',
    },
    'french': {'fr': 'Français', 'ar': 'الفرنسية'},
    'arabic': {'fr': 'العربية', 'ar': 'العربية'},
    'light': {'fr': 'Clair', 'ar': 'فاتح'},
    'dark': {'fr': 'Sombre', 'ar': 'داكن'},
    'system': {'fr': 'Système', 'ar': 'النظام'},
    'brand': {'fr': 'Marque', 'ar': 'العلامة التجارية'},
    'model': {'fr': 'Modèle', 'ar': 'الطراز'},
    'vehicle_photo': {'fr': 'Photo du véhicule', 'ar': 'صورة المركبة'},
    'take_photo': {'fr': 'Prendre une photo', 'ar': 'التقاط صورة'},
    'choose_gallery': {
      'fr': 'Choisir dans la galerie',
      'ar': 'اختيار من المعرض'
    },
    'odometer_action': {'fr': 'Compteur', 'ar': 'عداد المسافات'},
    'document_action': {'fr': 'Papiers', 'ar': 'الوثائق'},
    'switch_active': {
      'fr': 'Définir comme véhicule actif',
      'ar': 'تعيين كمركبة نشطة'
    },
    'add_first_vehicle': {
      'fr': 'Ajouter mon premier véhicule',
      'ar': 'إضافة مركبتي الأولى'
    },
    'empty_vehicle_hint': {
      'fr':
          'Enregistrez votre véhicule pour retrouver ici son compteur, ses papiers et ses échéances.',
      'ar': 'سجّل مركبتك للوصول إلى العداد والوثائق والمواعيد هنا.',
    },
    'load_error': {
      'fr': 'Impossible de charger les données.',
      'ar': 'تعذر تحميل البيانات.'
    },
    'vehicle_not_found': {
      'fr': 'Ce véhicule n’existe plus.',
      'ar': 'لم تعد هذه المركبة موجودة.',
    },
    'vehicle_files_cleanup_warning': {
      'fr':
          'Véhicule supprimé, mais certains fichiers locaux n’ont pas pu être effacés.',
      'ar': 'حُذفت المركبة، لكن تعذر حذف بعض الملفات المحلية.',
    },
    'file_cleanup_warning': {
      'fr':
          'Modifications enregistrées, mais certains anciens fichiers locaux n’ont pas pu être effacés.',
      'ar': 'تم حفظ التعديلات، لكن تعذر حذف بعض الملفات القديمة.',
    },
    'document_files_cleanup_warning': {
      'fr':
          'Modifications enregistrées, mais certains fichiers de document n’ont pas pu être effacés.',
      'ar': 'تم حفظ التعديلات، لكن تعذر حذف بعض ملفات الوثيقة.',
    },
    'retry': {'fr': 'Réessayer', 'ar': 'إعادة المحاولة'},
    'vin_invalid': {
      'fr':
          'Le numéro VIN doit contenir 17 caractères valides. Vous pouvez continuer sans décodage.',
      'ar':
          'يجب أن يتكون رقم VIN من 17 حرفًا صالحًا. يمكنك المتابعة دون فك الترميز.',
    },
    'duplicate_plate': {
      'fr': 'Cette immatriculation est déjà utilisée par un autre véhicule.',
      'ar': 'رقم التسجيل مستخدم بالفعل لمركبة أخرى.',
    },
    'save_error': {
      'fr': 'Enregistrement impossible. Réessayez.',
      'ar': 'تعذر الحفظ. حاول مرة أخرى.'
    },
    'settings_saved': {
      'fr': 'Paramètres enregistrés.',
      'ar': 'تم حفظ الإعدادات.',
    },
    'mileage_positive': {
      'fr': 'Entrez un kilométrage entier positif.',
      'ar': 'أدخل قراءة صحيحة موجبة.'
    },
    'no_ocr_candidates': {
      'fr':
          'Aucun kilométrage fiable détecté. Saisissez la valeur manuellement.',
      'ar': 'لم يتم اكتشاف قراءة موثوقة. أدخل القيمة يدويًا.',
    },
    'capture_hint': {
      'fr':
          'Cadrez uniquement les chiffres du compteur, sans reflet, puis prenez la photo.',
      'ar': 'ضع أرقام العداد داخل الإطار وتجنب الانعكاس ثم التقط الصورة.',
    },
    'scan_failed': {
      'fr':
          'La lecture automatique a échoué. Vous pouvez saisir les données manuellement.',
      'ar': 'تعذرت القراءة الآلية. يمكنك إدخال البيانات يدويًا.',
    },
    'capture_another_page': {
      'fr': 'Page capturée. Ajouter une autre page (verso ou page suivante) ?',
      'ar': 'تم التقاط الصفحة. هل تريد إضافة صفحة أخرى؟',
    },
    'add_page': {'fr': 'Ajouter une page', 'ar': 'إضافة صفحة'},
    'finish_scan': {'fr': 'Terminer le scan', 'ar': 'إنهاء المسح'},
    'ocr_unavailable': {
      'fr':
          'OCR indisponible pour le moment. Le document peut tout de même être enregistré.',
      'ar': 'ميزة OCR غير متاحة حاليًا. لا يزال بإمكانك حفظ الوثيقة.',
    },
    'replace_page': {'fr': 'Remplacer cette page', 'ar': 'استبدال هذه الصفحة'},
    'expired': {'fr': 'Expiré', 'ar': 'منتهي'},
    'expires_soon': {'fr': 'Expire bientôt', 'ar': 'ينتهي قريبًا'},
    'up_to_date': {'fr': 'À jour', 'ar': 'ساري'},
    'no_expiration': {'fr': 'Sans échéance', 'ar': 'دون تاريخ انتهاء'},
    'target_mileage': {
      'fr': 'Prochaine échéance kilométrique',
      'ar': 'موعد المسافة القادم'
    },
    'mileage_deadlines': {
      'fr': 'Échéances kilométriques enregistrées',
      'ar': 'مواعيد المسافة المسجلة',
    },
    'maintenance_deadline': {
      'fr': 'Entretien',
      'ar': 'الصيانة',
    },
    'no_mileage_deadlines': {
      'fr': 'Aucune échéance kilométrique enregistrée.',
      'ar': 'لا توجد مواعيد مسافة مسجلة.',
    },
    'threshold_reached': {
      'fr': 'Seuil atteint ou dépassé',
      'ar': 'تم بلوغ الحد أو تجاوزه',
    },
    'estimated_on': {
      'fr': 'estimé vers le',
      'ar': 'متوقع في',
    },
    'maintenance_type_assurance': {
      'fr': 'Assurance',
      'ar': 'التأمين',
    },
    'maintenance_type_vignette': {
      'fr': 'Vignette',
      'ar': 'الضريبة السنوية',
    },
    'maintenance_type_visite_technique': {
      'fr': 'Visite technique',
      'ar': 'الفحص الفني',
    },
    'maintenance_type_vidange': {
      'fr': 'Vidange',
      'ar': 'تغيير الزيت',
    },
    'maintenance_type_pneus': {
      'fr': 'Pneus',
      'ar': 'الإطارات',
    },
    'maintenance_type_freins': {
      'fr': 'Freins',
      'ar': 'الفرامل',
    },
    'maintenance_type_batterie': {
      'fr': 'Batterie',
      'ar': 'البطارية',
    },
    'maintenance_type_distribution': {
      'fr': 'Courroie de distribution',
      'ar': 'سير التوقيت',
    },
    'maintenance_type_autre': {
      'fr': 'Autre',
      'ar': 'أخرى',
    },
    'estimate_date': {'fr': 'Date estimée', 'ar': 'التاريخ المتوقع'},
    'insufficient_history': {
      'fr': 'Ajoutez au moins deux relevés datés pour calculer une estimation.',
      'ar': 'أضف قراءتين مؤرختين على الأقل لحساب التقدير.',
    },
    'choose_target': {
      'fr': 'Saisir un kilométrage cible',
      'ar': 'أدخل المسافة المستهدفة'
    },
    'document_scan_hint': {
      'fr':
          'Scannez une ou plusieurs pages. Le texte et la date détectés restent modifiables avant l’enregistrement.',
      'ar': 'امسح صفحة أو عدة صفحات. يمكنك تعديل النص والتاريخ قبل الحفظ.',
    },
    'processing_scan': {
      'fr': 'Traitement des pages…',
      'ar': 'جارٍ معالجة الصفحات…'
    },
    'no_active_vehicle_for_docs': {
      'fr': 'Ajoutez un véhicule pour classer ses papiers.',
      'ar': 'أضف مركبة لحفظ وثائقها.',
    },
    'app_title': {'fr': 'Carnet de la voiture', 'ar': 'دفتر السيارة'},
    'maintenance': {'fr': 'Entretien', 'ar': 'الصيانة'},
    'accident_report': {'fr': 'Constat amiable', 'ar': 'محضر الحادث'},
    'assistance': {'fr': 'SOS et assistance', 'ar': 'النجدة والمساعدة'},
    'budget': {'fr': 'Budget et dépenses', 'ar': 'الميزانية والمصاريف'},
    'coming_soon': {'fr': 'à venir', 'ar': 'قريبًا'},
    'vehicle_module_description': {
      'fr': 'Véhicules · Compteur OCR · Papiers · VIN',
      'ar': 'المركبات · قراءة العداد · الوثائق · VIN',
    },
    'restore_vehicle': {'fr': 'Restaurer le véhicule', 'ar': 'استعادة المركبة'},
    'fuel_essence': {'fr': 'Essence', 'ar': 'بنزين'},
    'fuel_diesel': {'fr': 'Diesel', 'ar': 'ديزل'},
    'fuel_gpl': {'fr': 'GPL', 'ar': 'غاز البترول المسال'},
    'fuel_hybride': {'fr': 'Hybride', 'ar': 'هجين'},
    'fuel_electrique': {'fr': 'Électrique', 'ar': 'كهربائي'},
    'doc_carte_grise': {'fr': 'Carte grise', 'ar': 'البطاقة الرمادية'},
    'doc_assurance': {'fr': 'Assurance', 'ar': 'التأمين'},
    'doc_vignette': {'fr': 'Vignette', 'ar': 'الضريبة السنوية'},
    'doc_visite_technique': {
      'fr': 'Visite technique',
      'ar': 'الفحص الفني',
    },
    'doc_permis': {'fr': 'Permis', 'ar': 'رخصة القيادة'},
    'doc_facture': {'fr': 'Facture', 'ar': 'فاتورة'},
    'doc_autre': {'fr': 'Autre', 'ar': 'أخرى'},
    'ocr_detected': {
      'fr': 'Informations détectées (à vérifier)',
      'ar': 'المعلومات المكتشفة (يرجى التحقق)',
    },
    'policy_number': {'fr': 'N° de police', 'ar': 'رقم الوثيقة'},
    'insurer': {'fr': 'Assureur', 'ar': 'شركة التأمين'},
    'target_must_exceed_current': {
      'fr': 'La cible doit être supérieure au kilométrage actuel.',
      'ar': 'يجب أن تكون المسافة المستهدفة أكبر من القراءة الحالية.',
    },
    'vin_length_error': {
      'fr': 'Un VIN comporte 17 caractères.',
      'ar': 'يتكون رقم VIN من 17 حرفًا.',
    },
    'mileage_edit_hint': {
      'fr':
          'Pour conserver l’historique, ajoutez un relevé depuis l’écran Compteur.',
      'ar': 'للحفاظ على السجل، أضف قراءة من شاشة العداد.',
    },
    'photo_error': {
      'fr': 'Impossible de charger cette photo. Choisissez-en une autre.',
      'ar': 'تعذر تحميل هذه الصورة. اختر صورة أخرى.',
    },
  };

  String t(String key) =>
      _values[key]?[locale.languageCode] ?? _values[key]?['fr'] ?? key;

  static AppStrings of(BuildContext context) {
    final inherited =
        context.dependOnInheritedWidgetOfExactType<_AppStringsScope>();
    return inherited?.strings ?? AppStrings(AppStrings.fr);
  }

  static Widget scope({required Locale locale, required Widget child}) =>
      _AppStringsScope(locale: locale, child: child);
}

class _AppStringsScope extends InheritedWidget {
  const _AppStringsScope({required this.locale, required super.child});

  final Locale locale;

  AppStrings get strings => AppStrings(locale);

  @override
  bool updateShouldNotify(_AppStringsScope oldWidget) =>
      oldWidget.locale != locale;
}
