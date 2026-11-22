import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../home/models/property.dart';
import '../responsive_content.dart';
import '../services/landlord_service.dart';
import '../shared/flow_header.dart';
import '../utils/form_scroll.dart';
import 'landlord_location_picker_page.dart';
import 'models/landlord_address.dart';

/// Edita o endereço e a localização de um imóvel já cadastrado.
class LandlordLocationEditPage extends StatefulWidget {
  const LandlordLocationEditPage({
    super.key,
    required this.property,
    required this.onChanged,
  });

  final Property property;
  final ValueChanged<Property> onChanged;

  @override
  State<LandlordLocationEditPage> createState() =>
      _LandlordLocationEditPageState();
}

class _LandlordLocationEditPageState extends State<LandlordLocationEditPage> {
  static const _wine = Color(0xFFA83232);
  static const _almond = Color(0xFFE8BDBD);
  static const _muted = Color(0xFF666666);

  final LandlordService _service = LandlordService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _neighborhood;
  late final TextEditingController _address;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  String? _city;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.property;
    _city = p.cidade;
    _neighborhood = TextEditingController(text: p.bairro ?? '');
    _address = TextEditingController(text: p.endereco ?? '');
    _lat = TextEditingController(text: p.latitude?.toString() ?? '');
    _lng = TextEditingController(text: p.longitude?.toString() ?? '');
  }

  @override
  void dispose() {
    _neighborhood.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    _service.close();
    super.dispose();
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;

  double? _coord(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  LatLng? get _coords {
    final lat = _coord(_lat.text);
    final lng = _coord(_lng.text);
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  String? _validateLat(String? v) {
    final lat = (v ?? '').trim();
    if (lat.isEmpty && _lng.text.trim().isEmpty) return null;
    if (lat.isEmpty) return 'Informe a latitude';
    final n = _coord(lat);
    return n == null || n < -90 || n > 90 ? 'Entre -90 e 90' : null;
  }

  String? _validateLng(String? v) {
    final lng = (v ?? '').trim();
    if (lng.isEmpty && _lat.text.trim().isEmpty) return null;
    if (lng.isEmpty) return 'Informe a longitude';
    final n = _coord(lng);
    return n == null || n < -180 || n > 180 ? 'Entre -180 e 180' : null;
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: _almond),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: _almond),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: _wine, width: 1.5),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(color: _wine, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );

  Future<void> _pickOnMap() async {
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
      _lat.text = result.latitude.toStringAsFixed(6);
      _lng.text = result.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => scrollToFirstFormError(_formKey),
      );
      return;
    }

    setState(() => _saving = true);
    final coords = _coords;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final updated = await _service.updateProperty(widget.property.id, {
        'cidade': _city,
        'bairro': _neighborhood.text.trim(),
        'endereco': _address.text.trim(),
        'latitude': coords?.latitude,
        'longitude': coords?.longitude,
      });
      if (!mounted) return;
      widget.onChanged(updated);
      messenger.showSnackBar(
        const SnackBar(content: Text('Localização atualizada.')),
      );
      Navigator.of(context).pop();
    } on LandlordApiException catch (error) {
      _fail(error.fieldErrors.values.firstOrNull ?? error.message);
    } catch (_) {
      _fail('Não foi possível salvar. Tente novamente.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.property.cidade;
    final cities = [
      ...kCrajubarCities.keys,
      if (current != null && current.isNotEmpty && !kCrajubarCities.containsKey(current))
        current,
    ];
    final marked = _coords != null;
    const keyboard = TextInputType.numberWithOptions(decimal: true, signed: true);
    final formatter = TextInputFormatter.withFunction(
      (oldValue, newValue) => RegExp(r'^-?\d*([.,]\d{0,7})?$').hasMatch(newValue.text)
          ? newValue
          : oldValue,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const FlowHeader(
              titulo: 'Localização',
              subtitulo: 'Endereço e ponto no mapa do imóvel',
            ),
            Expanded(
              child: SingleChildScrollView(
                child: ResponsiveContent(
                  maxWidth: 560,
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label('Cidade'),
                        DropdownButtonFormField<String>(
                          initialValue: _city,
                          decoration: _decoration('Escolha a cidade'),
                          items: [
                            for (final c in cities)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          validator: (v) => v == null ? 'Escolha a cidade' : null,
                          onChanged: (v) => setState(() => _city = v),
                        ),
                        const SizedBox(height: 16),
                        _label('Bairro'),
                        TextFormField(
                          controller: _neighborhood,
                          textCapitalization: TextCapitalization.words,
                          validator: _required,
                          decoration: _decoration('Digite o bairro'),
                        ),
                        const SizedBox(height: 16),
                        _label('Endereço (rua, número e complemento)'),
                        TextFormField(
                          controller: _address,
                          textCapitalization: TextCapitalization.words,
                          validator: _required,
                          decoration: _decoration('Ex.: Rua das Flores, 123 - apto 2'),
                        ),
                        const SizedBox(height: 22),
                        Material(
                          color: marked ? const Color(0xFFF0F8F2) : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            onTap: _pickOnMap,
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
                                    child: Text(
                                      marked
                                          ? 'Localização marcada. Toque para alterar.'
                                          : 'Marcar no mapa (opcional)',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right, color: _muted),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Ou informe as coordenadas (opcional)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Pesquise o endereço no Google junto com "latitude e '
                          'longitude" e cole os valores aqui.',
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
                                    controller: _lat,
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
                                    controller: _lng,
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
                        const SizedBox(height: 26),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: _wine,
                              shape: const StadiumBorder(),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Salvar localização',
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
          ],
        ),
      ),
    );
  }
}