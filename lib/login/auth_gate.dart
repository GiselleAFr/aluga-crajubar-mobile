import 'package:flutter/material.dart';

import '../home/home_page.dart';
import '../services/auth_service.dart';
import 'login/login.dart';

/// Primeira tela do app: decide entre a Home e o Login.
///
/// Se a pessoa marcou "Lembrar-me" da última vez e a sessão ainda vale, entra
/// direto na Home. Caso contrário, abre o Login.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _GateResult {
  const _GateResult({this.user, this.message});

  final AuthUser? user;
  final String? message;
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();
  late final Future<_GateResult> _future = _restore();

  Future<_GateResult> _restore() async {
    try {
      final user = await _authService.restoreSession();
      return _GateResult(user: user);
    } on AuthException catch (error) {
      return _GateResult(
        message: error.statusCode == 401
            ? 'Sua sessão expirou. Entre novamente.'
            : error.message,
      );
    } catch (_) {
      return const _GateResult();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_GateResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFFA83232)),
            ),
          );
        }

        final result = snapshot.data ?? const _GateResult();
        final user = result.user;

        if (user != null) return HomePage(user: user);

        return LoginPage(
          authService: _authService,
          initialMessage: result.message,
        );
      },
    );
  }
}