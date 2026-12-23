import 'package:flutter/material.dart';

import 'photo_camera.dart';

/// Aviso de câmera que não abriu, sempre com uma saída sem ela.
class CameraProblem extends StatelessWidget {
  const CameraProblem({
    super.key,
    required this.error,
    required this.onRetry,
    required this.skipLabel,
  });

  final CameraError error;
  final VoidCallback onRetry;

  /// Fecha a tela da câmera.
  final String skipLabel;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Column(
        children: [
          const Icon(Icons.no_photography_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            switch (error) {
              CameraError.permissionDenied =>
                'Libere a câmera nas configurações do celular para usar a foto.',
              CameraError.noCamera => 'Nenhuma câmera foi encontrada.',
              CameraError.unavailable => 'A câmera não respondeu.',
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('TENTAR DE NOVO'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(skipLabel),
          ),
        ],
      ),
    ),
  );
}
