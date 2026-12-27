import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../clan/presentation/widgets/clan_parts.dart';
import '../../../pose/domain/exercise.dart';
import '../../domain/friend_gateway.dart';
import '../../domain/friend_hall.dart';
import '../../domain/friends.dart';
import '../friends_flow.dart';
import '../widgets/friend_parts.dart';

/// Quem são os amigos, o código para adicionar e a porta das salas.
class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, required this.flow, required this.exercise});

  final FriendsFlow flow;

  /// Com que a sala abre; dá para trocar lá dentro.
  final Exercise exercise;

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  FriendHall get _hall => widget.flow.hall;

  @override
  void initState() {
    super.initState();
    _hall.watch(widget.flow.card);
  }

  @override
  void dispose() {
    _hall.unwatch();
    super.dispose();
  }

  Future<bool> _do(Future<void> Function() action, {String? done}) async {
    if (_hall.busy) return false;
    final error = await _hall.act(action);
    if (mounted) {
      if (error?.message ?? done case final message?) {
        showMessage(context, message);
      }
    }
    return error == null;
  }

  Future<bool> _add(String code) async {
    var accepted = false;
    final done = await _do(
      () async => accepted = await _hall.gateway.add(code, widget.flow.card),
    );
    if (done && mounted) {
      showMessage(
        context,
        accepted ? 'Agora vocês são amigos!' : 'Pedido enviado',
      );
    }
    return done;
  }

  Future<void> _answer(Friend friend, {required bool accept}) => _do(
    () => _hall.gateway.answer(friend.id, accept: accept),
    done: accept ? '${friend.card.name} agora é da sua lista' : null,
  );

  Future<void> _open(int size, [Friend? friend]) async {
    final entered = await widget.flow.enter(
      context,
      () => _hall.gateway.open(size, widget.exercise, widget.flow.card),
    );
    if (!entered || friend == null) return;
    final error = await _hall.enter(() => _hall.gateway.invite(friend.id));
    if (error != null && mounted) showMessage(context, error.message);
  }

  Future<void> _call(Friend friend) async {
    final size = await showClanSheet<int>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CHAMAR ${friend.card.name.toUpperCase()}',
            style: Theme.of(
              sheet,
            ).textTheme.displayLarge?.copyWith(fontSize: 26),
          ),
          ClanAction(
            icon: Icons.person,
            title: '1 x 1',
            detail: 'Um contra o outro, cada um no seu celular',
            onTap: () => Navigator.of(sheet).pop(2),
          ),
          ClanAction(
            icon: Icons.group,
            title: '2 x 2',
            detail: 'Duas duplas: faltam mais 2 amigos',
            color: AppColors.gold,
            onTap: () => Navigator.of(sheet).pop(4),
          ),
        ],
      ),
    );
    if (size != null && mounted) await _open(size, friend);
  }

  Future<void> _manage(Friend friend, {bool sent = false}) async {
    final name = friend.card.name;
    final block = await showClanSheet<bool>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name.toUpperCase(),
            style: Theme.of(
              sheet,
            ).textTheme.displayLarge?.copyWith(fontSize: 26),
          ),
          ClanAction(
            icon: Icons.person_remove_outlined,
            title: sent ? 'Cancelar pedido' : 'Desfazer amizade',
            onTap: () => Navigator.of(sheet).pop(false),
          ),
          ClanAction(
            icon: Icons.block,
            title: 'Bloquear',
            detail: 'A pessoa não consegue mais pedir nem entrar na sua sala',
            color: AppColors.danger,
            onTap: () => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (block == null || !mounted) return;
    if (!sent || block) {
      final sure = await sureAbout(
        context,
        title: block ? 'Bloquear $name?' : 'Desfazer amizade?',
        detail: block
            ? 'Para desbloquear, basta adicionar de novo pelo código.'
            : '$name sai da sua lista, e você sai da lista de $name.',
        action: block ? 'Bloquear' : 'Desfazer',
      );
      if (!sure || !mounted) return;
    }
    await _do(() => _hall.gateway.remove(friend.id, block: block));
  }

  Future<void> _enterCode() => showClanSheet<void>(
    context,
    (sheet) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ENTRAR EM UMA SALA',
            style: Theme.of(
              sheet,
            ).textTheme.displayLarge?.copyWith(fontSize: 26),
          ),
          const SizedBox(height: 4),
          Text(
            'Peça o código a quem abriu a sala. Fica no alto da tela.',
            style: Theme.of(sheet).textTheme.bodyLarge?.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 14),
          CodeField(
            hint: 'Código da sala',
            action: 'Entrar',
            autofocus: true,
            onCode: (code) async {
              Navigator.of(sheet).pop();
              return widget.flow.enter(
                context,
                () => _hall.gateway.joinCode(code, widget.flow.card),
              );
            },
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _hall,
    builder: (context, _) {
      final home = _hall.home;
      final signedOut = _hall.error == FriendError.signedOut;
      return Stack(
        children: [
          GamePage(
            title: 'Amigos',
            action: signedOut
                ? null
                : Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: GameButton(
                          title: '1 X 1',
                          detail: 'Você contra um amigo',
                          onTap: () => unawaited(_open(2)),
                        ),
                      ),
                      Expanded(
                        child: GameButton(
                          title: '2 X 2',
                          detail: 'Com amigos ou não',
                          color: AppColors.gold,
                          onTap: () => unawaited(_open(4)),
                        ),
                      ),
                    ],
                  ),
            children: signedOut
                ? _gate()
                : home == null
                ? [_missing()]
                : _list(home),
          ),
          InviteWindow(
            hall: _hall,
            onEnter: (invite) => unawaited(widget.flow.accept(context, invite)),
          ),
        ],
      );
    },
  );

  List<Widget> _gate() => [
    ClanNote(
      'Entre na sua conta para ter um código, adicionar amigos e jogar 1 x 1 '
      'ou 2 x 2, cada um no seu celular.',
      icon: Icons.group,
      action: widget.flow.onSignIn == null ? null : 'Entrar na conta',
      onTap: widget.flow.onSignIn,
    ),
    if (widget.flow.onGuest case final onGuest?)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton(
          onPressed: onGuest,
          child: const Text('Entrar sem conta'),
        ),
      ),
  ];

  Widget _missing() => switch (_hall.error) {
    null => const Padding(
      padding: EdgeInsets.all(40),
      child: Center(child: CircularProgressIndicator()),
    ),
    final error => ClanNote(
      error.message,
      icon: Icons.wifi_off,
      action: 'Tentar de novo',
      onTap: () => unawaited(_hall.refresh()),
    ),
  };

  List<Widget> _list(Friends home) {
    final text = Theme.of(context).textTheme;
    final many = home.friends.length;
    return [
      ClanPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Seu código',
                        style: text.bodyLarge?.copyWith(fontSize: 13),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '#${home.code}',
                          style: text.displayLarge?.copyWith(
                            fontSize: 34,
                            color: AppColors.ice,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SmallKey(
                  'Copiar',
                  icon: Icons.copy,
                  full: false,
                  onTap: () => copyCode(context, home.code),
                ),
              ],
            ),
            const SizedBox(height: 12),
            CodeField(
              hint: 'Código do amigo',
              action: 'Adicionar',
              onCode: _add,
            ),
          ],
        ),
      ),
      TextButton.icon(
        onPressed: () => unawaited(_enterCode()),
        icon: const Icon(Icons.login, size: 20),
        label: const Text('Tenho o código de uma sala'),
      ),
      if (home.received.isNotEmpty)
        const ClanHeading('Querem ser seus amigos', color: AppColors.gold),
      for (final friend in home.received)
        FriendRow(
          friend,
          key: ValueKey(friend.id),
          state: 'Quer ser da lista',
          dot: AppColors.gold,
          color: AppColors.gold,
          actions: [
            SmallKey(
              'Recusar ${friend.card.name}',
              icon: Icons.close,
              iconOnly: true,
              full: false,
              color: AppColors.muted,
              onTap: () => unawaited(_answer(friend, accept: false)),
            ),
            SmallKey(
              'Aceitar ${friend.card.name}',
              icon: Icons.check,
              iconOnly: true,
              color: AppColors.good,
              onTap: () => unawaited(_answer(friend, accept: true)),
            ),
          ],
        ),
      ClanHeading(switch (many) {
        0 => 'Sua lista',
        1 => '1 amigo',
        _ => '$many amigos',
      }),
      if (many == 0)
        const ClanNote(
          'Copie seu código e mande para quem treina com você. Quem ainda não '
          'está na lista também entra pelo código da sala.',
          icon: Icons.group_add_outlined,
        ),
      for (final friend in home.friends)
        FriendRow.of(
          friend,
          key: ValueKey(friend.id),
          onTap: () => unawaited(_manage(friend)),
          actions: [
            if (friend.online && !friend.playing)
              SmallKey('Chamar', onTap: () => unawaited(_call(friend))),
          ],
        ),
      if (home.sent.isNotEmpty) const ClanHeading('Esperando resposta'),
      for (final friend in home.sent)
        FriendRow(
          friend,
          key: ValueKey(friend.id),
          state: 'Pedido enviado',
          dot: AppColors.muted,
          onTap: () => unawaited(_manage(friend, sent: true)),
        ),
    ];
  }
}
