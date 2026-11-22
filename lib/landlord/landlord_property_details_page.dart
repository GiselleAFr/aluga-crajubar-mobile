import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../home/models/property.dart';
import '../responsive_content.dart';
import '../services/landlord_service.dart';
import '../shared/flow_header.dart';
import '../utils/form_scroll.dart';
import 'landlord_location_edit_page.dart';
import 'landlord_photos_manager_page.dart';
import 'models/landlord_address.dart';

/// Etapa 3 do cadastro de imóvel (detalhes) ou edição de um imóvel existente.
/// Devolve o [Property] salvo ao fechar.
class LandlordPropertyDetailsPage extends StatefulWidget {
  const LandlordPropertyDetailsPage({
    super.key,
    this.address,
    this.photos = const [],
    this.mainPhotoIndex = 0,
    this.initialProperty,
    this.onChanged,
  }) : assert(address != null || initialProperty != null);

  final LandlordAddress? address;
  final List<PickedPhoto> photos;
  final int mainPhotoIndex;
  final Property? initialProperty;

  /// Chamado quando fotos ou localização são alteradas na edição.
  final ValueChanged<Property>? onChanged;

  @override
  State<LandlordPropertyDetailsPage> createState() =>
      _LandlordPropertyDetailsPageState();
}

class _LandlordPropertyDetailsPageState
    extends State<LandlordPropertyDetailsPage> {
  static const _wine = Color(0xFFA83232);
  static const _almond = Color(0xFFE8BDBD);
  static const _muted = Color(0xFF666666);

  static const _tipos = <(String, String)>[
    ('casa', 'Casa'),
    ('apartamento', 'Apartamento'),
    ('quarto', 'Quarto'),
    ('pousada', 'Pousada'),
    ('kitnet', 'Kitnet'),
    ('comercial', 'Comercial'),
    ('terreno', 'Terreno'),
    ('outro', 'Outro'),
  ];

  static const _statuses = <(String, String)>[
    ('available', 'Disponível'),
    ('rented', 'Alugado'),
    ('unavailable', 'Indisponível'),
  ];

  final LandlordService _service = LandlordService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _rooms;
  late final TextEditingController _bathrooms;
  late final TextEditingController _area;

  String _tipo = 'casa';
  String _modalidade = 'diaria';
  String _status = 'available';
  bool _saving = false;

  /// Última versão do imóvel (muda ao editar fotos ou localização).
  Property? _current;

  bool get _isEditing => widget.initialProperty != null;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProperty;
    _current = p;
    _name = TextEditingController(text: p?.nome ?? '');
    _description = TextEditingController(text: p?.descricao ?? '');
    _price = TextEditingController(
      text: p == null ? '' : p.preco.toStringAsFixed(2).replaceAll('.', ','),
    );
    _rooms = TextEditingController(text: '${p?.quartos ?? 1}');
    _bathrooms = TextEditingController(text: '${p?.banheiros ?? 1}');
    _area = TextEditingController(
      text: p?.area == null ? '' : p!.area!.toStringAsFixed(2).replaceAll('.', ','),
    );

    if (p != null) {
      _tipo = _tipos.any((t) => t.$1 == p.tipo) ? p.tipo : 'outro';
      _modalidade = p.periodoLocacao == 'mensal' ? 'mensal' : 'diaria';
      _status = _statuses.any((s) => s.$1 == p.status) ? p.status! : 'available';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _rooms.dispose();
    _bathrooms.dispose();
    _area.dispose();
    _service.close();
    super.dispose();
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;

  double? _number(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  String? _validatePrice(String? v) {
    final error = _required(v);
    if (error != null) return error;
    final price = _number(v!);
    return price == null || price <= 0 ? 'Informe um preço maior que zero' : null;
  }

  String? _validateCount(String? v) {
    final error = _required(v);
    if (error != null) return error;
    return int.tryParse(v!.trim()) == null ? 'Informe um número' : null;
  }

  InputDecoration _decoration(String hint, {String? prefixText}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _muted, fontSize: 14),
        prefixText: prefixText,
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

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 14),
    child: Text(
      text,
      style: const TextStyle(color: _wine, fontSize: 14, fontWeight: FontWeight.w800),
    ),
  );

  Widget _dropdown(
    String label,
    String value,
    List<(String, String)> options,
    ValueChanged<String> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(label),
      DropdownButtonFormField<String>(
        initialValue: value,
        decoration: _decoration(''),
        items: [
          for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2)),
        ],
        onChanged: (v) {
          if (v != null) setState(() => onChanged(v));
        },
      ),
    ],
  );

  void _changed(Property updated) {
    setState(() => _current = updated);
    widget.onChanged?.call(updated);
  }

  Future<void> _openPhotos() async {
    final property = _current;
    if (property == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            LandlordPhotosManagerPage(property: property, onChanged: _changed),
      ),
    );
  }

  Future<void> _openLocation() async {
    final property = _current;
    if (property == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            LandlordLocationEditPage(property: property, onChanged: _changed),
      ),
    );
  }

  Widget _manageTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _almond),
          ),
          child: Row(
            children: [
              Icon(icon, color: _wine),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 12, color: _muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    ),
  );

  Map<String, dynamic> _commonPayload() => {
    'titulo': _name.text.trim(),
    'descricao': _description.text.trim(),
    'tipo': _tipo,
    'periodo_locacao': _modalidade,
    'preco': _number(_price.text),
    'quartos': int.parse(_rooms.text.trim()),
    'banheiros': int.parse(_bathrooms.text.trim()),
    'status': _status,
  };

  Future<Property> _create() async {
    final address = widget.address!;
    Property? created;
    try {
      created = await _service.createProperty({
        ..._commonPayload(),
        'finalidade': 'aluguel',
        if (_number(_area.text) != null) 'area': _number(_area.text),
        'cidade': address.city,
        'bairro': address.neighborhood,
        'endereco': address.endereco,
        if (address.hasCoordinates) 'latitude': address.latitude,
        if (address.hasCoordinates) 'longitude': address.longitude,
      });

      var result = created;
      if (widget.photos.isNotEmpty) {
        result = await _service.uploadPhotos(created.id, widget.photos);
        final main = widget.mainPhotoIndex;
        if (main > 0 && main < result.fotos.length) {
          result = await _service.setCover(created.id, result.fotos[main].id);
        }
      }
      return result;
    } catch (_) {
      // Se o imóvel foi criado mas as fotos falharam, desfaz para não deixar
      // um anúncio incompleto.
      if (created != null) {
        try {
          await _service.deleteProperty(created.id);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<Property> _update() => _service.updateProperty(
    widget.initialProperty!.id,
    {..._commonPayload(), 'area': _number(_area.text)},
  );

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
    try {
      final result = _isEditing ? await _update() : await _create();
      if (!mounted) return;
      Navigator.of(context).pop(result);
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          FlowHeader(
            titulo: _isEditing ? 'Editar imóvel' : 'Detalhes do imóvel',
            subtitulo: _isEditing
                ? 'Atualize as informações do anúncio'
                : 'Conte o que torna sua hospedagem especial',
            etapa: _isEditing ? null : 'Etapa 3 de 3',
          ),
          Expanded(
            child: SingleChildScrollView(
              child: ResponsiveContent(
                maxWidth: 560,
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section('SOBRE O IMÓVEL'),
                      _label('Nome do imóvel'),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        validator: _required,
                        decoration: _decoration('Ex.: Casa com piscina no Centro'),
                      ),
                      const SizedBox(height: 16),
                      _label('Descrição'),
                      TextFormField(
                        controller: _description,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        validator: _required,
                        decoration: _decoration(
                          'Descreva os espaços, diferenciais e comodidades...',
                        ),
                      ),
                      const SizedBox(height: 16),
                      _dropdown('Tipo do imóvel', _tipo, _tipos, (v) => _tipo = v),
                      _section('PREÇO'),
                      _label('Cobrança'),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'diaria', label: Text('Por diária')),
                          ButtonSegment(value: 'mensal', label: Text('Por mês')),
                        ],
                        selected: {_modalidade},
                        showSelectedIcon: false,
                        onSelectionChanged: (s) =>
                            setState(() => _modalidade = s.first),
                      ),
                      const SizedBox(height: 16),
                      _label(_modalidade == 'diaria' ? 'Preço por diária' : 'Preço por mês'),
                      TextFormField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          TextInputFormatter.withFunction(
                            (oldValue, newValue) =>
                                RegExp(r'^\d*([,.]\d{0,2})?$').hasMatch(newValue.text)
                                ? newValue
                                : oldValue,
                          ),
                        ],
                        validator: _validatePrice,
                        decoration: _decoration('Ex.: 350,00', prefixText: 'R\$ '),
                      ),
                      _section('CARACTERÍSTICAS'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Quartos'),
                                TextFormField(
                                  controller: _rooms,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  validator: _validateCount,
                                  decoration: _decoration('0'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Banheiros'),
                                TextFormField(
                                  controller: _bathrooms,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  validator: _validateCount,
                                  decoration: _decoration('0'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _label('Área em m² (opcional)'),
                      TextFormField(
                        controller: _area,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          TextInputFormatter.withFunction(
                            (oldValue, newValue) =>
                                RegExp(r'^\d*([,.]\d{0,2})?$').hasMatch(newValue.text)
                                ? newValue
                                : oldValue,
                          ),
                        ],
                        decoration: _decoration('Ex.: 120'),
                      ),
                      if (_isEditing) ...[
                        _section('FOTOS E LOCALIZAÇÃO'),
                        _manageTile(
                          Icons.photo_library_outlined,
                          'Fotos do imóvel',
                          '${_current?.fotos.length ?? 0} de 10 fotos',
                          _openPhotos,
                        ),
                        _manageTile(
                          Icons.location_on_outlined,
                          'Localização',
                          _current?.hasCoordinates == true
                              ? 'Endereço e ponto no mapa'
                              : 'Endereço (sem ponto no mapa)',
                          _openLocation,
                        ),
                      ],
                      _section('DISPONIBILIDADE'),
                      _dropdown('Situação do imóvel', _status, _statuses, (v) => _status = v),
                      const SizedBox(height: 8),
                      const Text(
                        'Só imóveis "Disponíveis" aparecem na busca e recebem reservas.',
                        style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
                      ),
                      const SizedBox(height: 28),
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
                              : Text(
                                  _isEditing ? 'Salvar alterações' : 'Concluir cadastro',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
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