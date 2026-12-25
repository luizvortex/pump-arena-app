import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/camera/camera_problem.dart';
import '../../../../core/camera/photo_camera.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/food.dart';
import '../../domain/food_camera.dart';

/// Fotografa o prato e devolve os alimentos reconhecidos, talvez nenhum.
/// Nulo se a pessoa desistir.
class FoodScanPage extends StatefulWidget {
  const FoodScanPage({super.key, required this.camera});

  final FoodCamera camera;

  @override
  State<FoodScanPage> createState() => _FoodScanPageState();
}

class _FoodScanPageState extends State<FoodScanPage> {
  bool _ready = false;
  bool _reading = false;
  CameraError? _error;
  String _hint = 'Enquadre o prato de cima, com boa luz.';

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    setState(() => _error = null);
    try {
      await widget.camera.start();
      if (mounted) setState(() => _ready = true);
    } on CameraFailure catch (e) {
      if (mounted) setState(() => _error = e.error);
    } on Object catch (error) {
      debugPrint('Câmera da comida não abriu: $error');
      if (mounted) setState(() => _error = CameraError.unavailable);
    }
  }

  Future<void> _capture() async {
    setState(() => _reading = true);
    try {
      final foods = await widget.camera.capture();
      if (mounted) Navigator.of(context).pop(foods ?? const <Food>{});
    } on Object {
      if (!mounted) return;
      setState(() {
        _reading = false;
        _hint = 'A foto falhou. Tente de novo.';
      });
    }
  }

  @override
  void dispose() {
    unawaited(widget.camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        title: Text(
          'Foto do prato',
          style: text.labelLarge?.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: switch (_error) {
            null => _camera(text),
            final error => CameraProblem(
              error: error,
              onRetry: _start,
              skipLabel: 'Voltar e escolher na lista',
            ),
          },
        ),
      ),
    );
  }

  Widget _camera(TextTheme text) => Column(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.surface),
              if (_ready) widget.camera.preview(context),
              if (_reading)
                const ColoredBox(
                  color: Color(0x9907090F),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          _reading ? 'Procurando alimentos…' : _hint,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: AppColors.text),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'A foto é lida no seu celular e apagada em seguida.',
        textAlign: TextAlign.center,
        style: text.bodyLarge?.copyWith(fontSize: 14),
      ),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: _ready && !_reading ? _capture : null,
        child: const Text('TIRAR FOTO'),
      ),
    ],
  );
}
