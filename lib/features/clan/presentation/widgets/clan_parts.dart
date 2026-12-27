import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../pose/domain/exercise.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import '../clan_words.dart';

/// Ilustração da história atrás da tela, sumindo no escuro.
class ClanBackdrop extends StatelessWidget {
  const ClanBackdrop(
    this.story, {
    super.key,
    this.alignment = Alignment.topCenter,
    this.strength = 1,
  });

  /// Arquivo em assets/game/story.
  final String story;
  final Alignment alignment;
  final double strength;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/game/story/$story',
          fit: BoxFit.cover,
          alignment: alignment,
          opacity: AlwaysStoppedAnimation(strength),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.2, 0.42, 0.72],
              colors: [
                Color(0xCC07090F),
                Color(0x3307090F),
                Color(0x6607090F),
                Color(0xF507090F),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Placa das telas do clã: metal escuro com a luz vindo de cima.
class ClanPanel extends StatelessWidget {
  const ClanPanel({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;

  /// Destaca a placa; nula para a borda comum.
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    final radius = BorderRadius.circular(16);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(AppColors.raised, color ?? AppColors.raised, 0.14)!,
              AppColors.surface,
            ],
          ),
          border: Border.all(
            color: color?.withValues(alpha: 0.7) ?? AppColors.line,
            width: color == null ? 1 : 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Título de uma parte da tela, com um risco de cada lado.
class ClanHeading extends StatelessWidget {
  const ClanHeading(this.title, {super.key, this.color = AppColors.muted});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget rule(bool left) => Expanded(
      child: Container(
        height: 1.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: left ? 0 : 0.6),
              color.withValues(alpha: left ? 0.6 : 0),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          spacing: 10,
          children: [
            rule(true),
            // As linhas cedem o lugar ao texto quando a letra é grande.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth - 44),
              child: Semantics(
                header: true,
                child: WholeWords(
                  child: Text(
                    title.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      letterSpacing: 2,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
            rule(false),
          ],
        ),
      ),
    );
  }
}

/// Ícone pequeno e um valor.
class ClanFact extends StatelessWidget {
  const ClanFact({
    super.key,
    required this.icon,
    required this.label,
    this.color = AppColors.muted,
    this.semantics,
  });

  ClanFact.icon(
    IconData icon, {
    Key? key,
    required String label,
    Color color = AppColors.muted,
    String? semantics,
  }) : this(
         key: key,
         icon: Icon(icon, size: 16, color: color),
         label: label,
         color: color,
         semantics: semantics,
       );

  /// Runas de alguém, ou as que um clã pede.
  ClanFact.runes(int runes, {Key? key, String? prefix})
    : this(
        key: key,
        icon: const GameIcon(GameSymbol.rune, size: 16),
        label: '${prefix ?? ''}${grouped(runes)}',
        color: AppColors.text,
        semantics: '${prefix ?? ''}$runes runas',
      );

  final Widget icon;
  final String label;
  final Color color;
  final String? semantics;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantics,
    excludeSemantics: semantics != null,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 5),
        Flexible(
          child: WholeWords(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontSize: 13, color: color),
            ),
          ),
        ),
      ],
    ),
  );
}

extension EntryStyle on ClanEntry {
  IconData get icon => switch (this) {
    ClanEntry.open => Icons.lock_open,
    ClanEntry.request => Icons.mail_outline,
    ClanEntry.closed => Icons.lock_outline,
  };

  Color get color => switch (this) {
    ClanEntry.open => AppColors.good,
    ClanEntry.request => AppColors.gold,
    ClanEntry.closed => AppColors.muted,
  };
}

extension RoleStyle on ClanRole {
  Color get color => switch (this) {
    ClanRole.leader => AppColors.gold,
    ClanRole.vice => AppColors.violet,
    ClanRole.captain => AppColors.ice,
    ClanRole.hunter => AppColors.muted,
  };
}

/// Insígnia do cargo: coroa, duas divisas, uma divisa ou lâmina.
class RoleMark extends StatelessWidget {
  const RoleMark(this.role, {super.key, this.size = 18});

  final ClanRole role;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _RolePainter(role));
}

class _RolePainter extends CustomPainter {
  const _RolePainter(this.role);

  final ClanRole role;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()..color = role.color;
    void shape(List<(double, double)> points) => canvas.drawPath(
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true),
      paint,
    );
    void chevron(double top) => shape([
      (3, top + 7), (12, top), (21, top + 7), (21, top + 12), //
      (12, top + 5), (3, top + 12),
    ]);
    switch (role) {
      case ClanRole.leader:
        shape(const [
          (2, 6), (7.5, 11), (12, 3), (16.5, 11), (22, 6), (20, 17), (4, 17), //
        ]);
        canvas.drawRect(const Rect.fromLTRB(4, 18.5, 20, 21.5), paint);
      case ClanRole.vice:
        chevron(2);
        chevron(10);
      case ClanRole.captain:
        chevron(6);
      case ClanRole.hunter:
        shape(const [(12, 2), (15, 6), (14, 15), (10, 15), (9, 6)]);
        canvas
          ..drawRect(const Rect.fromLTRB(6, 15.5, 18, 17.5), paint)
          ..drawRect(const Rect.fromLTRB(10.8, 17.5, 13.2, 22), paint);
    }
  }

  @override
  bool shouldRepaint(_RolePainter old) => old.role != role;
}

/// Nível do clã em um lacre de ouro.
class LevelSeal extends StatelessWidget {
  const LevelSeal(this.level, {super.key, this.size = 30});

  final int level;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Nível $level',
    excludeSemantics: true,
    child: MediaQuery.withNoTextScaling(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: const _SealPainter(),
          child: Center(
            child: Text(
              '$level',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: size * 0.56,
                height: 1,
                fontStyle: FontStyle.normal,
                color: const Color(0xFF2A1B00),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SealPainter extends CustomPainter {
  const _SealPainter();

  @override
  void paint(Canvas canvas, Size size) {
    Path hexagon(double radius) => Path()
      ..addPolygon([
        for (var i = 0; i < 6; i++)
          size.center(Offset.zero) +
              Offset.fromDirection(-pi / 2 + i * pi / 3, radius),
      ], true);
    final radius = size.shortestSide / 2;
    canvas
      ..drawPath(hexagon(radius), Paint()..color = const Color(0xFF7A5200))
      ..drawPath(
        hexagon(radius * 0.86),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF0B0), AppColors.gold, Color(0xFFC98A12)],
          ).createShader(Offset.zero & size),
      );
  }

  @override
  bool shouldRepaint(_SealPainter old) => false;
}

/// Refaz [builder] a cada segundo até a hora marcada.
class ClanClock extends StatefulWidget {
  const ClanClock(this.until, {super.key, required this.builder});

  /// Nulo se já passou.
  final DateTime? until;

  /// Recebe quanto falta, por extenso; nulo quando a hora chega.
  final Widget Function(BuildContext context, String? left) builder;

  @override
  State<ClanClock> createState() => _ClanClockState();
}

class _ClanClockState extends State<ClanClock> {
  late final Timer _timer;
  String? _shown;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_text != _shown) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String? get _text {
    final left = widget.until?.difference(DateTime.now());
    return left == null || left <= Duration.zero ? null : leftText(left);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shown = _text);
}

void tellClan(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

/// Faz a ação e avisa se deu errado ou, com [done], que deu certo.
/// Verdadeiro se deu certo.
Future<bool> actOnClan(
  BuildContext context,
  ClanHall hall,
  Future<ClanHome> Function(ClanGateway gateway) action, {
  String? done,
}) async {
  if (hall.busy) return false;
  final error = await hall.act(action);
  if (context.mounted) {
    if (error?.message ?? done case final message?) tellClan(context, message);
  }
  return error == null;
}

/// Pergunta antes do que não tem volta.
Future<bool> sureAbout(
  BuildContext context, {
  required String title,
  required String detail,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(
          detail,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// A etiqueta do clã; um toque copia para mandar a um amigo.
class ClanTag extends StatelessWidget {
  const ClanTag(this.tag, {super.key});

  final String tag;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Copiar etiqueta $tag',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        unawaited(Clipboard.setData(ClipboardData(text: tag)));
        tellClan(context, 'Etiqueta $tag copiada');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tag,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13,
                letterSpacing: 1,
                color: AppColors.ice,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.copy, size: 13, color: AppColors.ice),
          ],
        ),
      ),
    ),
  );
}

/// Folha que sobe de baixo, com o que couber.
Future<T?> showClanSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: AppColors.ink,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: builder(context),
        ),
      ),
    );

/// Quantos golpes vale cada repetição, por extenso.
String blowsText() => [
  for (final e in Exercise.values) '${e.singular} ${e.damage.round()}',
].join(', ');

/// Folha com as regras de uma parte do clã: ícone, nome e explicação.
Future<void> explainClan(
  BuildContext context, {
  required String title,
  required List<(IconData, String, String)> rules,
}) => showClanSheet<void>(context, (context) {
  final text = Theme.of(context).textTheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: text.displayLarge?.copyWith(fontSize: 28)),
      for (final (icon, name, detail) in rules)
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.gold, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: text.labelLarge),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: text.bodyLarge?.copyWith(
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
});

/// Uma ação em folha ou ajustes: ícone, nome e explicação.
class ClanAction extends StatelessWidget {
  const ClanAction({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.detail,
    this.color = AppColors.ice,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        child: ClanPanel(
          onTap: onTap,
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.labelLarge?.copyWith(color: color)),
                    if (detail case final detail?)
                      Text(
                        detail,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 13,
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recado no lugar de uma lista vazia ou que falhou.
class ClanNote extends StatelessWidget {
  const ClanNote(
    this.message, {
    super.key,
    required this.icon,
    this.action,
    this.onTap,
  });

  final String message;
  final IconData icon;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ClanPanel(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, color: AppColors.muted, size: 32),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
        ),
        if (action case final action?)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.ice),
            onPressed: onTap,
            child: Text(action),
          ),
      ],
    ),
  );
}

/// Tela aberta por cima da aba, com o botão de voltar sobre a arte e, se
/// houver, a ação principal sempre à mão embaixo.
class ClanScreen extends StatelessWidget {
  const ClanScreen({
    super.key,
    required this.children,
    this.title = '',
    this.story = '5-portal.webp',
    this.strength = 0.6,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String story;
  final double strength;
  final List<Widget> actions;
  final Widget? bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      // Some sobre a arte; ao rolar, cobre o que passa por baixo.
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? AppColors.ink
            : Colors.transparent,
      ),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      title: Text(
        title,
        style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28),
      ),
      actions: actions,
    ),
    // Aqui, os avisos aparecem acima do botão, sem cobrir.
    bottomNavigationBar: switch (bottom) {
      final bottom? => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.ink,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Center(
              heightFactor: 1,
              child: SizedBox(height: 68, width: 480, child: bottom),
            ),
          ),
        ),
      ),
      null => null,
    },
    body: Stack(
      children: [
        Positioned.fill(child: ClanBackdrop(story, strength: strength)),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
