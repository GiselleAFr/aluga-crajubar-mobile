import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../home/models/property.dart';
import '../responsive_content.dart';
import '../services/landlord_service.dart';
import '../shared/flow_header.dart';
import 'landlord_property_details_page.dart';
import 'models/landlord_address.dart';

/// Etapa 2 do cadastro de imóvel: fotos.
class LandlordPropertyPhotosPage extends StatefulWidget {
  const LandlordPropertyPhotosPage({
    super.key,
    required this.address,
    this.onPickFiles,
  });

  final LandlordAddress address;
  final Future<List<PickedPhoto>?> Function(int remaining)? onPickFiles;

  @override
  State<LandlordPropertyPhotosPage> createState() =>
      _LandlordPropertyPhotosPageState();
}

class _LandlordPropertyPhotosPageState
    extends State<LandlordPropertyPhotosPage> {
  static const _wine = Color(0xFFA83232);
  static const _almond = Color(0xFFE8BDBD);
  static const _soft = Color(0xFFFDECEC);
  static const _maxPhotos = 10;
  static const _maxBytes = 10 * 1024 * 1024;

  final List<PickedPhoto> _photos = [];
  int _mainPhotoIndex = 0;
  bool _isPicking = false;

  Future<List<PickedPhoto>?> _pickImages(int remaining) async {
    final selected = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Imagens', extensions: ['jpg', 'jpeg', 'png']),
      ],
    );

    final photos = <PickedPhoto>[];
    var skipped = 0;
    for (final file in selected) {
      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes > _maxBytes) {
        skipped++;
        continue;
      }
      photos.add(PickedPhoto(name: file.name, bytes: bytes));
    }
    if (skipped > 0 && mounted) {
      _showMessage('$skipped imagem(ns) acima de 10 MB foi(ram) ignorada(s).');
    }
    return photos;
  }

  Future<void> _addImages() async {
    if (_isPicking || _photos.length >= _maxPhotos) return;

    setState(() => _isPicking = true);
    try {
      final remaining = _maxPhotos - _photos.length;
      final picked =
          await (widget.onPickFiles?.call(remaining) ?? _pickImages(remaining));
      if (!mounted || picked == null || picked.isEmpty) return;

      setState(() => _photos.addAll(picked.take(remaining)));

      if (picked.length > remaining) {
        _showMessage('É possível adicionar no máximo $_maxPhotos fotos.');
      }
    } on PlatformException catch (error) {
      debugPrint('Não foi possível selecionar as fotos: ${error.message}');
      if (mounted) {
        _showMessage('Não foi possível acessar as fotos do dispositivo.');
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photos.removeAt(index);
      if (_photos.isEmpty || _mainPhotoIndex == index) {
        _mainPhotoIndex = 0;
      } else if (_mainPhotoIndex > index) {
        _mainPhotoIndex--;
      }
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _continue() async {
    if (_photos.isEmpty) {
      _showMessage('Adicione ao menos uma foto para continuar.');
      return;
    }

    final created = await Navigator.of(context).push<Property>(
      MaterialPageRoute<Property>(
        builder: (_) => LandlordPropertyDetailsPage(
          address: widget.address,
          photos: List.unmodifiable(_photos),
          mainPhotoIndex: _mainPhotoIndex,
        ),
      ),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  Widget _dashedBorder({required Widget child, required double radius}) =>
      CustomPaint(
        foregroundPainter: _DashedBorderPainter(color: _almond, radius: radius),
        child: child,
      );

  Widget _buildUploadTarget({required bool compact}) {
    final isFull = _photos.length >= _maxPhotos;
    return Semantics(
      button: true,
      label: 'Adicionar imagens',
      child: InkWell(
        onTap: isFull || _isPicking ? null : _addImages,
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        child: _dashedBorder(
          radius: compact ? 16 : 20,
          child: Container(
            height: compact ? 138 : 104,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(compact ? 16 : 20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: compact ? 32 : 48,
                  height: compact ? 32 : 48,
                  decoration: const BoxDecoration(
                    color: _soft,
                    shape: BoxShape.circle,
                  ),
                  child: _isPicking && !compact
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          compact ? Icons.add : Icons.photo_camera_outlined,
                          color: _wine,
                          size: compact ? 20 : 24,
                        ),
                ),
                SizedBox(height: compact ? 5 : 10),
                Text(
                  compact ? 'Adicionar' : 'Adicionar imagens',
                  style: TextStyle(
                    color: compact ? _wine : const Color(0xFF1A1A1A),
                    fontSize: compact ? 11 : 14,
                    fontWeight: compact ? FontWeight.w600 : FontWeight.w700,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 3),
                  const Text(
                    'JPG ou PNG • até 10 fotos',
                    style: TextStyle(color: Color(0xFF666666), fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(int index, double width) {
    final isMain = index == _mainPhotoIndex;

    return SizedBox(
      key: ValueKey('property-photo-$index'),
      width: width,
      height: 138,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(_photos[index].bytes, fit: BoxFit.cover),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.white.withValues(alpha: 0.92),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: () => _removePhoto(index),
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
              child: isMain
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
                      onPressed: () => setState(() => _mainPhotoIndex = index),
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

  Widget _buildGallery() => LayoutBuilder(
    builder: (context, constraints) {
      final itemWidth = (constraints.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 16,
        children: [
          for (var index = 0; index < _photos.length; index++)
            _buildPhotoCard(index, itemWidth),
          if (_photos.length < _maxPhotos)
            SizedBox(width: itemWidth, child: _buildUploadTarget(compact: true)),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const FlowHeader(
            titulo: 'Fotos do imóvel',
            subtitulo: 'Mostre os melhores detalhes',
            etapa: 'Etapa 2 de 3',
          ),
          Expanded(
            child: SingleChildScrollView(
              child: ResponsiveContent(
                maxWidth: 560,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'SUAS FOTOS',
                      style: TextStyle(
                        color: _wine,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${_photos.length} de $_maxPhotos',
                      style: const TextStyle(
                        color: Color(0xFF666666),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildUploadTarget(compact: false),
                    if (_photos.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildGallery(),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lightbulb_outline, color: _wine, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Use fotos claras e horizontais. A foto principal '
                              'é a capa do anúncio.',
                              style: TextStyle(
                                color: Color(0xFF666666),
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _almond)),
        ),
        child: SizedBox(
          height: 50,
          width: double.infinity,
          child: FilledButton(
            onPressed: _continue,
            style: FilledButton.styleFrom(
              backgroundColor: _wine,
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Continuar',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 5).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color || radius != oldDelegate.radius;
}