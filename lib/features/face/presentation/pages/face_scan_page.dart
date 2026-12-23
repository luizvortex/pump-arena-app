import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/camera/camera_problem.dart';
import '../../../../core/camera/photo_camera.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/face_camera.dart';

/// Tira a foto e devolve o avatar lido, ou nulo se a pessoa desistir.
class FaceScanPage extends StatefulWidget {
  const FaceScanPage({super.key, required this.camera});

  final FaceCamera camera;

  @override
  State<FaceScanPage> createState() => _FaceScanPageState();
}

class _FaceScanPageState extends State<FaceScanPage>
    with SingleTickerProviderStateMixin {
  late final _scan = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _ready = false;
  bool _reading = false;
  CameraError? _error;
  String _hint = 'Encaixe o rosto no contorno, de frente e com boa luz.';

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
    }
  }

  Future<void> _capture() async {
    setState(() => _reading = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_scan.repeat(reverse: true));
    }
    try {
      final (avatar, _) = await (
        widget.camera.capture(),
        // Tempo para a leitura ser vista.
        Future<void>.delayed(const Duration(milliseconds: 1600)),
      ).wait;
      if (!mounted) return;
      if (avatar != null) return Navigator.of(context).pop(avatar);
      _hint = 'Não encontrei um rosto. Chegue mais perto e tente de novo.';
    } on Object {
      _hint = 'A foto falhou. Tente de novo.';
    }
    if (!mounted) return;
    _scan.reset();
    setState(() => _reading = false);
  }

  @override
  void dispose() {
    _scan.dispose();
    unawaited(widget.camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        title: Text(
          'Leitura do rosto',
          style: theme.textTheme.labelLarge?.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: switch (_error) {
            null => _camera(theme),
            final error => CameraProblem(
              error: error,
              onRetry: _start,
              skipLabel: 'Montar à mão',
            ),
          },
        ),
      ),
    );
  }

  Widget _camera(ThemeData theme) => Column(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.surface),
              if (_ready) widget.camera.preview(context),
              CustomPaint(painter: _GuidePainter(_scan, active: _reading)),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          _reading ? 'Lendo seus traços…' : _hint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.text),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'A foto é lida no seu celular e apagada em seguida.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
      ),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: _ready && !_reading ? _capture : null,
        child: const Text('TIRAR FOTO'),
      ),
    ],
  );
}

/// Escurece em volta do contorno do rosto e passa a linha de leitura.
class _GuidePainter extends CustomPainter {
  _GuidePainter(this.scan, {required this.active}) : super(repaint: scan);

  final Animation<double> scan;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final height = (size.height * 0.66).clamp(0.0, size.width * 1.02);
    final oval = Rect.fromCenter(
      center: size.center(Offset(0, -size.height * 0.03)),
      width: height * 0.74,
      height: height,
    );
    final guide = Path()..addOval(oval);
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          guide,
        ),
        Paint()..color = AppColors.ink.withValues(alpha: 0.62),
      )
      ..drawPath(
        guide,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 4 : 2.5
          ..color = active ? AppColors.ice : AppColors.text,
      );
    if (!active) return;
    final y = oval.top + oval.height * scan.value;
    canvas
      ..save()
      ..clipPath(guide)
      ..drawRect(
        Rect.fromLTRB(oval.left, y - 46, oval.right, y),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.ice.withValues(alpha: 0),
              AppColors.ice.withValues(alpha: 0.4),
            ],
          ).createShader(Rect.fromLTRB(oval.left, y - 46, oval.right, y)),
      )
      ..drawRect(
        Rect.fromLTRB(oval.left, y - 1.5, oval.right, y + 1.5),
        Paint()..color = AppColors.ice,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.active != active;
}
