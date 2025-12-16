// lib/settings_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/app_localizations.dart';
import 'mock_providers.dart'; // استخدام الـ Mock Providers

// ------------------- ثوابت -------------------
const List<String> _bloodTypes = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'غير محدد'
];

// ***********************************************
// ************ SettingsScreen ************
// ***********************************************
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.settings),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(Icons.emergency), text: l.emergency),
              Tab(icon: const Icon(Icons.person), text: l.profileTab),
              Tab(icon: const Icon(Icons.analytics), text: l.statsUsage),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            EmergencyTab(),
            ProfileTab(),
            StatsTab(),
          ],
        ),
      ),
    );
  }
}

// ***********************************************
// ************ 1. EMERGENCY TAB *****************
// ***********************************************
class EmergencyTab extends StatelessWidget {
  const EmergencyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final prov = Provider.of<SettingsProvider>(context);

    return Directionality(
      textDirection: Localizations.localeOf(context).languageCode == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EmergencyContactsSection(l: l, prov: prov),
            const SizedBox(height: 30),
            MedicalInformationSection(l: l, prov: prov),
          ],
        ),
      ),
    );
  }
}

class EmergencyContactsSection extends StatelessWidget {
  final AppLocalizations l;
  final SettingsProvider prov;

  const EmergencyContactsSection({super.key, required this.l, required this.prov});

  void _showAddContactDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.addEmergencyContact),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: InputDecoration(labelText: l.fullName)),
            TextField(controller: phoneController, decoration: InputDecoration(labelText: l.phone), keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.cancel)),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && phoneController.text.isNotEmpty) {
                prov.addEmergencyContact(name: nameController.text, phone: phoneController.text); 
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.contactAddedSuccessfully)));
              }
            },
            child: Text(l.add, style: const TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  Future<void> _launchCaller(BuildContext context, String phoneNumber) async {
    final Uri url = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.cannotMakeCall)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = prov.emergencyContacts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.emergencyContacts, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
        const SizedBox(height: 8),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Column(
            children: [
              ...contacts.asMap().entries.map((entry) {
                final index = entry.key;
                final contact = entry.value;
                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person, color: Colors.red),
                      title: Text(contact['name'] ?? l.notProvided),
                      subtitle: Text(contact['phone'] ?? l.notProvided, style: const TextStyle(fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.call, color: Colors.green),
                            onPressed: () => _launchCaller(context, contact['phone']!),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.grey),
                            onPressed: () => prov.removeEmergencyContact(index),
                          ),
                        ],
                      ),
                    ),
                    if (index < contacts.length - 1) const Divider(indent: 15, endIndent: 15),
                  ],
                );
              }),
              if (contacts.length < 5)
                ListTile(
                  leading: const Icon(Icons.add, color: Colors.blue),
                  title: Text(l.addEmergencyContact, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  onTap: () => _showAddContactDialog(context),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class MedicalInformationSection extends StatelessWidget {
  final AppLocalizations l;
  final SettingsProvider prov;

  const MedicalInformationSection({super.key, required this.l, required this.prov});

  void _showAddMedicineDialog(BuildContext context) {
    final nameController = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.addMedicine),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: InputDecoration(labelText: l.medicineName)),
            TextField(controller: notesController, decoration: InputDecoration(labelText: l.notes), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.cancel)),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                prov.addMedicalContact(name: nameController.text, notes: notesController.text); 
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.medicineAddedSuccessfully)));
              }
            },
            child: Text(l.add, style: const TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final medicalItems = prov.medicalContacts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.medicalInformation, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
        const SizedBox(height: 8),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Column(
            children: [
              ...medicalItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.medical_services, color: Colors.deepOrange),
                      title: Text(item['name'] ?? l.notProvided),
                      subtitle: Text(item['notes'] ?? l.noNotes, style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.grey),
                        onPressed: () => prov.removeMedicalContact(index),
                      ),
                    ),
                    if (index < medicalItems.length - 1) const Divider(indent: 15, endIndent: 15),
                  ],
                );
              }),
              ListTile(
                leading: const Icon(Icons.add_box, color: Colors.blue),
                title: Text(l.addMedicine, style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                onTap: () => _showAddMedicineDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ***********************************************
// ************ 2. PROFILE TAB *******************
// ***********************************************
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    final isArabic = langProv.locale?.languageCode == 'ar';
    final l = AppLocalizations.of(context)!;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ProfileInformationSection(l: l),
            const SizedBox(height: 30),
            PrivacySecuritySection(l: l),
            const SizedBox(height: 30),
            GeneralSettingsSection(l: l),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30.0),
              child: Center(
                child: TextButton.icon(
                  onPressed: () {
                    Provider.of<SettingsProvider>(context, listen: false).signOut(); 
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: Text(l.logout, style: const TextStyle(color: Colors.red, fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------- ProfileInformationSection -------------------
class ProfileInformationSection extends StatelessWidget {
  final AppLocalizations l;
  const ProfileInformationSection({super.key, required this.l});

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<SettingsProvider>(context);
    final firstName = prov.name.split(' ').isNotEmpty ? prov.name.split(' ')[0] : l.welcomeBack; 
    final lastLoginText = prov.stats['lastRequestAt']?.toString() ?? l.notProvided;

    void showEditProfileDialog() {
      final nameController = TextEditingController(text: prov.name);
      final phoneController = TextEditingController(text: prov.phone ?? '');
      final birthDateController = TextEditingController(text: prov.birthDate ?? '');
      String selectedBloodType = prov.bloodType.isNotEmpty ? prov.bloodType : 'غير محدد';

      showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(l.editProfile),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: InputDecoration(labelText: l.fullName)),
                  TextField(controller: phoneController, decoration: InputDecoration(labelText: l.phone), keyboardType: TextInputType.phone),
                  ListTile(
                    title: Text(l.bloodType),
                    subtitle: Text(selectedBloodType),
                    trailing: const Icon(Icons.arrow_drop_down),
                    onTap: () async {
                      final newType = await showDialog<String>(
                        context: context,
                        builder: (context) => SimpleDialog(
                          title: Text(l.selectBloodType),
                          children: _bloodTypes.map((type) => SimpleDialogOption(
                            onPressed: () => Navigator.pop(context, type),
                            child: Text(type, style: TextStyle(fontWeight: selectedBloodType == type ? FontWeight.bold : FontWeight.normal)),
                          )).toList(),
                        ),
                      );
                      if (newType != null) {
                        setState(() { selectedBloodType = newType; });
                      }
                    },
                  ),
                  TextField(
                    controller: birthDateController,
                    readOnly: true,
                    decoration: InputDecoration(labelText: l.birthDate),
                    onTap: () async {
                      DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate: prov.birthDate != null ? DateTime.tryParse(prov.birthDate!) ?? DateTime.now() : DateTime.now(),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (pickedDate != null) {
                        setState(() { birthDateController.text = "${pickedDate.year}-${pickedDate.month.toString().padLeft(2,'0')}-${pickedDate.day.toString().padLeft(2,'0')}"; });
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.cancel)),
              TextButton(
                onPressed: () {
                  prov.updateProfile(
                    newName: nameController.text,
                    newPhone: phoneController.text,
                    newBloodType: selectedBloodType,
                    newBirthDate: birthDateController.text,
                  );
                  Navigator.of(ctx).pop();
                },
                child: Text(l.save),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text('${l.welcomeBack}, $firstName', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        ),
        Card(
          elevation: 5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 30,
                    backgroundImage: prov.photoURL.isNotEmpty ? FileImage(File(prov.photoURL)) : null,
                    child: prov.photoURL.isEmpty ? const Icon(Icons.person, size: 30) : null,
                  ),
                  title: Text(prov.name.isEmpty ? l.profileTab : prov.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(prov.currentUser?['email'] ?? l.notProvided),
                      Text('${l.memberSince} ${prov.currentUser?['metadata']['creationTime'] ?? DateTime.now()}'),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: showEditProfileDialog,
                  ),
                ),
                const SizedBox(height: 8),
                Text('${l.lastLogin}: $lastLoginText', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------- PrivacySecuritySection -------------------
class PrivacySecuritySection extends StatelessWidget {
  final AppLocalizations l;
  const PrivacySecuritySection({super.key, required this.l});

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<SettingsProvider>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(l.privacySecurity, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Column(
            children: [
              SwitchListTile(
                title: Text(l.toggleFingerprint),
                subtitle: Text(l.fingerprintSubtitle),
                value: prov.enableBiometrics,
                onChanged: prov.setEnableBiometrics,
              ),
              SwitchListTile(
                title: Text(l.shareDataTitle),
                subtitle: Text(l.shareDataSubtitle),
                value: prov.enableNotifications,
                onChanged: prov.setEnableNotifications,
              ),
              ListTile(
                title: Text(l.updatePassword),
                trailing: TextButton(onPressed: () {}, child: Text(l.change)),
              ),
              ListTile(
                title: Text(l.deleteAccount),
                trailing: TextButton(onPressed: () {}, child: Text(l.delete, style: const TextStyle(color: Colors.red))),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------- GeneralSettingsSection -------------------
class GeneralSettingsSection extends StatelessWidget {
  final AppLocalizations l;
  const GeneralSettingsSection({super.key, required this.l});

  @override
  Widget build(BuildContext context) {
    final langProv = Provider.of<LanguageProvider>(context);
    final prov = Provider.of<SettingsProvider>(context);
    final isArabic = langProv.locale?.languageCode == 'ar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Text(l.generalSettings, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Column(
            children: [
              ListTile(
                title: Text(l.language),
                subtitle: Text(isArabic ? l.arabic : l.english),
                onTap: () => langProv.toggleLanguage(),
              ),
              SwitchListTile(
                title: Text(l.toggleDarkMode),
                subtitle: Text(l.darkModeSubtitle),
                value: prov.isDarkMode,
                onChanged: (val) => prov.toggleTheme(),
              ),
              ListTile(
                title: Text(l.shareApp),
                trailing: TextButton(onPressed: () {}, child: Text(l.share)),
              ),
              ListTile(
                title: Text(l.rateApp),
                trailing: TextButton(onPressed: () {}, child: Text(l.rate)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ***********************************************
// ************ 3. STATS TAB *********************
// ***********************************************
class StatsTab extends StatelessWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<SettingsProvider>(context);
    final stats = prov.stats;

    final l = AppLocalizations.of(context)!;

    final totalRequests = stats['totalRequests']?.toString() ?? '0';
    final avgResponseSeconds = stats['avgResponseTime']?.toStringAsFixed(2) ?? '0';

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Card(
            child: ListTile(
              title: Text(l.totalRequests),
              trailing: Text(totalRequests),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              title: Text(l.avgResponseTime),
              trailing: Text(avgResponseSeconds),
            ),
          ),
        ],
      ),
    );
  }
}
