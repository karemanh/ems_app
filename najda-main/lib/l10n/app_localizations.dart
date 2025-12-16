// lib/l10n/app_localizations.dart

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  // Strings you provided
  String get emergencyContacts;
  String get addEmergencyContact;
  String get contactAddedSuccessfully;
  String get add;
  String get medicalInformation;
  String get addMedicine;
  String get medicineName;
  String get notes;
  String get medicineAddedSuccessfully;
  String get noNotes;
  String get changePhoto;
  String get lastRequest;
  String get avgResponseTime;
  String get totalRequests;
  String get generalPerformance;
  String get statsUsage;

  // ********** REQUIRED ADDITIONS **********
  String get cancel;
  String get fullName;
  String get phone;
  String get cannotMakeCall;
  String get notProvided;
  String get welcomeBack;
  String get lastLogin;
  String get editProfile;
  String get bloodType;
  String get selectBloodType;
  String get birthDate;
  String get save;
  String get profileTab;
  String get memberSince;
  String get privacySecurity;
  String get toggleFingerprint;
  String get fingerprintSubtitle;
  String get shareDataTitle;
  String get shareDataSubtitle;
  String get updatePassword;
  String get change;
  String get deleteAccount;
  String get delete;
  String get generalSettings;
  String get language;
  String get toggleDarkMode;
  String get darkModeSubtitle;
  String get shareApp;
  String get share;
  String get rateApp;
  String get rate;
  String get logout;
  String get arabic;
  String get english;
  String get seconds;
  // Tabs
  String get settings;
  String get emergency;
  // ****************************************

}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}