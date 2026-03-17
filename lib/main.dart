import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/downloaded_status.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(DownloadedStatusAdapter());
  await Hive.openBox<DownloadedStatus>('downloaded_statuses');
  await Hive.openBox('settings');

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0A0E1A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('isDarkMode') ?? true;

  runApp(WhatsAppToolsApp(isDark: isDark));
}

class WhatsAppToolsApp extends StatefulWidget {
  final bool isDark;
  const WhatsAppToolsApp({super.key, required this.isDark});

  static _WhatsAppToolsAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_WhatsAppToolsAppState>();

  @override
  State<WhatsAppToolsApp> createState() => _WhatsAppToolsAppState();
}

class _WhatsAppToolsAppState extends State<WhatsAppToolsApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.isDark;
  }

  void toggleTheme() {
    setState(() {
      _isDark = !_isDark;
    });
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool('isDarkMode', _isDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WA Tools Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}
