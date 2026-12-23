import 'package:flutter/material.dart';
import 'package:pump_arena/features/home/presentation/pages/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient (Fundo escuro estilo masmorra/fantasia)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0F0C29), // Roxo muito escuro
                  Color(0xFF302B63), // Roxo médio
                  Color(0xFF121212), // Preto fundo
                ],
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo/Título do Jogo
                    Text(
                      'PUMP\nARENA',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayLarge?.copyWith(
                        shadows: [
                          Shadow(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.8,
                            ),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Transforme Suor em Dano',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.secondary,
                        letterSpacing: 1.2,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 48),

                    // Campos de Login
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Email do Aventureiro',
                        prefixIcon: Icon(
                          Icons.email_outlined,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Senha Secreta',
                        prefixIcon: Icon(
                          Icons.lock_outline,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Esqueceu a senha
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        child: Text(
                          'Esqueceu a senha?',
                          style: TextStyle(color: theme.colorScheme.secondary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Botão Principal
                    ElevatedButton(
                      onPressed: () {
                        if (_emailController.text == 'admin' &&
                            _passwordController.text == 'admin') {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const HomePage()),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Credenciais inválidas. Use admin / admin',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      child: const Text('INICIAR JORNADA'),
                    ),
                    const SizedBox(height: 24),

                    // Criar Conta
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Novo no reino?',
                          style: TextStyle(color: Colors.white70),
                        ),
                        TextButton(
                          onPressed: () {
                            // TODO: Navegar para tela de registro
                          },
                          child: Text(
                            'Criar Conta',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
