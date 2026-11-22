import 'package:flutter/material.dart';

import '../home/components/home_navigation.dart';
import '../home/models/property.dart';
import '../responsive_content.dart';
import '../services/landlord_service.dart';
import '../shared/category_chips.dart';
import '../shared/page_header.dart';
import '../shared/search_field.dart';
import 'components/landlord_property_card.dart';
import 'landlord_property_address_page.dart';
import 'landlord_property_details_page.dart';
import 'landlord_requests_page.dart';

/// Área do locador: lista os imóveis dele (gravados na API).
class LandlordPropertiesPage extends StatefulWidget {
  const LandlordPropertiesPage({
    super.key,
    required this.userName,
    required this.onItemSelecionado,
  });

  final String userName;
  final ValueChanged<int> onItemSelecionado;

  @override
  State<LandlordPropertiesPage> createState() => _LandlordPropertiesPageState();
}

class _LandlordPropertiesPageState extends State<LandlordPropertiesPage> {
  static const _wine = Color(0xFFA83232);

  static const List<(String?, String)> _statusOptions = [
    (null, 'Todos'),
    ('available', 'Disponíveis'),
    ('rented', 'Alugados'),
    ('unavailable', 'Indisponíveis'),
  ];
  static const _sortOptions = ['Mais recentes', 'Menor preço', 'Maior preço'];

  final LandlordService _service = LandlordService();
  final TextEditingController _search = TextEditingController();

  List<Property> _all = [];
  bool _loading = true;
  String? _error;
  int _statusFilter = 0;
  int _sort = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _service.close();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final list = await _service.myProperties();
      if (!mounted) return;
      setState(() {
        _all = list;
        _loading = false;
        _error = null;
      });
    } on LandlordApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Não foi possível carregar seus imóveis.';
        _loading = false;
      });
    }
  }

  static String _normalize(String text) {
    const com = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const sem = 'aaaaaeeeeiiiiooooouuuuc';
    var result = text.toLowerCase();
    for (var i = 0; i < com.length; i++) {
      result = result.replaceAll(com[i], sem[i]);
    }
    return result;
  }

  int _count(String? status) =>
      status == null ? _all.length : _all.where((p) => p.status == status).length;

  List<Property> get _visible {
    final status = _statusOptions[_statusFilter].$1;
    final terms = _normalize(_search.text)
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final list = _all.where((p) {
      if (status != null && (p.status ?? 'available') != status) return false;
      final text = _normalize('${p.nome} ${p.local} ${p.endereco ?? ''}');
      return terms.every(text.contains);
    }).toList();

    if (_sort == 1) list.sort((a, b) => a.preco.compareTo(b.preco));
    if (_sort == 2) list.sort((a, b) => b.preco.compareTo(a.preco));
    return list;
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _add() async {
    final created = await Navigator.of(context).push<Property>(
      MaterialPageRoute<Property>(
        builder: (_) => const LandlordPropertyAddressPage(),
      ),
    );
    if (created == null || !mounted) return;
    setState(() => _all = [created, ..._all]);
    _message('Imóvel cadastrado com sucesso!');
  }

  Future<void> _edit(Property property) async {
    final updated = await Navigator.of(context).push<Property>(
      MaterialPageRoute<Property>(
        builder: (_) => LandlordPropertyDetailsPage(
          initialProperty: property,
          onChanged: (changed) => setState(() {
            _all = [for (final p in _all) p.id == changed.id ? changed : p];
          }),
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _all = [for (final p in _all) p.id == updated.id ? updated : p];
    });
    _message('Imóvel atualizado.');
  }

  Future<void> _delete(Property property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir imóvel?'),
        content: Text(
          '"${property.nome}" será removido definitivamente, junto com as fotos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _wine),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _service.deleteProperty(property.id);
      if (!mounted) return;
      setState(() => _all = _all.where((p) => p.id != property.id).toList());
      _message('Imóvel excluído.');
    } on LandlordApiException catch (error) {
      _message(error.message);
    } catch (_) {
      _message('Não foi possível excluir o imóvel.');
    }
  }

  void _clearFilters() {
    _search.clear();
    setState(() {
      _statusFilter = 0;
      _sort = 0;
    });
  }

  Widget _requestsShortcut() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LandlordRequestsPage()),
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8D8D1)),
        ),
        child: const Row(
          children: [
            Icon(Icons.inbox_outlined, color: _wine),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solicitações de reserva',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Veja e responda os pedidos dos hóspedes',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.black38),
          ],
        ),
      ),
    ),
  );

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.black54,
      ),
    ),
  );

  Widget _grid(List<Property> list) => LayoutBuilder(
    builder: (context, constraints) {
      const spacing = 12.0;
      final columns = (constraints.maxWidth / 170).floor().clamp(2, 4).toInt();
      final width =
          ((constraints.maxWidth - spacing * (columns - 1)) / columns).floorToDouble();
      final imageHeight = (width * 0.66).clamp(104.0, 170.0);

      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final property in list)
            SizedBox(
              width: width,
              child: LandlordPropertyCard(
                property: property,
                imageHeight: imageHeight,
                onEdit: () => _edit(property),
                onDelete: () => _delete(property),
              ),
            ),
        ],
      );
    },
  );

  Widget _empty({
    required IconData icon,
    required String title,
    required String text,
    required String button,
    required VoidCallback onPressed,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(icon, size: 64, color: _wine),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(backgroundColor: _wine),
          child: Text(button),
        ),
      ],
    ),
  );

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _wine));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 55, color: Colors.grey),
              const SizedBox(height: 14),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _load,
                style: FilledButton.styleFrom(backgroundColor: _wine),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final list = _visible;
    final total = _all.length;

    return RefreshIndicator(
      color: _wine,
      onRefresh: () => _load(silent: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveContent(
          maxWidth: 1200,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Meus imóveis',
                style: TextStyle(color: _wine, fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                total == 0
                    ? 'Você ainda não cadastrou imóveis.'
                    : total == 1
                    ? '1 imóvel cadastrado'
                    : '$total imóveis cadastrados',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _requestsShortcut(),
              const SizedBox(height: 18),
              if (total > 0) ...[
                _section('Situação'),
                CategoryChips(
                  categorias: [
                    for (final o in _statusOptions) '${o.$2} (${_count(o.$1)})',
                  ],
                  selecionada: _statusFilter,
                  onSelecionar: (i) => setState(() => _statusFilter = i),
                ),
                const SizedBox(height: 14),
                _section('Ordenar por'),
                CategoryChips(
                  categorias: _sortOptions,
                  selecionada: _sort,
                  onSelecionar: (i) => setState(() => _sort = i),
                ),
                const SizedBox(height: 18),
              ],
              if (total == 0)
                _empty(
                  icon: Icons.home_work_outlined,
                  title: 'Nenhum imóvel ainda',
                  text: 'Cadastre seu primeiro imóvel para começar a receber '
                      'solicitações de reserva.',
                  button: 'Cadastrar imóvel',
                  onPressed: _add,
                )
              else if (list.isEmpty)
                _empty(
                  icon: Icons.search_off,
                  title: 'Nenhum imóvel encontrado',
                  text: 'Nenhum dos seus imóveis combina com a busca ou o filtro.',
                  button: 'Limpar filtros',
                  onPressed: _clearFilters,
                )
              else
                _grid(list),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF8F7F5),
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          PageHeader(
            titulo: 'Olá, ${widget.userName}!',
            subtitulo: 'Gerencie os imóveis que você anuncia',
            child: SearchField(
              controller: _search,
              hintText: 'Buscar meus imóveis...',
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    ),
    floatingActionButton: _loading || _error != null
        ? null
        : FloatingActionButton.extended(
            onPressed: _add,
            backgroundColor: _wine,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar imóvel'),
          ),
    bottomNavigationBar: HomeBottomNavigation(
      indiceSelecionado: 5,
      mostrarLocador: true,
      onItemSelecionado: widget.onItemSelecionado,
    ),
  );
}