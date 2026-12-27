import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../settings/domain/legal_text.dart';
import '../../../settings/presentation/pages/legal_page.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../pages/account_page.dart';

/// Entra ou cria a conta com um código por e-mail: não há senha para lembrar.
class SignInForm extends StatefulWidget {
  const SignInForm(this.account, {super.key});

  final Account account;

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  static const _resendAfter = 60;
  static final _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _email = TextEditingController();
  final _code = TextEditingController();

  /// Para quem o código foi; nulo enquanto se digita o e-mail.
  String? _sentTo;
  bool _busy = false;
  AccountError? _error;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    AccountError? error;
    try {
      await action();
    } on AccountFailure catch (failure) {
      error = failure.error;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _send() => _run(() async {
    final email = _email.text.trim().toLowerCase();
    await widget.account.sendCode(email);
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _sentTo = email;
      _code.clear();
      _wait = _resendAfter;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait == 0) timer.cancel();
    });
  });

  Future<void> _guest() => _run(() async {
    await widget.account.enterAsGuest();
    if (mounted) await Navigator.of(context).maybePop();
  });

  void _read(LegalText legal) => unawaited(
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => LegalPage(legal))),
  );

  Future<void> _confirm() => _run(() async {
    // Mantém o progresso à mostra: a tela muda quando a conta responde.
    await widget.account.confirm(_sentTo!, _code.text);
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Center(child: LogoMark(size: 104)),
      const SizedBox(height: 20),
      if (_sentTo case final email?) ..._codeStep(email) else ..._emailStep(),
    ],
  );

  List<Widget> _emailStep() => [
    const AccountHeading(
      'Guarde sua jornada',
      'Entre com seu e-mail. Se for a primeira vez, a conta é criada na hora.',
    ),
    TextField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      style: Theme.of(context).textTheme.labelLarge,
      decoration: InputDecoration(
        labelText: 'E-mail',
        errorText: _error?.message,
        errorMaxLines: 2,
        prefixIcon: const Icon(Icons.mail_outline, color: AppColors.muted),
      ),
      onChanged: (_) => setState(() => _error = null),
      onSubmitted: (_) {
        if (_emailShape.hasMatch(_email.text.trim())) unawaited(_send());
      },
    ),
    const SizedBox(height: 16),
    SizedBox(
      height: 76,
      child: GameButton(
        title: _busy ? 'ENVIANDO…' : 'RECEBER CÓDIGO',
        onTap: _busy || !_emailShape.hasMatch(_email.text.trim())
            ? null
            : _send,
      ),
    ),
    if (widget.account.guests) ...[
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: _busy ? null : _guest,
        child: const Text('Entrar sem conta'),
      ),
      const SizedBox(height: 6),
      Text(
        'Para testar: só este aparelho abre o que você criar assim.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13),
      ),
    ],
    const SizedBox(height: 12),
    Text(
      'Ao entrar, você aceita os termos de uso e a política de privacidade.',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13),
    ),
    Wrap(
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => _read(LegalText.terms),
          child: const Text('Ler os termos'),
        ),
        TextButton(
          onPressed: () => _read(LegalText.privacy),
          child: const Text('Ler a privacidade'),
        ),
      ],
    ),
    const SizedBox(height: 12),
    const TileRow([
      HintTile(Icons.key_off_outlined, 'Sem senha para lembrar'),
      HintTile(Icons.phone_android, 'Seu progresso em qualquer celular'),
      HintTile(Icons.videocam_off_outlined, 'O vídeo do treino não sai daqui'),
    ]),
  ];

  List<Widget> _codeStep(String email) => [
    AccountHeading('Confira seu e-mail', 'Mandamos um código para $email.'),
    TextField(
      controller: _code,
      autofocus: true,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      textAlign: TextAlign.center,
      maxLength: AccountGateway.codeLength,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: Theme.of(context).textTheme.displayLarge?.copyWith(
        letterSpacing: 10,
        fontStyle: FontStyle.normal,
      ),
      decoration: InputDecoration(
        hintText: '0' * AccountGateway.codeLength,
        errorText: _error?.message,
        errorMaxLines: 2,
        counterText: '',
      ),
      onChanged: (code) {
        setState(() => _error = null);
        if (code.length == AccountGateway.codeLength) unawaited(_confirm());
      },
    ),
    const SizedBox(height: 16),
    SizedBox(
      height: 76,
      child: GameButton(
        title: _busy ? 'ENTRANDO…' : 'ENTRAR',
        onTap: _busy || _code.text.length != AccountGateway.codeLength
            ? null
            : _confirm,
      ),
    ),
    const SizedBox(height: 8),
    TextButton(
      onPressed: _busy || _wait > 0 ? null : _send,
      child: Text(
        _wait > 0 ? 'Mandar de novo em $_wait s' : 'Mandar outro código',
      ),
    ),
    TextButton(
      onPressed: _busy
          ? null
          : () => setState(() {
              _sentTo = null;
              _error = null;
            }),
      child: const Text('Trocar o e-mail'),
    ),
  ];
}
