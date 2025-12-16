// lib/role_selection_screen.dart
import 'package:flutter/material.dart';
import '../user_login_screen.dart';
import 'responder_login_screen.dart';

// شاشة دخول المسعف فقط

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  // --- دالة النافذة المنبثقة لجهة الاستجابة (مسعف فقط) ---
  void _showResponseUnitPopup(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر جهة الاستجابة',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Choose Response Unit',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              // --- زر المسعف فقط ---
              _buildUnitOption(
                context,
                icon: Icons.medical_services_outlined,
                title: 'مسعف',
                subtitle: 'Paramedic | الهلال الأحمر',
                color: Colors.red,
                onTap: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ResponderLoginScreen(),
                  ));
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // --- Helper Widget لزر الخيار ---
  Widget _buildUnitOption(BuildContext context,
      {required IconData icon,
      required String title,
      required String subtitle,
      required Color color,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(subtitle,
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, color: color, size: 18),
          ],
        ),
      ),
    );
  }

  // --- Helper Widget موحد للبطاقات ---
  Widget _buildRoleCard(BuildContext context,
      {required String title,
      required String titleEng,
      String? subtitle,
      required IconData icon,
      required Color iconColor,
      required Color buttonColor,
      required VoidCallback onButtonTap}) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Container(
        width: 320,
        height: 350,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: iconColor.withOpacity(0.1),
                      border: Border.all(color: iconColor, width: 2)),
                  child: Icon(icon, size: 44, color: iconColor),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
                Text(
                  titleEng,
                  style: TextStyle(
                      fontSize: 20,
                      color: buttonColor,
                      fontWeight: FontWeight.w600),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(subtitle,
                      style:
                          const TextStyle(fontSize: 14, color: Colors.grey)),
                ]
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onButtonTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'تسجيل الدخول',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color userColor = Color(0xFF1E63FF);
    const Color responderColor = Color(0xFFD90000);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield, color: responderColor, size: 50),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Najdah',
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: responderColor)),
                    const Text(' | نجدة',
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'اختر نوع الحساب / Choose Account Type',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 40),
                LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWide = constraints.maxWidth > 680;
                    if (isWide) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: _buildUserCard(context, userColor)),
                          const SizedBox(width: 20),
                          Flexible(
                              child: _buildResponderCard(context, responderColor)),
                        ],
                      );
                    } else {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildUserCard(context, userColor),
                          const SizedBox(height: 20),
                          _buildResponderCard(context, responderColor),
                        ],
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- دالة بناء بطاقة المستخدم ---
  Widget _buildUserCard(BuildContext context, Color color) {
    return _buildRoleCard(
      context,
      title: 'مستخدم',
      titleEng: 'User',
      icon: Icons.person_outline,
      iconColor: color,
      buttonColor: color,
      onButtonTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const UserLoginScreen()),
        );
      },
    );
  }

  // --- دالة بناء بطاقة جهة الاستجابة (مسعف فقط) ---
  Widget _buildResponderCard(BuildContext context, Color color) {
    return _buildRoleCard(
      context,
      title: 'جهات الاستجابة',
      titleEng: 'Response Units',
      subtitle: 'Paramedic | الهلال الأحمر',
      icon: Icons.shield_outlined,
      iconColor: color,
      buttonColor: color,
      onButtonTap: () {
        _showResponseUnitPopup(context);
      },
    );
  }
}
