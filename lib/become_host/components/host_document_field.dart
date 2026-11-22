import 'package:flutter/material.dart';

import '../../services/landlord_service.dart';

/// Campo de envio de foto do documento (frente ou verso).
class HostDocumentField extends StatelessWidget {
  const HostDocumentField({
    super.key,
    required this.label,
    required this.file,
    required this.onPick,
    required this.onRemove,
    this.hasError = false,
  });

  final String label;
  final PickedPhoto? file;
  final VoidCallback onPick;
  final VoidCallback onRemove;
  final bool hasError;

  static const _vinho = Color(0xFFA83232);

  @override
  Widget build(BuildContext context) {
    final selecionado = file != null;
    final corBorda = hasError && !selecionado
        ? Theme.of(context).colorScheme.error
        : const Color(0xFFE8BDBD);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corBorda, width: hasError && !selecionado ? 1.5 : 1),
          ),
          child: Row(
            children: [
              if (selecionado)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    file!.bytes,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.upload_file_outlined, color: _vinho),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selecionado ? file!.name : label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selecionado
                          ? 'Toque para trocar a imagem'
                          : 'JPG ou PNG • até 10 MB',
                      style: TextStyle(
                        fontSize: 12,
                        color: hasError && !selecionado
                            ? Theme.of(context).colorScheme.error
                            : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              if (selecionado)
                IconButton(
                  onPressed: onRemove,
                  tooltip: 'Remover imagem',
                  icon: const Icon(Icons.close, color: _vinho, size: 20),
                ),
            ],
          ),
        ),
      ),
    );
  }
}