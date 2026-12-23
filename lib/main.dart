import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme/app_theme.dart';
import 'features/home/presentation/pages/home_page.dart';

void main() {
  // As fontes vão dentro do app: ele precisa funcionar sem internet.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const PumpArenaApp());
}

class PumpArenaApp extends StatelessWidget {
  const PumpArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pump Arena',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      // O login entra no Sprint 3; até lá o app abre direto no treino.
      home: const HomePage(),
    );
  }
}
