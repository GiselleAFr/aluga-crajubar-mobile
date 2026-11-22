import 'package:flutter/material.dart';

import '../../home/models/property.dart';
import '../../reservation/reservation_pricing.dart';

/// Card do imóvel do locador. Mesmo tamanho e estilo dos cards de Buscar e
/// Favoritos, com a situação do imóvel e as ações de editar e excluir.
class LandlordPropertyCard extends StatelessWidget {
  const LandlordPropertyCard({
    super.key,
    required this.property,
    required this.imageHeight,
    required this.onEdit,
    required this.onDelete,
  });

  final Property property;
  final double imageHeight;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const _wine = Color(0xFFA83232);

  static String statusLabel(String? status) => switch (status) {
    'rented' => 'Alugado',
    'unavailable' => 'Indisponível',
    _ => 'Disponível',
  };

  Color get _statusColor => switch (property.status) {
    'rented' => const Color(0xFF315D9B),
    'unavailable' => const Color(0xFF666666),
    _ => const Color(0xFF26734D),
  };

  Widget _placeholder() => Container(
    height: imageHeight,
    width: double.infinity,
    color: const Color(0xFFE5DAD3),
    child: const Center(
      child: Icon(Icons.home_work_outlined, size: 35, color: _wine),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final imagem = property.imagem;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE8D8D1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              imagem == null || imagem.isEmpty
                  ? _placeholder()
                  : Image.network(imagem, webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      height: imageHeight,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(),
                    ),
              Positioned(
                top: 7,
                left: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .95),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel(property.status),
                    style: TextStyle(
                      color: _statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(
                  property.local,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 5),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(color: _wine, fontSize: 14),
                    children: [
                      TextSpan(
                        text: ReservationPricing.formatarMoeda(property.preco),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(
                        text: ' ${property.periodoPreco}',
                        style: const TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(
                      width: 30,
                      height: 23,
                      child: IconButton(
                        onPressed: onDelete,
                        tooltip: 'Excluir imóvel',
                        padding: EdgeInsets.zero,
                        iconSize: 19,
                        color: _wine,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SizedBox(
                        height: 23,
                        child: ElevatedButton(
                          onPressed: onEdit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _wine,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: const Text(
                            'Editar',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}