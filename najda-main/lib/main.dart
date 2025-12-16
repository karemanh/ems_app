// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'settings_screen.dart'; // استيراد الـ Tabs الرئيسية
import 'mock_providers.dart'; // استيراد الـ Providers الوهمية

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: Consumer<LanguageProvider>(
        builder: (context, langProv, child) {
          // يتم جلب حالة الوضع الداكن من SettingsProvider
          final isDarkMode = Provider.of<SettingsProvider>(context).isDarkMode;

          return MaterialApp(
            title: 'Settings Example',
            debugShowCheckedModeBanner: false,
            
            // إعداد الثيم (الوضع الداكن/العادي)
            theme: isDarkMode ? ThemeData.dark() : ThemeData.light(),
            
            // إعدادات الترجمة (Localization)
            locale: langProv.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            
            // يجب تغيير هذه الصفحة إلى شاشتك الرئيسية الفعلية
            home: const SettingsScreen(),
          );
        },
      ),
    );
  }
}