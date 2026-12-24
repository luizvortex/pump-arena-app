import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cores do app: tinta quase preta, branco e um só destaque, o gelo dos
/// portais. O fogo é reservado ao esforço: contador, combo e dano.
abstract final class AppColors {
  static const ink = Color(0xFF07090F);
  static const surface = Color(0xFF10141F);
  static const raised = Color(0xFF192030);
  static const line = Color(0xFF2A3347);

  /// Fundo do que está escolhido: aba do menu e parte da tela.
  static const chosen = Color(0xFF24476A);

  static const text = Color(0xFFF5F7FC);
  static const muted = Color(0xFFA9B2C6);

  static const ice = Color(0xFF3FD8FF);
  static const fire = Color(0xFFFF6A1A);
  static const gold = Color(0xFFFFD54A);
  static const good = Color(0xFF6BE58E);
  static const danger = Color(0xFFFF5A4E);

  /// Só para separar os modos da ranqueada, ao lado do gelo.
  static const violet = Color(0xFFB48CFF);
  static const jade = Color(0xFF35E0A1);
}

abstract final class AppTheme {
  static ThemeData get darkTheme {
    final button = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final action = GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold);
    OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

    return ThemeData(
      brightness: Brightness.dark,
      // Para os textos que os componentes prontos escolhem sozinhos.
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: AppColors.ink,
      primaryColor: AppColors.ice,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.ice,
        onPrimary: AppColors.ink,
        secondary: AppColors.ice,
        onSecondary: AppColors.ink,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        error: AppColors.danger,
        outline: AppColors.line,
      ),
      textTheme: TextTheme(
        // Título de quadrinho: condensado, pesado e inclinado.
        displayLarge: GoogleFonts.barlowCondensed(
          fontSize: 44,
          height: 1.05,
          fontWeight: FontWeight.w800,
          fontStyle: FontStyle.italic,
          color: AppColors.text,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.bold,
          color: AppColors.text,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          height: 1.45,
          color: AppColors.muted,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.text,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.text,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.line, width: 1.5),
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.text,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surface,
        dialBackgroundColor: AppColors.raised,
        hourMinuteColor: AppColors.raised,
        hourMinuteTextColor: AppColors.text,
        dialTextColor: AppColors.text,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.line),
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 15,
          color: AppColors.text,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ice,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.raised,
          disabledForegroundColor: const Color(0xFF7C869C),
          minimumSize: const Size(double.infinity, 56),
          shape: button,
          elevation: 0,
          textStyle: action,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(double.infinity, 56),
          side: const BorderSide(color: AppColors.line, width: 1.5),
          shape: button,
          textStyle: action,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(48, 48),
          textStyle: action,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: field(AppColors.line, 1.5),
        enabledBorder: field(AppColors.line, 1.5),
        focusedBorder: field(AppColors.ice, 2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        hintStyle: GoogleFonts.inter(color: const Color(0xFF7C869C)),
        labelStyle: GoogleFonts.inter(color: AppColors.muted),
      ),
    );
  }
}
