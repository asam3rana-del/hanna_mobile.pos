import 'package:flutter/material.dart';

import 'db.dart';
import 'screens/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDb.initFactory();
  await AppSettings.load();
  runApp(const HannaMobileApp());
}

const kNavy = Color(0xFF0D3B66);
const kGold = Color(0xFFC9A227);

class HannaMobileApp extends StatelessWidget {
  const HannaMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hanna Mobile POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kNavy, secondary: kGold),
        appBarTheme: const AppBarTheme(
          backgroundColor: kNavy,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
