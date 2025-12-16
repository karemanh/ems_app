// lib/widgets/profile_tab.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:najdahapp/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/language_provider.dart';
import 'package:najdahapp/generated/app_localizations.dart';

const List<String> _bloodTypes = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'غير محدد'
];

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final isLoading = false;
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
                    Provider.of<SettingsProvider>(context, listen: false)
                        .signOut();
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: Text(l.logout,
                      style: const TextStyle(color: Colors.red, fontSize: 16)),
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
    final lastLoginText = prov.stats['lastRequestAt'] ?? DateTime.now().toIso8601String();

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
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: l.fullName),
                  ),
                  TextField(
                    controller: phoneController,
                    decoration: InputDecoration(labelText: l.phone),
                    keyboardType: TextInputType.phone,
                  ),
                  ListTile(
                    title: Text(l.bloodType),
                    subtitle: Text(selectedBloodType),
                    trailing: const Icon(Icons.arrow_drop_down),
                    onTap: () async {
                      final newType = await showDialog<String>(
                        context: context,
                        builder: (context) => SimpleDialog(
                          title: Text(l.selectBloodType),
                          children: _bloodTypes
                              .map((type) => SimpleDialogOption(
                                    onPressed: () => Navigator.pop(context, type),
                                    child: Text(type,
                                        style: TextStyle(
                                            fontWeight: selectedBloodType == type
                                                ? FontWeight.bold
                                                : FontWeight.normal)),
                                  ))
                              .toList(),
                        ),
                      );
                      if (newType != null) {
                        setState(() {
                          selectedBloodType = newType;
                        });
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
                        initialDate: prov.birthDate != null
                            ? DateTime.tryParse(prov.birthDate!) ?? DateTime.now()
                            : DateTime.now(),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (pickedDate != null) {
                        setState(() {
                          birthDateController.text =
                              "${pickedDate.year}-${pickedDate.month.toString().padLeft(2,'0')}-${pickedDate.day.toString().padLeft(2,'0')}";
                        });
                      }
                    },
                  ),
                  ElevatedButton(
                    onPressed: () {},
                    child: Text(l.changePhoto),
                  )
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l.cancel)),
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
                  child: Text(l.save)),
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
          child: Text('${l.welcomeBack}, $firstName',
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
        ),
        Card(
          elevation: 5,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 30,
                    backgroundImage: prov.photoURL.isNotEmpty
                        ? FileImage(File(prov.photoURL))
                        : null,
                    child: prov.photoURL.isEmpty
                        ? const Icon(Icons.person, size: 30)
                        : null,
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
                Text('${l.lastLogin}: $lastLoginText',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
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
          child: Text(l.privacySecurity,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                trailing: TextButton(
                    onPressed: () {},
                    child: Text(l.delete, style: const TextStyle(color: Colors.red))),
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
          child: Text(l.generalSettings,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
