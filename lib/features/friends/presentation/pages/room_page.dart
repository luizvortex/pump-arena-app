import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../clan/presentation/widgets/clan_parts.dart';
import '../../../duel/domain/duel.dart';
import '../../../duel/presentation/widgets/mode_card.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../domain/friend_hall.dart';
import '../../domain/friends.dart';
import '../friends_flow.dart';
import '../widgets/friend_parts.dart';
import '../widgets/room_arena.dart';

/// A sala antes da partida: quem está de cada lado e quem já confirmou.
class RoomPage extends StatefulWidget {
  const RoomPage({super.key, required this.flow});

  final FriendsFlow flow;

  @override
  State<RoomPage> createState() => _RoomPageState();
}

class _RoomPageState extends State<RoomPage> {
  FriendHall get _hall => widget.flow.hall;

  /// Continua na tela enquanto ela se fecha.
  late Room _room = _hall.room!;

  /// A última partida aberta aqui: cada uma só abre uma vez.
  late int _played = _before(_room);
  bool _playing = false;
  bool _leaving = false;

  /// As partidas de [room] que não abrem mais.
  static int _before(Room room) =>
      room.startsAt == null ? room.round : room.round - 1;

  @override
  void initState() {
    super.initState();
    _hall.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void dispose() {
    _hall
      ..removeListener(_follow)
      ..playing = false;
    super.dispose();
  }

  void _follow() {
    if (!mounted || _leaving) return;
    final room = _hall.room;
    if (room == null) {
      if (_playing) return;
      _close('Você não está mais na sala.');
      return;
    }
    // A procura levou para outra sala, com a contagem dela.
    if (room.id != _room.id) _played = _before(room);
    setState(() => _room = room);
    final duel = room.duel;
    if (duel == null ||
        _playing ||
        room.round <= _played ||
        !widget.flow.now().isBefore(duel.endsAt)) {
      return;
    }
    unawaited(_play(room, duel));
  }

  Future<void> _play(Room room, Duel duel) async {
    _playing = true;
    _played = room.round;
    _hall.playing = true;
    // Folhas e perguntas abertas saem da frente.
    Navigator.of(
      context,
    ).popUntil((route) => route == ModalRoute.of(context) || route.isFirst);
    final again = await widget.flow.play(context, room, duel);
    if (!mounted) return;
    _playing = false;
    _hall.playing = false;
    if (!again) return _close();
    _follow();
    if (!_leaving) await _change(() => _hall.gateway.ready(ready: true));
  }

  /// Sai da sala e desta tela.
  void _close([String? message]) {
    if (_leaving) return;
    _leaving = true;
    _hall.leave();
    final route = ModalRoute.of(context);
    if (message != null) showMessage(context, message);
    Navigator.of(context)
      ..popUntil((other) => other == route || other.isFirst)
      ..pop();
  }

  Future<void> _back() async {
    if (_room.seats.length > 1) {
      final sure = await sureAbout(
        context,
        title: 'Sair da sala?',
        detail: 'Os outros continuam nela, e seu lugar fica livre.',
        action: 'Sair',
      );
      if (!sure || !mounted) return;
    }
    _close();
  }

  Future<void> _change(Future<Room> Function() action) async {
    if (_hall.busy) return;
    final error = await _hall.enter(action);
    if (error != null && mounted) showMessage(context, error.message);
  }

  Future<void> _pickExercise() async {
    final picked = await showClanSheet<Exercise>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            'EXERCÍCIO DA PARTIDA',
            style: Theme.of(
              sheet,
            ).textTheme.displayLarge?.copyWith(fontSize: 26),
          ),
          for (final exercise in Exercise.values)
            ModeCard(
              exercise: exercise,
              selected: exercise == _room.exercise,
              onTap: () => Navigator.of(sheet).pop(exercise),
            ),
        ],
      ),
    );
    if (picked == null || picked == _room.exercise || !mounted) return;
    await _change(() => _hall.gateway.change(exercise: picked));
  }

  Future<void> _kick(RoomSeat seat) async {
    final sure = await sureAbout(
      context,
      title: 'Tirar ${seat.card.name}?',
      detail: 'O lugar fica livre para outra pessoa.',
      action: 'Tirar',
    );
    if (sure && mounted) {
      await _change(() => _hall.gateway.change(kick: seat.seat));
    }
  }

  Future<void> _call(int seat) async {
    _hall.watch(widget.flow.card);
    try {
      await showClanSheet<void>(
        context,
        (sheet) => ListenableBuilder(
          listenable: _hall,
          builder: (context, _) => _CallSheet(
            room: _room,
            friends: _hall.home?.friends,
            onCall: (friend) =>
                unawaited(_change(() => _hall.gateway.invite(friend.id))),
            // No 1 x 1 os lados são iguais.
            onMove: _room.size == 2
                ? null
                : () {
                    Navigator.of(sheet).pop();
                    unawaited(_change(() => _hall.gateway.move(seat)));
                  },
          ),
        ),
      );
    } finally {
      _hall.unwatch();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) unawaited(_back());
    },
    child: Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _hall,
          builder: (context, _) {
            final area = MediaQuery.sizeOf(context);
            final arena = RoomArena(
              _room,
              onEmpty: (seat) => unawaited(_call(seat)),
              onSeat: _room.me.host ? (seat) => unawaited(_kick(seat)) : null,
            );
            if (area.width > area.height) {
              return Row(
                children: [
                  Expanded(child: arena),
                  SizedBox(
                    width: 330,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [_top(context), _rules(context), _ready()],
                      ),
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                _top(context),
                _rules(context),
                Expanded(child: arena),
                _ready(),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _top(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Row(
      spacing: 12,
      children: [
        const GameBack(),
        Expanded(
          child: Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _room.title.toUpperCase(),
                style: Theme.of(
                  context,
                ).textTheme.displayLarge?.copyWith(fontSize: 32),
              ),
            ),
          ),
        ),
        SmallKey(
          '#${_room.code}',
          icon: Icons.copy,
          full: false,
          onTap: () => copyCode(context, _room.code),
        ),
      ],
    ),
  );

  Widget _rules(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final host = _room.me.host;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      // Letra enorme aqui tiraria o lugar de quem está na sala.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Semantics(
          button: host,
          child: ClanPanel(
            onTap: host ? () => unawaited(_pickExercise()) : null,
            padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
            child: Row(
              children: [
                const Icon(
                  Icons.fitness_center,
                  color: AppColors.ice,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_room.exercise.title} · '
                        '${Duel.length.inSeconds} segundos',
                        style: text.labelLarge?.copyWith(fontSize: 15),
                      ),
                      Text(
                        _hall.offline
                            ? 'Sem conexão. Tentando de novo...'
                            : 'Amistoso: não gasta fôlego nem vale runas',
                        style: text.bodyLarge?.copyWith(
                          fontSize: 12,
                          height: 1.35,
                          color: _hall.offline ? AppColors.gold : null,
                        ),
                      ),
                    ],
                  ),
                ),
                if (host) const Icon(Icons.expand_more, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Só quem comanda uma sala de 2 x 2 com lugar vago pode completar.
  bool get _canSeek => _room.size == 4 && _room.free > 0 && _room.me.host;

  void _seek({required bool seek}) =>
      unawaited(_change(() => _hall.gateway.seek(seek: seek)));

  Widget _ready() {
    if (_room.seeking) {
      final free = _room.free;
      return _button(
        GameButton(
          title: 'PROCURANDO',
          detail: _room.me.host
              ? 'Toque para parar'
              : free == 1
              ? 'Falta 1 pessoa'
              : 'Faltam $free pessoas',
          color: AppColors.gold,
          onTap: _room.me.host ? () => _seek(seek: false) : null,
        ),
      );
    }
    final ready = _room.me.ready;
    final free = _room.free;
    final waiting = _room.seats.where((seat) => !seat.ready).length;
    final missing = [
      if (free > 0) free == 1 ? '1 lugar' : '$free lugares',
      if (waiting > 0) '$waiting confirmar',
    ].join(' e ');
    final confirm = GameButton(
      title: ready ? 'ESPERANDO' : 'PRONTO',
      detail: ready
          ? '${free + waiting == 1 ? 'Falta' : 'Faltam'} $missing'
          : _canSeek
          ? 'Só com amigos'
          : 'Começa quando todos confirmarem',
      color: ready ? AppColors.good : AppColors.ice,
      onTap: () => unawaited(_change(() => _hall.gateway.ready(ready: !ready))),
    );
    if (!_canSeek) return _button(confirm);
    return _button(
      Row(
        spacing: 10,
        children: [
          Expanded(child: confirm),
          Expanded(
            child: GameButton(
              title: 'COMPLETAR',
              detail: 'Com desconhecidos',
              color: AppColors.gold,
              onTap: () => _seek(seek: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
    child: SizedBox(height: 76, width: double.infinity, child: child),
  );
}

/// Quem chamar para um lugar vazio.
class _CallSheet extends StatelessWidget {
  const _CallSheet({
    required this.room,
    required this.friends,
    required this.onCall,
    required this.onMove,
  });

  final Room room;

  /// Nulos enquanto não chegam.
  final List<Friend>? friends;
  final ValueChanged<Friend> onCall;
  final VoidCallback? onMove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'CHAMAR',
        style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 26),
      ),
      ClanAction(
        icon: Icons.copy,
        title: 'Copiar código #${room.code}',
        detail: 'Mande para quem quiser: também entra quem não é da sua lista',
        onTap: () {
          Navigator.of(context).pop();
          copyCode(context, room.code);
        },
      ),
      if (onMove case final onMove?)
        ClanAction(
          icon: Icons.swap_horiz,
          title: 'Mudar para este lugar',
          detail: 'Escolha de que lado você joga',
          onTap: onMove,
        ),
      const ClanHeading('Seus amigos'),
      if (friends == null)
        const Center(child: CircularProgressIndicator())
      else if (friends!.isEmpty)
        const ClanNote(
          'Sua lista ainda está vazia. Mande o código da sala.',
          icon: Icons.group_add_outlined,
        ),
      for (final friend in friends ?? const <Friend>[])
        FriendRow.of(
          friend,
          key: ValueKey(friend.id),
          actions: [
            if (!friend.playing)
              SmallKey(
                room.invited.contains(friend.id) ? 'Chamado' : 'Chamar',
                full: friend.online,
                onTap: room.invited.contains(friend.id)
                    ? null
                    : () => onCall(friend),
              ),
          ],
        ),
    ],
  );
}
