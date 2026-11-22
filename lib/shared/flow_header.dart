import 'package:flutter/material.dart';

import '../responsive_content.dart';

/// Cabeçalho das telas de fluxo (cadastro de imóvel, tornar-se locador...).
/// O botão de voltar fica ao lado do título, como nos demais cabeçalhos.
class FlowHeader extends StatelessWidget {
  const FlowHeader({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.etapa,
    this.onVoltar,
  });

  final String titulo;
  final String subtitulo;

  /// Ex.: "Etapa 1 de 3".
  final String? etapa;
  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 18, 22, 24),
      decoration: const BoxDecoration(
        color: Color(0xFFA83232),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: ResponsiveContent(
        maxWidth: 1200,
        child: Row(
          children: [
            IconButton(
              onPressed: onVoltar ?? () => Navigator.of(context).maybePop(),
              tooltip: 'Voltar',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                foregroundColor: Colors.white,
                fixedSize: const Size(42, 42),
              ),
              icon: const Icon(Icons.arrow_back, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (etapa != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        etapa!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  Text(
                    titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitulo,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}