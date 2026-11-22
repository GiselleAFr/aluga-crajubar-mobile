import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../home/models/property.dart';
import '../responsive_content.dart';
import '../services/landlord_service.dart';
import '../shared/flow_header.dart';

/// Gerencia as fotos de um imóvel já cadastrado. Cada ação (adicionar,
/// remover, trocar a principal) é gravada na hora.
class LandlordPhotosManagerPage extends StatefulWidget {
  const LandlordPhotosManagerPage({
    super.key,
    required this.property,
    required this.onChanged,
  });

  final Property property;

  /// Chamado a cada alteração, com o imóvel atualizado.
  final ValueChanged<Property> onChanged;

  @override
  State<LandlordPhotosManagerPage> createState() =>
      _LandlordPhotosManagerPageState();
}

class _LandlordPhotosManagerPageState extends State<LandlordPhotosManagerPage> {
  static const _wine = Color(0xFFA83232);
  static const _almond = Color(0xFFE8BDBD);
  static const _soft = Color(0xFFFDECEC);
  static const _maxPhotos = 10;
  static const _maxBytes = 10 * 1024 * 1024;

  final LandlordService _service = LandlordService();
  late Property _property = widget.property;
  bool _busy = false;

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _fail(String text) {
    if (!mounted) return;
    setState(() => _busy = false);
    _message(text);
  }

  Future<void> _run(Future<Property> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        _property = updated;
        _busy = false;
      });
      widget.onChanged(updated);
      _message(success);
    } on LandlordApiException catch (error) {
      _fail(error.fieldErrors.values.firstOrNull ?? error.message);
    } catch (_) {
      _fail('Não foi possível concluir. Tente novamente.');
    }
  }

  Future<void> _add() async {
    final remaining = _maxPhotos - _property.fotos.length;
    if (remaining <= 0) {
      _message('O imóvel já tem $_maxPhotos fotos.');
      return;
    }

    final photos = <PickedPhoto>[];
    try {
      final selected = await openFiles(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Imagens', extensions: ['jpg', 'jpeg', 'png']),
        ],
      );
      if (selected.isEmpty) return;

      var skipped = 0;
      for (final file in selected.take(remaining)) {
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > _maxBytes) {
          skipped++;
          continue;
        }
        photos.add(PickedPhoto(name: file.name, bytes: bytes));
      }
      if (skipped > 0 && mounted) {
        _message('$skipped imagem(ns) acima de 10 MB foi(ram) ignorada(s).');
      }
    } catch (_) {
      if (mounted) _message('Não foi possível abrir as imagens.');
      return;
    }

    if (photos.isEmpty || !mounted) return;
    await _run(
      () => _service.uploadPhotos(_property.id, photos),
      'Fotos adicionadas.',
    );
  }

  Future<void> _delete(PropertyPhoto photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover foto?'),
        content: const Text('Essa foto será excluída do anúncio.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _wine),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run(
      () => _service.deletePhoto(_property.id, photo.id),
      'Foto removida.',
    );
  }

  Widget _photoCard(PropertyPhoto photo, double width) {
    return SizedBox(
      width: width,
      height: 138,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(photo.url, webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFFE5DAD3),
                child: const Icon(Icons.broken_image_outlined, color: _wine),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: _busy ? null : () => _delete(photo),
                  tooltip: 'Remover foto',
                  constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close, color: _wine, size: 18),
                ),
              ),
            ),
            Positioned(
              left: 8,
              bottom: 8,
              child: photo.isCover
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: _soft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '★  Foto principal',
                        style: TextStyle(
                          color: _wine,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : TextButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => _service.setCover(_property.id, photo.id),
                              'Foto principal atualizada.',
                            ),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.92),
                        foregroundColor: _wine,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Definir como principal',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addTile(double width) {
    return SizedBox(
      width: width,
      height: 138,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: _busy ? null : _add,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _almond),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _soft,
                  child: Icon(Icons.add, color: _wine, size: 20),
                ),
                SizedBox(height: 6),
                Text(
                  'Adicionar',
                  style: TextStyle(color: _wine, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = _property.fotos;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FlowHeader(
              titulo: 'Fotos do imóvel',
              subtitulo: '${photos.length} de $_maxPhotos fotos',
            ),
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    child: ResponsiveContent(
                      maxWidth: 560,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = (constraints.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 16,
                                children: [
                                  for (final photo in photos) _photoCard(photo, width),
                                  if (photos.length < _maxPhotos) _addTile(width),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'As mudanças são salvas na hora. A foto principal é a '
                            'capa do anúncio.',
                            style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_busy)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.white.withValues(alpha: 0.6),
                        child: const Center(
                          child: CircularProgressIndicator(color: _wine),
                        ),
                      ),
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