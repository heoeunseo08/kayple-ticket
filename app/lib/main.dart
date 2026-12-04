import 'package:flutter/material.dart';
import 'theme.dart';
import 'services/session.dart';
import 'views/home_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Session.instance.load();
  runApp(const TicketApp());
}

class TicketApp extends StatelessWidget {
  const TicketApp({super.key});
  @override
  Widget build(BuildContext context) {
    const primary = AppColors.accent;
    return MaterialApp(
      title: '티켓 예약',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primary, primary: primary, surface: AppColors.base, onSurface: AppColors.text),
        scaffoldBackgroundColor: AppColors.base,
        appBarTheme: const AppBarTheme(backgroundColor: AppColors.base, surfaceTintColor: AppColors.base, foregroundColor: AppColors.text, centerTitle: true),
        chipTheme: ChipThemeData(
          shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
          backgroundColor: AppColors.surface,
          selectedColor: AppColors.text,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text),
          secondaryLabelStyle: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
          showCheckmark: false,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.text,
            side: const BorderSide(color: AppColors.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
