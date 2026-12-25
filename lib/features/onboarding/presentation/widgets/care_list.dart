import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// O que a pessoa precisa saber antes do primeiro treino.
class CareList extends StatelessWidget {
  const CareList({super.key});

  static const _items = [
    (
      Icons.videocam_off_outlined,
      'Sua imagem fica com você',
      'A câmera é analisada no celular. Nada é gravado nem enviado.',
    ),
    (
      Icons.lock_outline,
      'Seus dados também',
      'Peso, altura e idade só saem deste aparelho se você ligar isso na conta.',
    ),
    (
      Icons.pan_tool_outlined,
      'Doeu, parou',
      'Tontura, falta de ar ou dor é sinal para encerrar o treino.',
    ),
    (
      Icons.favorite_border,
      'Cuide da base',
      'Se tem alguma condição de saúde, lesão ou está grávida, fale com um '
          'médico antes de treinar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final (icon, title, detail) in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 28, color: AppColors.ice),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.labelLarge?.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 4),
                      Text(detail, style: text.bodyLarge),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
