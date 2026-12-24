import 'package:flutter/material.dart';

import '../../domain/pose_source.dart';

/// Explica por que a câmera não abriu e deixa tentar de novo.
class PoseErrorView extends StatelessWidget {
  const PoseErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    required this.onBack,
  });

  final PoseSourceError error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, text) = switch (error) {
      PoseSourceError.permissionDenied => (
        'Sem acesso à câmera',
        'Libere a câmera para o Pump Arena nas configurações do celular e '
            'volte aqui.\n\nO vídeo é analisado no próprio aparelho: nada é '
            'gravado nem enviado.',
      ),
      PoseSourceError.noCamera => (
        'Nenhuma câmera encontrada',
        'Este aparelho não tem uma câmera que o app possa usar.',
      ),
      PoseSourceError.unavailable => (
        'A câmera não abriu',
        'Feche outros apps que estejam usando a câmera e tente de novo.',
      ),
    };

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.no_photography_outlined,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('TENTAR DE NOVO'),
          ),
          TextButton(
            onPressed: onBack,
            child: const Text(
              'Voltar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
