import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import '../providers/settings_provider.dart';

// ================= Emergency Tab =================
class EmergencyTab extends StatelessWidget {
  const EmergencyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final prov = Provider.of<SettingsProvider>(context);

    return Directionality(
      textDirection:
          Localizations.localeOf(context).languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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

// ================= Emergency Contacts =================
class EmergencyContactsSection extends StatelessWidget {
  final AppLocalizations l;
  final SettingsProvider prov;

  const EmergencyContactsSection({
    super.key,
    required this.l,
    required this.prov,
  });

  Future<void> _launchCaller(
    BuildContext context,
    String phoneNumber,
  ) async {
    final Uri url = Uri(scheme: 'tel', path: phoneNumber);

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.cannotMakeCall)),
      );
    }
  }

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
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: l.fullName),
            ),
            TextField(
              controller: phoneController,
              decoration: InputDecoration(labelText: l.phone),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty &&
                  phoneController.text.isNotEmpty) {
                prov.addEmergencyContact(
                  name: nameController.text,
                  phone: phoneController.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: Text(l.add),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contacts = prov.emergencyContacts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.emergencyContacts,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              ...contacts.asMap().entries.map((entry) {
                final index = entry.key;
                final contact = entry.value;

                return Column(
                  children: [
                    ListTile(
                      leading:
                          const Icon(Icons.person, color: Colors.red),
                      title: Text(contact['name'] ?? l.notProvided),
                      subtitle: Text(
                        contact['phone'] ?? l.notProvided,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.call,
                                color: Colors.green),
                            onPressed: () => _launchCaller(
                              context,
                              contact['phone']!,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete,
                                color: Colors.grey),
                            onPressed: () =>
                                prov.removeEmergencyContact(index),
                          ),
                        ],
                      ),
                    ),
                    if (index < contacts.length - 1)
                      const Divider(indent: 15, endIndent: 15),
                  ],
                );
              }),

              // زر إضافة جهة اتصال
              if (contacts.length < 5)
                ListTile(
                  leading:
                      const Icon(Icons.add, color: Colors.blue),
                  title: Text(
                    l.addEmergencyContact,
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () => _showAddContactDialog(context),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================= Medical Information =================
class MedicalInformationSection extends StatelessWidget {
  final AppLocalizations l;
  final SettingsProvider prov;

  const MedicalInformationSection({
    super.key,
    required this.l,
    required this.prov,
  });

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
            TextField(
              controller: nameController,
              decoration:
                  InputDecoration(labelText: l.medicineName),
            ),
            TextField(
              controller: notesController,
              decoration: InputDecoration(labelText: l.notes),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                prov.addMedicalContact(
                  name: nameController.text,
                  notes: notesController.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: Text(l.add),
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
        Text(
          l.medicalInformation,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.deepOrange,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              ...medicalItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;

                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.medical_services,
                        color: Colors.deepOrange,
                      ),
                      title: Text(item['name'] ?? l.notProvided),
                      subtitle: Text(
                        item['notes'] ?? l.noNotes,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete,
                            color: Colors.grey),
                        onPressed: () =>
                            prov.removeMedicalContact(index),
                      ),
                    ),
                    if (index < medicalItems.length - 1)
                      const Divider(indent: 15, endIndent: 15),
                  ],
                );
              }),
              ListTile(
                leading:
                    const Icon(Icons.add_box, color: Colors.blue),
                title: Text(
                  l.addMedicine,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () => _showAddMedicineDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
