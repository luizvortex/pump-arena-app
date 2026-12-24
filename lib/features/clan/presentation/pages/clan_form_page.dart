import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../duel/domain/duel.dart';
import '../../domain/clan.dart';
import '../../domain/clan_hall.dart';
import '../../domain/crest.dart';
import '../clan_words.dart';
import '../widgets/clan_parts.dart';
import '../widgets/crest_view.dart';
import 'crest_editor_page.dart';

/// Funda um clã ou, com [editing], muda o que já existe.
class ClanFormPage extends StatefulWidget {
  const ClanFormPage({
    super.key,
    required this.hall,
    required this.card,
    this.editing,
    this.random,
  });

  final ClanHall hall;
  final DuelCard card;
  final Clan? editing;

  /// Sorteio do primeiro brasão, para os testes.
  final Random? random;

  @override
  State<ClanFormPage> createState() => _ClanFormPageState();
}

class _ClanFormPageState extends State<ClanFormPage> {
  late final _random = widget.random ?? Random();
  late final _name = TextEditingController(text: widget.editing?.brief.name);
  late final _description = TextEditingController(
    text: widget.editing?.description,
  );
  late Crest _crest = widget.editing?.brief.crest ?? Crest.random(_random);
  late ClanEntry _entry = widget.editing?.brief.entry ?? ClanEntry.open;
  late int _minRunes = widget.editing?.brief.minRunes ?? 0;

  /// O erro do nome só aparece depois que a pessoa mexe nele.
  bool _touched = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _editCrest() async {
    final crest = await Navigator.of(context).push(
      MaterialPageRoute<Crest>(
        builder: (_) => CrestEditorPage(initial: _crest),
      ),
    );
    if (crest != null && mounted) setState(() => _crest = crest);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final draft = ClanDraft(
      name: _name.text,
      description: _description.text,
      crest: _crest,
      entry: _entry,
      minRunes: _minRunes,
    );
    final editing = widget.editing != null;
    final ok = await actOnClan(
      context,
      widget.hall,
      (gateway) =>
          editing ? gateway.edit(draft) : gateway.create(draft, widget.card),
      done: editing ? 'Clã atualizado' : 'O clã ${draft.name.trim()} nasceu!',
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  void _step(int by) => setState(
    () => _minRunes = (_minRunes + by * ClanDraft.runesStep).clamp(
      0,
      ClanDraft.runesMax,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final editing = widget.editing != null;
    final problem = ClanDraft.problemWith(_name.text);
    final shown = ClanDraft.tidy(_name.text);
    return ListenableBuilder(
      listenable: widget.hall,
      builder: (context, _) => ClanScreen(
        title: editing ? 'EDITAR CLÃ' : 'FUNDAR CLÃ',
        story: '3-despertar.webp',
        strength: 0.9,
        bottom: GameButton(
          title: editing ? 'SALVAR' : 'FUNDAR CLÃ',
          detail: problem == null ? null : 'Falta escolher o nome',
          color: editing ? AppColors.ice : AppColors.gold,
          onTap: problem != null || widget.hall.busy ? null : _save,
        ),
        children: [
          Center(
            child: Semantics(
              button: true,
              label: 'Mudar brasão',
              excludeSemantics: true,
              onTap: _editCrest,
              child: GestureDetector(
                onTap: _editCrest,
                child: _Pedestal(child: CrestView(_crest, size: 168)),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              shown.isEmpty ? 'SEU CLÃ' : shown,
              style: text.displayLarge?.copyWith(
                fontSize: 40,
                color: shown.isEmpty ? AppColors.muted : AppColors.text,
                shadows: const [Shadow(color: AppColors.ink, blurRadius: 14)],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Key(
                  icon: Icons.palette_outlined,
                  label: 'Montar brasão',
                  onTap: _editCrest,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Key(
                  icon: Icons.casino_outlined,
                  label: 'Sortear outro',
                  onTap: () => setState(() => _crest = Crest.random(_random)),
                ),
              ),
            ],
          ),
          const ClanHeading('Nome e lema'),
          TextField(
            controller: _name,
            maxLength: ClanDraft.nameMax,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: text.labelLarge,
            decoration: InputDecoration(
              labelText: 'Nome do clã',
              counterText: '',
              errorText: _touched ? problem : null,
            ),
            onChanged: (_) => setState(() => _touched = true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            maxLength: ClanDraft.descriptionMax,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: text.bodyLarge?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
            decoration: const InputDecoration(
              labelText: 'Descrição (se quiser)',
              hintText: 'O lema e o jeito do clã',
            ),
          ),
          const ClanHeading('Quem pode entrar'),
          Row(
            children: [
              for (final (i, entry) in ClanEntry.values.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _EntryKey(
                    entry,
                    selected: entry == _entry,
                    onTap: () => setState(() => _entry = entry),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _entry.detail,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 14),
          ),
          const ClanHeading('Runas para entrar'),
          ClanPanel(
            child: Row(
              children: [
                _Step(
                  Icons.remove,
                  'Diminuir runas',
                  _minRunes == 0 ? null : () => _step(-1),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const GameIcon(GameSymbol.rune, size: 26),
                          const SizedBox(width: 8),
                          Text(
                            grouped(_minRunes),
                            style: text.displayLarge?.copyWith(fontSize: 32),
                          ),
                        ],
                      ),
                      Text(
                        _minRunes == 0
                            ? 'Qualquer Caçador'
                            : 'Na melhor torre de quem chega',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                _Step(
                  Icons.add,
                  'Aumentar runas',
                  _minRunes == ClanDraft.runesMax ? null : () => _step(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Luz e base de pedra sob o brasão.
class _Pedestal extends StatelessWidget {
  const _Pedestal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    height: 200,
    child: CustomPaint(
      painter: const _PedestalPainter(),
      child: Align(alignment: const Alignment(0, -0.5), child: child),
    ),
  );
}

class _PedestalPainter extends CustomPainter {
  const _PedestalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.86);
    Rect ring(double width) =>
        Rect.fromCenter(center: center, width: width, height: width * 0.17);
    final glow = Offset(size.width / 2, size.height * 0.45);
    canvas
      ..drawCircle(
        glow,
        size.width / 2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.ice.withValues(alpha: 0.3),
              AppColors.ice.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: glow, radius: size.width / 2)),
      )
      ..drawOval(
        ring(220).shift(const Offset(0, 7)),
        Paint()..color = const Color(0xFF0C1019),
      )
      ..drawOval(ring(220), Paint()..color = AppColors.raised)
      ..drawOval(
        ring(196),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.ice,
      )
      ..drawOval(
        ring(150),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
          ..color = AppColors.ice.withValues(alpha: 0.45),
      );
  }

  @override
  bool shouldRepaint(_PedestalPainter old) => false;
}

class _Key extends StatelessWidget {
  const _Key({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 54,
    child: GameKey(
      onTap: onTap,
      border: AppColors.line,
      radius: 14,
      depth: 5,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 21, color: AppColors.ice),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _EntryKey extends StatelessWidget {
  const _EntryKey(this.entry, {required this.selected, required this.onTap});

  final ClanEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: SizedBox(
      height: 84,
      child: GameKey(
        onTap: onTap,
        face: selected
            ? Color.lerp(AppColors.raised, entry.color, 0.2)!
            : AppColors.raised,
        border: selected ? entry.color : AppColors.line,
        depth: 5,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Icon(
                    entry.icon,
                    size: 26,
                    color: selected ? entry.color : AppColors.muted,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      color: selected ? AppColors.text : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 50,
    child: GameKey(
      onTap: onTap,
      label: label,
      radius: 12,
      depth: 4,
      border: AppColors.line,
      child: Center(
        child: Icon(
          icon,
          color: onTap == null ? AppColors.line : AppColors.ice,
        ),
      ),
    ),
  );
}
