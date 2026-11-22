import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../home/models/property.dart';
import '../responsive_content.dart';
import '../shared/flow_header.dart';
import '../utils/form_scroll.dart';
import 'landlord_location_picker_page.dart';
import 'landlord_property_photos_page.dart';
import 'models/landlord_address.dart';

/// Etapa 1 do cadastro de imóvel: endereço e localização.
/// Devolve o [Property] criado quando o cadastro termina.
class LandlordPropertyAddressPage extends StatefulWidget {
  const LandlordPropertyAddressPage({super.key});

  @override
  State<LandlordPropertyAddressPage> createState() =>
      _LandlordPropertyAddressPageState();
}

class _LandlordPropertyAddressPageState
    extends State<LandlordPropertyAddressPage> {
  static const _wine = Color(0xFFA83232);
  static const _almond = Color(0xFFE8BDBD);
  static const _muted = Color(0xFF666666);

  final _formKey = GlobalKey<FormState>();
  final _neighborhoodController = TextEditingController();
  final _streetController = TextEditingController();
  final _numberController = TextEditingController();
  final _complementController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  String? _city;
  bool _noNumber = false;

  @override
  void dispose() {
    _neighborhoodController.dispose();
    _streetController.dispose();
    _numberController.dispose();
    _complementController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório' : null;

  double? _parseCoord(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  /// Coordenadas digitadas ou marcadas no mapa (só se as duas forem válidas).
  LatLng? get _coords {
    final lat = _parseCoord(_latController.text);
    final lng = _parseCoord(_lngController.text);
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  String? _validateLat(String? value) {
    final lat = (value ?? '').trim();
    final lng = _lngController.text.trim();
    if (lat.isEmpty && lng.isEmpty) return null;
    if (lat.isEmpty) return 'Informe a latitude';
    final n = _parseCoord(lat);
    return n == null || n < -90 || n > 90
        ? 'Latitude deve estar entre -90 e 90'
        : null;
  }

  String? _validateLng(String? value) {
    final lng = (value ?? '').trim();
    final lat = _latController.text.trim();
    if (lat.isEmpty && lng.isEmpty) return null;
    if (lng.isEmpty) return 'Informe a longitude';
    final n = _parseCoord(lng);
    return n == null || n < -180 || n > 180
        ? 'Longitude deve estar entre -180 e 180'
        : null;
  }

  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, color: _wine, size: 19),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: _almond),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: _almond),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: Color(0xFFEFE5E0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: const BorderSide(color: _wine, width: 1.5),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: _wine,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Future<void> _pickLocation() async {
    final city = _city;
    if (city == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha a cidade primeiro.')),
      );
      return;
    }

    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (_) => LandlordLocationPickerPage(city: city, initial: _coords),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      _latController.text = result.latitude.toStringAsFixed(6);
      _lngController.text = result.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => scrollToFirstFormError(_formKey),
      );
      return;
    }

    final coords = _coords;
    final address = LandlordAddress(
      city: _city!,
      neighborhood: _neighborhoodController.text.trim(),
      street: _streetController.text.trim(),
      number: _noNumber ? 's/n' : _numberController.text.trim(),
      complement: _complementController.text.trim(),
      latitude: coords?.latitude,
      longitude: coords?.longitude,
    );

    final created = await Navigator.of(context).push<Property>(
      MaterialPageRoute<Property>(
        builder: (_) => LandlordPropertyPhotosPage(address: address),
      ),
    );
    if (created != null && mounted) Navigator.of(context).pop(created);
  }

  Widget _buildMapTile() {
    final marked = _coords != null;

    return Material(
      color: marked ? const Color(0xFFF0F8F2) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: _pickLocation,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: marked ? const Color(0xFF26734D) : _almond,
            ),
          ),
          child: Row(
            children: [
              Icon(
                marked ? Icons.check_circle_outline : Icons.map_outlined,
                color: marked ? const Color(0xFF26734D) : _wine,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      marked ? 'Localização marcada' : 'Marcar no mapa',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      marked
                          ? 'Toque para ver ou alterar o ponto.'
                          : 'Opcional, mas ajuda os hóspedes a encontrar o imóvel.',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoordinates() {
    final formatter = TextInputFormatter.withFunction(
      (oldValue, newValue) => RegExp(r'^-?\d*([.,]\d{0,7})?$').hasMatch(newValue.text)
          ? newValue
          : oldValue,
    );
    const keyboard = TextInputType.numberWithOptions(decimal: true, signed: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ou informe as coordenadas (opcional)',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Para descobrir, pesquise o endereço do imóvel no Google junto com '
          'as palavras "latitude e longitude" e cole os valores aqui.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Latitude'),
                  TextFormField(
                    controller: _latController,
                    keyboardType: keyboard,
                    inputFormatters: [formatter],
                    validator: _validateLat,
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration('-7.213000'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Longitude'),
                  TextFormField(
                    controller: _lngController,
                    keyboardType: keyboard,
                    inputFormatters: [formatter],
                    validator: _validateLng,
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration('-39.315300'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const FlowHeader(
            titulo: 'Cadastre seu imóvel',
            subtitulo: 'Informe onde ele fica',
            etapa: 'Etapa 1 de 3',
          ),
          Expanded(
            child: SingleChildScrollView(
              child: ResponsiveContent(
                maxWidth: 560,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
                child: Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _almond),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Endereço do imóvel',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Quanto mais completo, mais fácil para o hóspede '
                          'chegar ao imóvel.',
                          style: TextStyle(color: _muted, fontSize: 13, height: 1.3),
                        ),
                        const SizedBox(height: 20),
                        _label('Cidade'),
                        DropdownButtonFormField<String>(
                          initialValue: _city,
                          decoration: _decoration(
                            'Escolha a cidade',
                            icon: Icons.location_city_outlined,
                          ),
                          items: [
                            for (final city in kCrajubarCities.keys)
                              DropdownMenuItem(value: city, child: Text(city)),
                          ],
                          validator: (value) =>
                              value == null ? 'Escolha a cidade' : null,
                          onChanged: (value) => setState(() => _city = value),
                        ),
                        const SizedBox(height: 16),
                        _label('Bairro'),
                        TextFormField(
                          controller: _neighborhoodController,
                          textCapitalization: TextCapitalization.words,
                          validator: _required,
                          decoration: _decoration('Digite o bairro', icon: Icons.map_outlined),
                        ),
                        const SizedBox(height: 16),
                        _label('Rua'),
                        TextFormField(
                          controller: _streetController,
                          textCapitalization: TextCapitalization.words,
                          validator: _required,
                          decoration: _decoration('Digite a rua', icon: Icons.alt_route),
                        ),
                        const SizedBox(height: 16),
                        _label('Número'),
                        TextFormField(
                          controller: _numberController,
                          enabled: !_noNumber,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (value) => _noNumber ? null : _required(value),
                          decoration: _decoration(
                            _noNumber ? 'Sem número' : 'Somente números',
                          ),
                        ),
                        CheckboxListTile(
                          value: _noNumber,
                          onChanged: (value) =>
                              setState(() => _noNumber = value ?? false),
                          title: const Text(
                            'Imóvel sem número (s/n)',
                            style: TextStyle(fontSize: 13),
                          ),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: _wine,
                        ),
                        const SizedBox(height: 8),
                        _label('Complemento (opcional)'),
                        TextFormField(
                          controller: _complementController,
                          decoration: _decoration('Bloco, apto, andar...'),
                        ),
                        const SizedBox(height: 22),
                        _buildMapTile(),
                        const SizedBox(height: 20),
                        _buildCoordinates(),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 50,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}