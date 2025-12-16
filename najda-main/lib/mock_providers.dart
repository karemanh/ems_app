// mock_providers.dart

import 'package:flutter/material.dart';

// --------------- LanguageProvider Mock ---------------
class LanguageProvider with ChangeNotifier {
  Locale? _locale = const Locale('ar'); // البدء باللغة العربية

  Locale? get locale => _locale;

  void toggleLanguage() {
    _locale = _locale?.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
    notifyListeners();
  }
}

// --------------- SettingsProvider Mock ---------------
class SettingsProvider with ChangeNotifier {
  // 1. Emergency Tab Data
  List<Map<String, String>> _emergencyContacts = [
    {'name': 'الأخ الأكبر', 'phone': '0551234567'},
    {'name': 'صديق مقرب', 'phone': '0509876543'},
  ];

  List<Map<String, String>> _medicalContacts = [
    {'name': 'السكري', 'notes': 'أنسولين يومياً'},
    {'name': 'حساسية القمح', 'notes': 'تجنب الجلوتين'},
  ];

  // 2. Profile Tab Data
  String _name = 'أحمد محمد';
  String? _phone = '0501122334';
  String? _birthDate = '1990-01-01';
  String _bloodType = 'O+';
  String _photoURL = ''; // مسار صورة وهمي
  Map<String, dynamic>? _currentUser = {
    'email': 'ahmad@example.com',
    'metadata': {'creationTime': '2023-10-26'},
  };
  
  bool _enableBiometrics = true;
  bool _enableNotifications = false;
  bool _isDarkMode = false;

  // 3. Stats Tab Data
  Map<String, dynamic> _stats = {
    'totalRequests': 45,
    'avgResponseSeconds': 1.5,
    'lastRequestAt': '2025-12-15 11:00:00',
  };

  // Getters
  List<Map<String, String>> get emergencyContacts => _emergencyContacts;
  List<Map<String, String>> get medicalContacts => _medicalContacts;
  String get name => _name;
  String? get phone => _phone;
  String? get birthDate => _birthDate;
  String get bloodType => _bloodType;
  String get photoURL => _photoURL;
  Map<String, dynamic>? get currentUser => _currentUser;
  bool get enableBiometrics => _enableBiometrics;
  bool get enableNotifications => _enableNotifications;
  bool get isDarkMode => _isDarkMode;
  Map<String, dynamic> get stats => _stats;

  // Methods (Implementations)

  // Emergency
  void addEmergencyContact({required String name, required String phone}) {
    _emergencyContacts.add({'name': name, 'phone': phone});
    notifyListeners();
  }

  void removeEmergencyContact(int index) {
    if (index >= 0 && index < _emergencyContacts.length) {
      _emergencyContacts.removeAt(index);
      notifyListeners();
    }
  }

  void addMedicalContact({required String name, String? notes}) {
    _medicalContacts.add({'name': name, 'notes': notes ?? ''});
    notifyListeners();
  }

  void removeMedicalContact(int index) {
    if (index >= 0 && index < _medicalContacts.length) {
      _medicalContacts.removeAt(index);
      notifyListeners();
    }
  }

  // Profile
  void updateProfile({
    required String newName,
    String? newPhone,
    String? newBloodType,
    String? newBirthDate,
  }) {
    _name = newName;
    _phone = newPhone;
    _bloodType = newBloodType ?? _bloodType;
    _birthDate = newBirthDate;
    notifyListeners();
  }

  void signOut() {
    // منطق تسجيل الخروج الوهمي
    print('User Signed Out!');
    // قد تحتاج لإعادة توجيه المستخدم لصفحة الدخول هنا
  }

  void setEnableBiometrics(bool value) {
    _enableBiometrics = value;
    notifyListeners();
  }

  void setEnableNotifications(bool value) {
    _enableNotifications = value;
    notifyListeners();
  }

  // General Settings
  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }
}