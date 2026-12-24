import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme/app_theme.dart';
import 'features/dungeon/domain/dungeon.dart';
import 'features/dungeon/presentation/pages/dungeon_opening_page.dart';
import 'features/face/data/device_face_camera.dart';
import 'features/face/domain/face_camera.dart';
import 'features/food/data/device_food_camera.dart';
import 'features/food/domain/food_camera.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/hunter/data/hunter_store.dart';
import 'features/hunter/domain/hunter.dart';
import 'features/onboarding/presentation/pages/onboarding_page.dart';
import 'features/reminders/data/device_reminders.dart';
import 'features/reminders/domain/reminder_scheduler.dart';

void main() {
  // As fontes vão dentro do app: ele precisa funcionar sem internet.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'AIY food_V1 (Google)',
    ], await rootBundle.loadString('assets/food/LICENSE.txt'));
  });
  runApp(const PumpArenaApp());
}

class PumpArenaApp extends StatefulWidget {
  const PumpArenaApp({
    super.key,
    this.openFaceCamera = DeviceFaceCamera.new,
    this.openFoodCamera = DeviceFoodCamera.new,
    this.reminders,
    this.random,
  });

  final FaceCamera Function() openFaceCamera;
  final FoodCamera Function() openFoodCamera;

  /// Nulo para usar os avisos do aparelho.
  final ReminderScheduler? reminders;
  final Random? random;

  @override
  State<PumpArenaApp> createState() => _PumpArenaAppState();
}

class _PumpArenaAppState extends State<PumpArenaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _store = HunterStore();
  late final _reminders = widget.reminders ?? DeviceReminders();

  bool _loading = true;
  bool _replaying = false;
  Hunter? _hunter;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    Hunter? hunter;
    try {
      hunter = await _store.load();
    } on Object catch (error) {
      // Sem conseguir ler, segue como primeira vez em vez de travar.
      debugPrint('Registro do Caçador não lido: $error');
    }
    if (!mounted) return;
    setState(() {
      _hunter = hunter;
      _loading = false;
    });
  }

  void _register(Hunter hunter, {required bool enterPortal}) {
    unawaited(_store.save(hunter));
    setState(() {
      _hunter = hunter;
      _replaying = false;
    });
    if (!enterPortal) return;
    _navigator.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const DungeonOpeningPage(dungeon: Dungeon.cavernaDosGoblins),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    title: 'Pump Arena',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    // O login entra com o Supabase; até lá o registro fica no aparelho.
    home: switch (_hunter) {
      _ when _loading => const Scaffold(backgroundColor: AppColors.ink),
      final hunter? when !_replaying => HomePage(
        hunter: hunter,
        onReplayIntro: () => setState(() => _replaying = true),
        openFoodCamera: widget.openFoodCamera,
        reminders: _reminders,
      ),
      final hunter => OnboardingPage(
        initial: hunter,
        onDone: _register,
        openFaceCamera: widget.openFaceCamera,
        random: widget.random,
      ),
    },
  );
}
