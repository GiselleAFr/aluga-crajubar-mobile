import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'models/landlord_address.dart';

/// Mapa para o locador tocar e marcar onde fica o imóvel.
/// Devolve o ponto escolhido (LatLng) ao fechar.
class LandlordLocationPickerPage extends StatefulWidget {
  const LandlordLocationPickerPage({
    super.key,
    required this.city,
    this.initial,
  });

  final String city;
  final LatLng? initial;

  @override
  State<LandlordLocationPickerPage> createState() =>
      _LandlordLocationPickerPageState();
}

class _LandlordLocationPickerPageState
    extends State<LandlordLocationPickerPage> {
  static const _vinho = Color(0xFFA83232);

  LatLng? _pin;

  @override
  void initState() {
    super.initState();
    _pin = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final centro =
        _pin ?? kCrajubarCities[widget.city] ?? kCrajubarCities.values.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Marcar localização'),
        backgroundColor: _vinho,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: centro,
              initialZoom: _pin == null ? 13 : 16,
              onTap: (_, ponto) => setState(() => _pin = ponto),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'br.alugacrajubar.mobile',
              ),
              if (_pin != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pin!,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        Icons.location_on,
                        color: _vinho,
                        size: 44,
                      ),
                    ),
                  ],
                ),
              RichAttributionWidget(
                attributions: [TextSourceAttribution('OpenStreetMap contributors')],
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_outlined, color: _vinho, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _pin == null
                          ? 'Toque no mapa para marcar onde fica o imóvel.'
                          : 'Local marcado. Toque em outro ponto para mudar.',
                      style: const TextStyle(fontSize: 13, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _pin == null
                  ? null
                  : () => Navigator.of(context).pop(_pin),
              style: FilledButton.styleFrom(
                backgroundColor: _vinho,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Confirmar localização',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}