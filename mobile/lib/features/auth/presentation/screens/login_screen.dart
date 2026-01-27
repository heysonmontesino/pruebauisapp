import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../domain/session.dart';
import '../../presentation/controllers/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  ProviderSubscription<AsyncValue<Session?>>? _authSubscription;
  late final AnimationController _orbController;

  static const _backgroundAsset =
      'assets/images/login_bg_placeholder.png'; // Reemplazar al recibir el arte definitivo.
  static const _avatarAssets = [
    _AvatarConfig(
      assetPath: 'assets/images/avatar_1.png',
      glowColor: Color(0xFF7DF2C2),
      offset: Offset(-70, -10),
      size: 118,
    ),
    _AvatarConfig(
      assetPath: 'assets/images/avatar_2.png',
      glowColor: Color(0xFF6EE7B7),
      offset: Offset(75, -5),
      size: 110,
    ),
    _AvatarConfig(
      assetPath: 'assets/images/avatar_3.png',
      glowColor: Color(0xFF9AF6A5),
      offset: Offset(0, 65),
      size: 126,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _authSubscription = ref.listenManual<AsyncValue<Session?>>(
      authControllerProvider,
      (prev, next) {
        next.whenOrNull(
          data: (session) {
            if (session != null && mounted) {
              context.go(AppRoutes.home);
            }
          },
          error: (error, _) {
            if (!mounted) return;
            final message = _mapError(error);
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _authSubscription?.close();
    _emailController.dispose();
    _passwordController.dispose();
    _orbController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authControllerProvider.notifier)
        .login(_emailController.text.trim(), _passwordController.text);
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    final fullName = await _promptFullName();
    if (fullName == null || !mounted) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authControllerProvider.notifier)
        .register(
          fullName: fullName,
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  Future<String?> _promptFullName() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Crear cuenta'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.length < 3) return;
                  Navigator.of(context).pop(value);
                },
                child: const Text('Continuar'),
              ),
            ],
          ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;
    final inputTheme = _buildInputTheme();

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF04060A), Color(0xFF0B0B11)],
            ),
            image: DecorationImage(
              image: const AssetImage(_backgroundAsset),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.65),
                BlendMode.srcOver,
              ),
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _HeroHeader(controller: _orbController),
                        const SizedBox(height: 24),
                        Theme(
                          data: theme.copyWith(
                            inputDecorationTheme: inputTheme,
                            textSelectionTheme: const TextSelectionThemeData(
                              cursorColor: Color(0xFF9CF1FF),
                            ),
                          ),
                          child: _AuthCard(
                            formKey: _formKey,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            isLoading: isLoading,
                            onLogin: _handleLogin,
                            onRegister: _handleRegister,
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  InputDecorationTheme _buildInputTheme() {
    return InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      labelStyle: const TextStyle(color: Colors.white70),
      hintStyle: const TextStyle(color: Colors.white54),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Color(0xFF9CF1FF)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    );
  }

  String _mapError(Object error) {
    if (error is DioException) {
      final detail = error.response?.data;
      if (detail is Map && detail['detail'] is String) {
        return detail['detail'] as String;
      }
      return error.message ?? 'Fallo al comunicarnos con el servidor';
    }
    return 'Ocurrió un error inesperado';
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.controller});

  final Animation<double> controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 400,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: _FloatingOrbs(controller: controller)),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  SizedBox(height: 4),
                  _AppBadge(),
                  SizedBox(height: 24),
                  _AvatarCluster(),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.95),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '¿Cuál es tu próxima meta?',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Conecta, explora y comparte desde UIS Go!',
                  style: TextStyle(color: Colors.white70),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppBadge extends StatelessWidget {
  const _AppBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4BE18D), Color(0xFF1C7C54)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4BE18D).withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
          SizedBox(width: 8),
          Text(
            'UIS GO!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarCluster extends StatelessWidget {
  const _AvatarCluster();

  @override
  Widget build(BuildContext context) {
    const center = Offset(130, 90);
    return SizedBox(
      width: 280,
      height: 210,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final config in _LoginScreenState._avatarAssets)
            Positioned(
              top: center.dy + config.offset.dy - (config.size / 2),
              left: center.dx + config.offset.dx - (config.size / 2),
              child: _GlowingAvatar(config: config),
            ),
        ],
      ),
    );
  }
}

class _GlowingAvatar extends StatelessWidget {
  const _GlowingAvatar({required this.config});

  final _AvatarConfig config;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: config.size + 16,
      height: config.size + 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [config.glowColor.withValues(alpha: 0.5), Colors.transparent],
          stops: const [0.45, 1],
        ),
      ),
      child: Center(
        child: Container(
          width: config.size,
          height: config.size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.transparent,
          ),
          child: ClipOval(
            child: Image.asset(config.assetPath, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class _FloatingOrbs extends StatelessWidget {
  const _FloatingOrbs({required this.controller});

  final Animation<double> controller;

  static const _orbConfigs = [
    _OrbConfig(
      color: Color(0xFF60F2A3),
      offset: Offset(-150, -40),
      size: 18,
      phase: 0,
      brightness: 0.35,
    ),
    _OrbConfig(
      color: Color(0xFF46C57A),
      offset: Offset(150, -35),
      size: 20,
      phase: 0.35,
      brightness: 0.3,
    ),
    _OrbConfig(
      color: Color(0xFF86FFB3),
      offset: Offset(120, 70),
      size: 16,
      phase: 0.9,
      brightness: 0.4,
    ),
    _OrbConfig(
      color: Color(0xFF35D08D),
      offset: Offset(-130, 90),
      size: 14,
      phase: 1.6,
      brightness: 0.3,
    ),
    _OrbConfig(
      color: Color(0xFF94FFCD),
      offset: Offset(-30, -80),
      size: 12,
      phase: 2.4,
      brightness: 0.45,
    ),
    _OrbConfig(
      color: Color(0xFF5DE6B8),
      offset: Offset(0, 120),
      size: 13,
      phase: 3.05,
      brightness: 0.38,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return IgnorePointer(
          ignoring: true,
          child: Stack(
            children: [
              for (final orb in _orbConfigs)
                Positioned(
                  left:
                      (width / 2) +
                      orb.offset.dx +
                      math.sin((controller.value + orb.phase) * 2 * math.pi) *
                          8,
                  top:
                      180 +
                      orb.offset.dy +
                      math.cos((controller.value + orb.phase) * 2 * math.pi) *
                          8,
                  child: Container(
                    width: orb.size,
                    height: orb.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: orb.color.withValues(alpha: orb.brightness),
                      boxShadow: [
                        BoxShadow(
                          color: orb.color.withValues(alpha: orb.brightness),
                          blurRadius: 18,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.onLogin,
    required this.onRegister,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            spreadRadius: 6,
            blurRadius: 35,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inicia sesión',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tu acceso a todo lo que pasa en la UIS.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Correo institucional',
                hintText: 'tucuenta@correo.uis.edu.co',
              ),
              validator:
                  (value) =>
                      value != null && value.contains('@')
                          ? null
                          : 'Correo inválido',
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                hintText: 'Mínimo 6 caracteres',
              ),
              validator:
                  (value) =>
                      value != null && value.length >= 6
                          ? null
                          : 'Mínimo 6 caracteres',
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2AD382),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  shadowColor: const Color(0xFF2AD382).withValues(alpha: 0.4),
                  elevation: 6,
                ),
                onPressed: isLoading ? null : onLogin,
                child:
                    isLoading
                        ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Text(
                          'Ingresar',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: isLoading ? null : onRegister,
                child: const Text(
                  'Crear cuenta nueva',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: isLoading ? null : () {},
                child: const Text(
                  '¿Olvidaste tu contraseña?',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarConfig {
  const _AvatarConfig({
    required this.assetPath,
    required this.glowColor,
    required this.offset,
    required this.size,
  });

  final String assetPath;
  final Color glowColor;
  final Offset offset;
  final double size;
}

class _OrbConfig {
  const _OrbConfig({
    required this.color,
    required this.offset,
    required this.size,
    required this.phase,
    required this.brightness,
  });

  final Color color;
  final Offset offset;
  final double size;
  final double phase;
  final double brightness;
}
