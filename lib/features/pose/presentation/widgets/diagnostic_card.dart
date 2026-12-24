import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/session_recorder.dart';

/// Leva os pontos da última sessão para fora do celular, só quando a pessoa
/// pede. Existe apenas na versão de teste.
class DiagnosticCard extends StatefulWidget {
  const DiagnosticCard(this.recorder, {super.key});

  final SessionRecorder recorder;

  @override
  State<DiagnosticCard> createState() => _DiagnosticCardState();
}

class _DiagnosticCardState extends State<DiagnosticCard> {
  String _message = 'Só os pontos do corpo, sem imagem. Nada é enviado.';

  Future<void> _run(Future<String> Function() action) async {
    String message;
    try {
      message = await action();
    } on Object catch (error) {
      debugPrint('Diagnóstico não saiu: $error');
      message = 'Não deu certo. Tente o outro botão.';
    }
    if (mounted) setState(() => _message = message);
  }

  Future<String> _copy() async {
    final (:text, :cut) = widget.recorder.toText();
    await Clipboard.setData(ClipboardData(text: text));
    return cut
        ? 'Copiado só o final do treino. Para tudo, salve o arquivo.'
        : 'Copiado. Cole em uma conversa.';
  }

  Future<String> _save() async {
    final folder = await getExternalStorageDirectory();
    if (folder == null) throw const FileSystemException('Sem pasta');
    final stamp = DateTime.now().toIso8601String().split('.').first;
    final file = File(
      '${folder.path}/diagnostico-${stamp.replaceAll(':', '-')}.json',
    );
    await file.writeAsString(widget.recorder.toJson(), flush: true);
    return 'Salvo em ${file.path}';
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontSize: 13, color: AppColors.muted);
    final recorder = widget.recorder;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Teste: ${formatDecimal(recorder.fps)} imagens por segundo, '
          'corpo visível em ${(recorder.visible * 100).round()}%',
          textAlign: TextAlign.center,
          style: style,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => _run(_copy),
              child: const Text('Copiar diagnóstico'),
            ),
            TextButton(
              onPressed: () => _run(_save),
              child: const Text('Salvar arquivo'),
            ),
          ],
        ),
        Text(_message, textAlign: TextAlign.center, style: style),
      ],
    );
  }
}
