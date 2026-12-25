import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../duel/domain/duel.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import '../widgets/clan_card.dart';
import '../widgets/clan_parts.dart';
import '../widgets/clan_sheets.dart';
import '../widgets/crest_view.dart';

/// Um clã por dentro, antes de entrar.
class ClanViewPage extends StatefulWidget {
  const ClanViewPage({
    super.key,
    required this.hall,
    required this.clan,
    required this.card,
  });

  final ClanHall hall;

  /// O que a lista já sabia; o resto chega em seguida.
  final ClanBrief clan;
  final DuelCard card;

  @override
  State<ClanViewPage> createState() => _ClanViewPageState();
}

class _ClanViewPageState extends State<ClanViewPage> {
  ClanPreview? _clan;
  ClanError? _error;

  ClanBrief get _brief => _clan?.brief ?? widget.clan;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    ClanPreview? clan;
    ClanError? error;
    setState(() => _error = null);
    try {
      clan = await widget.hall.view(widget.clan.id);
    } on ClanFailure catch (failure) {
      error = failure.error;
    }
    if (!mounted) return;
    setState(() {
      _clan = clan ?? _clan;
      _error = error;
    });
  }

  Future<void> _join() async {
    final ok = await actOnClan(
      context,
      widget.hall,
      (gateway) => gateway.join(_brief.id, widget.card),
    );
    if (!mounted) return;
    if (!ok) return _load();
    // Quem decide é a resposta: o clã pode ter passado a pedir aprovação com
    // a página aberta.
    final joined = widget.hall.home?.clan != null;
    tellClan(
      context,
      joined
          ? 'Bem-vindo ao ${_brief.name}!'
          : 'Pedido enviado. Se aceitarem, o clã aparece na aba.',
    );
    // Entrou: a aba já mostra o clã.
    if (joined) Navigator.of(context).pop();
  }

  Widget _button(String? wait) {
    final clan = _brief;
    final busy = widget.hall.busy;
    if (widget.hall.home?.sent.contains(clan.id) ?? false) {
      return GameButton(
        title: 'CANCELAR PEDIDO',
        detail: 'Esperando a resposta do clã',
        color: AppColors.gold,
        onTap: busy
            ? null
            : () => unawaited(
                actOnClan(
                  context,
                  widget.hall,
                  (gateway) => gateway.cancel(clan.id),
                  done: 'Pedido cancelado',
                ),
              ),
      );
    }
    final (title, detail, open) = switch (clan) {
      _ when wait != null => (
        'EM $wait',
        'Espera de quem saiu de um clã',
        false,
      ),
      _ when clan.entry == ClanEntry.closed => (
        'FECHADO',
        'Este clã não aceita pedidos agora',
        false,
      ),
      _ when clan.full => ('CLÃ CHEIO', 'Sem vaga no momento', false),
      _ => (
        clan.entry == ClanEntry.open ? 'ENTRAR NO CLÃ' : 'PEDIR PARA ENTRAR',
        clan.minRunes == 0
            ? null
            : 'Sua melhor torre precisa de ${clan.minRunes} runas',
        true,
      ),
    };
    return GameButton(
      title: title,
      detail: detail,
      onTap: open && !busy ? _join : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final clan = _brief;
    final description = _clan?.description ?? '';
    return ListenableBuilder(
      listenable: widget.hall,
      builder: (context, _) => ClanScreen(
        story: '4-torre.webp',
        strength: 0.8,
        actions: [
          IconButton(
            tooltip: 'Denunciar clã',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => unawaited(
              reportClan(context, widget.hall, clan: clan.id, name: clan.name),
            ),
          ),
        ],
        bottom: ClanClock(
          widget.hall.home?.waitUntil,
          builder: (context, wait) => _button(wait),
        ),
        children: [
          Center(
            child: SizedBox(
              width: 176,
              height: 168,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CrestView(clan.crest, size: 164),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: LevelSeal(clan.level, size: 44),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              clan.name,
              style: text.displayLarge?.copyWith(
                fontSize: 42,
                shadows: const [Shadow(color: AppColors.ink, blurRadius: 14)],
              ),
            ),
          ),
          Center(child: ClanTag(clan.tag)),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(
                fontSize: 15,
                color: AppColors.text,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ClanNumbers(clan),
          const ClanHeading('Membros'),
          if (_clan case final clan?)
            for (final member in clan.members)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MemberRow(member),
              )
          else if (_error case final error?)
            ClanNote(
              error.message,
              icon: Icons.wifi_off,
              action: 'TENTAR DE NOVO',
              onTap: _load,
            )
          else
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
            ),
        ],
      ),
    );
  }
}
