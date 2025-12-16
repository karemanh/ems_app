// lib/providers/settings_provider.dart

import 'dart:io';
import 'package:flutter/material.dart';

class SettingsProvider extends ChangeNotifier {
  // =========================
  // إعدادات عامة
  // =========================
  bool enableBiometrics = false;
  bool enableNotifications = true;
  bool isDarkMode = false;
  String language = 'ar';

  // =========================
  // بيانات المستخدم
  // =========================
  String _photoURL = '';
  String _name = 'اسم المستخدم';
  String? _phone;
  String? _birthDate;
  String _bloodType = 'غير محدد';
  Map<String, dynamic> _stats = {
    'lastRequestAt': DateTime.now().toIso8601String(),
  };
  Map<String, dynamic>? _currentUser = {
    'email': 'user@example.com',
    'metadata': {'creationTime': DateTime.now()},
  };

  // =========================
  // Getters
  // =========================
  String get photoURL => _photoURL;
  String get name => _name;
  String? get phone => _phone;
  String? get birthDate => _birthDate;
  String get bloodType => _bloodType;
  Map<String, dynamic> get stats => _stats;
  Map<String, dynamic>? get currentUser => _currentUser;

  // =========================
  // دوال تعديل الإعدادات
  // =========================
  void setEnableBiometrics(bool value) {
    enableBiometrics = value;
    notifyListeners();
  }

  void setEnableNotifications(bool value) {
    enableNotifications = value;
    notifyListeners();
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    notifyListeners();
  }

  void toggleLanguage() {
    language = (language == 'ar') ? 'en' : 'ar';
    notifyListeners();
  }

  // =========================
  // تعديل الصورة
  // =========================
  void updatePhoto(File file) {
    _photoURL = file.path; // تخزين مسار الصورة
    notifyListeners();
  }

  // =========================
  // إدارة جهات الاتصال
  // =========================
  final List<Map<String, String>> _emergencyContacts = [];
  final List<Map<String, String>> _medicalContacts = [];

  List<Map<String, String>> get emergencyContacts => _emergencyContacts;
  List<Map<String, String>> get medicalContacts => _medicalContacts;

  Null get context => null;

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

  void addMedicalContact({required String name, required String notes}) {
    _medicalContacts.add({'name': name, 'notes': notes});
    notifyListeners();
  }

  void removeMedicalContact(int index) {
    if (index >= 0 && index < _medicalContacts.length) {
      _medicalContacts.removeAt(index);
      notifyListeners();
    }
  }

  // =========================
  // تحديث بيانات البروفايل
  // =========================
  void updateProfile({
    required String newName,
    required String newPhone,
    String? newBloodType,
    required String newBirthDate,
  }) {
    _name = newName;
    _phone = newPhone;
    _bloodType = newBloodType ?? 'غير محدد';
    _birthDate = newBirthDate;
    notifyListeners();
  }

  // =========================
  // تسجيل الخروج
  // =========================
  void signOut() {
    enableBiometrics = false;
    enableNotifications = true;
    isDarkMode = false;
    language = 'ar';
    _photoURL = '';
    _name = 'اسم المستخدم';
    _phone = null;
    _birthDate = null;
    _bloodType = 'غير محدد';
    _emergencyContacts.clear();
    _medicalContacts.clear();
    _stats = {'lastRequestAt': DateTime.now().toIso8601String()};
    _currentUser = null;
    notifyListeners();
    print("User signed out");
  }
}
