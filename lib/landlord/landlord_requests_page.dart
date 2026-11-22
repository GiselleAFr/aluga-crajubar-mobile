import 'package:flutter/material.dart';

import '../reservation/reservation_pricing.dart';
import '../responsive_content.dart';
import '../services/booking_requests_service.dart';
import '../services/reservation_service.dart';
import '../shared/flow_header.dart';
import '../utils/external_links.dart';

/// Solicitações de reserva dos imóveis do locador: ele confirma ou recusa.
class LandlordRequestsPage extends StatefulWidget {
  const LandlordRequestsPage({super.key});

  @override
  State<LandlordRequestsPage> createState() => _LandlordRequestsPageState();
}

class _LandlordRequestsPageState extends State<LandlordRequestsPage> {
  static const _vinho = Color(0xFFA83232);

  final BookingRequestsService _service = BookingRequestsService();
  List<BookingRequest> _items = [];
  final Set<int> _busy = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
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
      final list = await _service.pending();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
        _error = null;
      });
    } on BookingRequestsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Não foi possível carregar as solicitações.';
        _loading = false;
      });
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _askConfirmation({
    required String title,
    required String text,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _vinho),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _answer(BookingRequest request, {required bool confirm}) async {
    final ok = await _askConfirmation(
      title: confirm ? 'Confirmar reserva?' : 'Recusar solicitação?',
      text: confirm
          ? '${request.guestName} será avisado(a) e as datas ficam reservadas '
                'para ele(a).'
          : '${request.guestName} será avisado(a) de que a solicitação foi '
                'recusada.',
      action: confirm ? 'Confirmar' : 'Recusar',
    );
    if (!ok || !mounted) return;

    setState(() => _busy.add(request.id));
    try {
      if (confirm) {
        await _service.confirm(request.id);
      } else {
        await _service.refuse(request.id);
      }
      if (!mounted) return;
      setState(() {
        _busy.remove(request.id);
        _items = _items.where((r) => r.id != request.id).toList();
      });
      // Atualiza o card de status da Home.
      ReservationService.changes.value++;
      _message(confirm ? 'Reserva confirmada.' : 'Solicitação recusada.');
    } on BookingRequestsException catch (error) {
      if (!mounted) return;
      setState(() => _busy.remove(request.id));
      _message(error.message);
      // A situação pode ter mudado (ex.: já respondida): recarrega a lista.
      if (error.statusCode == 409 || error.statusCode == 422) {
        _load(silent: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy.remove(request.id));
      _message('Não foi possível concluir. Tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _items.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F5),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FlowHeader(
              titulo: 'Solicitações de reserva',
              subtitulo: _loading
                  ? 'Carregando...'
                  : count == 0
                  ? 'Nenhuma solicitação pendente'
                  : count == 1
                  ? '1 solicitação aguardando sua resposta'
                  : '$count solicitações aguardando sua resposta',
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _vinho));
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
                style: FilledButton.styleFrom(backgroundColor: _vinho),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _vinho,
      onRefresh: () => _load(silent: true),
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(28),
              children: const [
                SizedBox(height: 40),
                Icon(Icons.inbox_outlined, size: 70, color: _vinho),
                SizedBox(height: 16),
                Text(
                  'Tudo respondido!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Quando um hóspede solicitar uma reserva em um dos seus '
                  'imóveis, ela aparece aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, height: 1.4),
                ),
              ],
            )
          : SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ResponsiveContent(
                maxWidth: 800,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                child: Column(
                  children: [
                    for (final request in _items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _RequestCard(
                          request: request,
                          busy: _busy.contains(request.id),
                          onConfirm: () => _answer(request, confirm: true),
                          onRefuse: () => _answer(request, confirm: false),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.busy,
    required this.onConfirm,
    required this.onRefuse,
  });

  final BookingRequest request;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onRefuse;

  static const _vinho = Color(0xFFA83232);

  String get _initials {
    final parts = request.guestName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String get _ago {
    final created = request.createdAt;
    if (created == null) return '';
    final diff = DateTime.now().difference(created.toLocal());
    if (diff.inMinutes < 1) return 'agora mesmo';
    if (diff.inHours < 1) return 'há ${diff.inMinutes} min';
    if (diff.inDays < 1) return 'há ${diff.inHours} h';
    return 'há ${diff.inDays} ${diff.inDays == 1 ? 'dia' : 'dias'}';
  }

  String get _duration {
    final in_ = request.checkIn;
    final out = request.checkOut;
    if (in_ == null || out == null) return '';
    final n = ReservationPricing.unidades(request.modalidade, in_, out);
    if (n == null) return '';
    return request.modalidade == 'mensal'
        ? '$n ${n == 1 ? 'mês' : 'meses'}'
        : '$n ${n == 1 ? 'diária' : 'diárias'}';
  }

  Widget _row(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      children: [
        Icon(icon, size: 18, color: _vinho),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final phone = request.guestPhone;
    final hasPhone = ExternalLinks.hasPhone(phone);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8D8D1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFF0D9D2),
                child: Text(
                  _initials,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _vinho,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.guestName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_ago.isNotEmpty)
                      Text(
                        'Solicitou $_ago',
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                  ],
                ),
              ),
              if (hasPhone)
                IconButton(
                  tooltip: 'Conversar no WhatsApp',
                  onPressed: () => ExternalLinks.openWhatsapp(
                    context,
                    phone,
                    message:
                        'Olá, ${request.guestName}! Recebi sua solicitação de '
                        'reserva em "${request.propertyName}" pelo '
                        'AlugaCrajubar.',
                  ),
                  icon: const Icon(Icons.chat_outlined, color: Color(0xFF1E8E4E)),
                ),
            ],
          ),
          const Divider(height: 22),
          Text(
            request.propertyName,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          if (request.city != null && request.city!.isNotEmpty)
            Text(
              request.city!,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          _row(
            Icons.calendar_month_outlined,
            '${ReservationPricing.formatarData(request.checkIn)}  →  '
            '${ReservationPricing.formatarData(request.checkOut)}'
            '${_duration.isEmpty ? '' : '  ($_duration)'}',
          ),
          _row(
            Icons.people_outline,
            '${request.guests} ${request.guests == 1 ? 'hóspede' : 'hóspedes'}',
          ),
          _row(
            Icons.payments_outlined,
            ReservationPricing.formatarMoeda(request.totalAmount),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onRefuse,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _vinho,
                    side: const BorderSide(color: _vinho),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Recusar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: _vinho,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Confirmar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}