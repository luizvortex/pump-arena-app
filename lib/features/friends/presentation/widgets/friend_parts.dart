import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../clan/presentation/widgets/clan_parts.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../domain/friend_hall.dart';
import '../../domain/friends.dart';

/// Tecla pequena, no fim de uma linha.
class SmallKey extends StatelessWidget {
  const SmallKey(
    this.label, {
    super.key,
    required this.onTap,
    this.icon,
    this.color = AppColors.ice,
    this.full = true,
    this.iconOnly = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;

  /// Pintada na cor, para a ação principal.
  final bool full;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final ink = onTap == null
        ? AppColors.muted
        : full
        ? AppColors.ink
        : color;
    final painted = full && onTap != null;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox(
        height: 48,
        width: iconOnly ? 50 : null,
        child: IntrinsicWidth(
          child: GameKey(
            onTap: onTap,
            label: label,
            face: painted ? color : AppColors.raised,
            edge: painted
                ? Color.lerp(color, AppColors.ink, 0.35)!
                : const Color(0xFF0C1019),
            border: painted ? null : AppColors.line,
            radius: 12,
            depth: 4,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0 : 14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 6,
                  children: [
                    if (icon case final icon?)
                      Icon(icon, size: iconOnly ? 23 : 18, color: ink),
                    if (!iconOnly)
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 14,
                          color: ink,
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
}

/// Uma pessoa: rosto, nome, situação e o que dá para fazer.
class FriendRow extends StatelessWidget {
  const FriendRow(
    this.friend, {
    super.key,
    required this.state,
    required this.dot,
    this.color,
    this.onTap,
    this.actions = const [],
  });

  /// Com a situação de agora escrita embaixo do nome.
  factory FriendRow.of(
    Friend friend, {
    Key? key,
    VoidCallback? onTap,
    List<Widget> actions = const [],
  }) {
    final (state, dot) = switch (friend) {
      Friend(playing: true) => ('Em uma partida', AppColors.gold),
      Friend(online: true) => ('Online', AppColors.good),
      _ => ('Fora do app', AppColors.line),
    };
    return FriendRow(
      friend,
      key: key,
      state: state,
      dot: dot,
      onTap: onTap,
      actions: actions,
    );
  }

  final Friend friend;
  final String state;
  final Color dot;
  final Color? color;
  final VoidCallback? onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClanPanel(
        color: color,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
        child: Row(
          spacing: 8,
          children: [
            HexAvatar(
              avatar: friend.card.avatar,
              color: friend.card.hunterClass.color,
              size: 54,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.card.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge,
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dot,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          state,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyLarge?.copyWith(
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// Onde se digita um código de 6 letras, de amigo ou de sala.
class CodeField extends StatefulWidget {
  const CodeField({
    super.key,
    required this.hint,
    required this.action,
    required this.onCode,
    this.autofocus = false,
  });

  final String hint;
  final String action;

  /// Verdadeiro limpa o campo.
  final Future<bool> Function(String code) onCode;
  final bool autofocus;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  final _code = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_code.text.isEmpty || _sending) return;
    setState(() => _sending = true);
    FocusScope.of(context).unfocus();
    final done = await widget.onCode(_code.text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (done) _code.clear();
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: TextField(
          controller: _code,
          autofocus: widget.autofocus,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            TextInputFormatter.withFunction((_, value) {
              final code = value.text
                  .toUpperCase()
                  .replaceAll(RegExp('[^0-9A-Z]'), '')
                  .characters
                  .take(6)
                  .toString();
              return TextEditingValue(
                text: code,
                selection: TextSelection.collapsed(offset: code.length),
              );
            }),
          ],
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(letterSpacing: 1),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            hintMaxLines: 1,
          ),
          onSubmitted: (_) => unawaited(_send()),
        ),
      ),
      SmallKey(
        widget.action,
        onTap: _sending ? null : () => unawaited(_send()),
      ),
    ],
  );
}

void copyCode(BuildContext context, String code) {
  unawaited(Clipboard.setData(ClipboardData(text: '#$code')));
  showMessage(context, 'Código #$code copiado');
}

/// O convite mais recente em uma janela pequena, logo abaixo do topo da tela.
/// Não trava o resto: dá para continuar e responder depois.
class InviteWindow extends StatelessWidget {
  const InviteWindow({super.key, required this.hall, required this.onEnter});

  /// Abaixo do nome e do ouro, na altura de Campanha e Ranqueada.
  static const _top = 78.0;

  final FriendHall hall;
  final ValueChanged<RoomInvite> onEnter;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, _top, 12, 0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListenableBuilder(
            listenable: hall,
            builder: (context, _) {
              final invite = hall.pulse.invites.firstOrNull;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                reverseDuration: Duration.zero,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: invite == null
                    ? const SizedBox.shrink()
                    : InviteCard(
                        invite,
                        key: ValueKey(invite.room),
                        onEnter: hall.busy ? null : () => onEnter(invite),
                        onDecline: () => hall.decline(invite),
                      ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// Quem chamou, para o quê, e a resposta.
class InviteCard extends StatelessWidget {
  const InviteCard(
    this.invite, {
    super.key,
    required this.onEnter,
    required this.onDecline,
  });

  final RoomInvite invite;
  final VoidCallback? onEnter;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(blurRadius: 24)],
        ),
        child: ClanPanel(
          color: AppColors.gold,
          padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
          child: Row(
            spacing: 8,
            children: [
              HexAvatar(
                avatar: invite.from.avatar,
                color: AppColors.gold,
                size: 56,
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${invite.from.name} chamou você',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(
                        fontSize: 15,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      '${invite.size == 2 ? '1 x 1' : '2 x 2'} · '
                      '${invite.exercise.title}',
                      style: text.labelLarge?.copyWith(
                        fontSize: 13,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              SmallKey(
                'Recusar',
                icon: Icons.close,
                iconOnly: true,
                full: false,
                color: AppColors.muted,
                onTap: onDecline,
              ),
              SmallKey('Entrar', color: AppColors.good, onTap: onEnter),
            ],
          ),
        ),
      ),
    );
  }
}
