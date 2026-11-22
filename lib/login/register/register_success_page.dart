import 'package:flutter/material.dart';

import '../../home/home_page.dart';
import '../../responsive_content.dart';
import '../../services/auth_service.dart';

/// Tela exibida depois que a conta é criada.
class RegisterSuccessPage extends StatelessWidget {
  const RegisterSuccessPage({super.key, required this.user});

  final AuthUser user;

  static const _vinho = Color(0xFFA83232);

  @override
  Widget build(BuildContext context) {
    final partes = user.name.trim().split(RegExp(r'\s+'));
    final primeiroNome = partes.first.isEmpty ? 'viajante' : partes.first;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ResponsiveContent(
              maxWidth: 480,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.5, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF6E3DE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 68,
                        color: _vinho,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Conta criada!',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Olá, $primeiroNome! Seu cadastro foi concluído e você '
                    'já está conectado.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _Beneficio(
                    icone: Icons.search,
                    titulo: 'Encontre hospedagens',
                    texto: 'Casas, apartamentos e pousadas no Crato, Juazeiro '
                        'do Norte e Barbalha.',
                  ),
                  const _Beneficio(
                    icone: Icons.event_available_outlined,
                    titulo: 'Solicite reservas',
                    texto: 'Escolha as datas e converse com o locador pelo '
                        'WhatsApp.',
                  ),
                  const _Beneficio(
                    icone: Icons.favorite_border,
                    titulo: 'Salve seus favoritos',
                    texto: 'Guarde os imóveis que você gostou para ver depois.',
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (_) => HomePage(user: user),
                        ),
                        (_) => false,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _vinho,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Começar a explorar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Tem um imóvel para alugar? Depois, em Perfil, toque em '
                    '"Tornar-se um Locador".',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black45, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Beneficio extends StatelessWidget {
  const _Beneficio({
    required this.icone,
    required this.titulo,
    required this.texto,
  });

  final IconData icone;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF6E3DE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icone, color: const Color(0xFFA83232), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}