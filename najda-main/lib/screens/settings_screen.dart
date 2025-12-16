// lib/settings_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/app_localizations.dart';
import 'mock_providers.dart'; // استخدام الـ Mock Providers

// ***********************************************
// ************ SettingsScreen (الويجت الرئيسية) ************
// ***********************************************

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!; // ⚡ null-safety fixed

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
        body: TabBarView(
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

// ------------------- الثوابت -------------------
const List<String> _bloodTypes = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'غير محدد'
];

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

// ------------------- EmergencyContactsSection -------------------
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

// ------------------- MedicalInformationSection -------------------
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
    // هنا ضع منطق الـ profile info
    return Container(child: Text(l.profileTab));
  }
}

// ------------------- PrivacySecuritySection -------------------
class PrivacySecuritySection extends StatelessWidget {
  final AppLocalizations l;
  const PrivacySecuritySection({super.key, required this.l});

  @override
  Widget build(BuildContext context) {
    // هنا ضع منطق الخصوصية والأمان
    return Container(child: Text(l.privacySecurity));
  }
}

// ------------------- GeneralSettingsSection -------------------
class GeneralSettingsSection extends StatelessWidget {
  final AppLocalizations l;
  const GeneralSettingsSection({super.key, required this.l});

  @override
  Widget build(BuildContext context) {
    // هنا ضع منطق الإعدادات العامة
    return Container(child: Text(l.generalSettings));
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
    final avgResponseSeconds = stats['avgResponseSeconds']?.toString() ?? '0';
    final lastRequestAt = stats['lastRequestAt']?.toString() ?? l.notProvided;

    return Directionality(
      textDirection: Localizations.localeOf(context).languageCode == 'ar'
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.statsUsage,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.deepOrange,
              ),
            ),
            const SizedBox(height: 15),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.generalPerformance,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Divider(),
                    _buildStatRow(l.totalRequests, totalRequests, Icons.sos),
                    _buildStatRow(l.avgResponseTime, '$avgResponseSeconds ${l.seconds}', Icons.timer),
                    _buildStatRow(l.lastRequest, lastRequestAt, Icons.schedule),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String title, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 16, color: Colors.black87)),
          ),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
