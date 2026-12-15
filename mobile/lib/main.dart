import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi locale data Bahasa Indonesia untuk intl (DateFormat)
  await initializeDateFormatting('id_ID', null);
  await initializeDateFormatting('id', null);

  // Muat font sebelum app tampil, supaya teks di splash tidak berganti font
  await GoogleFonts.pendingFonts([
    GoogleFonts.fredoka(fontWeight: FontWeight.w500),
    GoogleFonts.fredoka(fontWeight: FontWeight.w600),
    GoogleFonts.poppins(fontWeight: FontWeight.w300),
    GoogleFonts.poppins(fontWeight: FontWeight.w400),
    GoogleFonts.poppins(fontWeight: FontWeight.w500),
    GoogleFonts.poppins(fontWeight: FontWeight.w600),
    GoogleFonts.poppins(fontWeight: FontWeight.w700),
  ]);

  // Kunci orientasi ke Portrait untuk kenyamanan pemindaian wajah
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar transparan dengan ikon gelap
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    const ProviderScope(
      child: SkinlyApp(),
    ),
  );
}

class SkinlyApp extends StatefulWidget {
  const SkinlyApp({super.key});

  @override
  State<SkinlyApp> createState() => _SkinlyAppState();
}

class _SkinlyAppState extends State<SkinlyApp> {
  late final _router = buildRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Skinly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}