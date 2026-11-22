import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart' show apiBaseUrl;

class BookingRequestsException implements Exception {
  const BookingRequestsException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Solicitação de reserva recebida por um imóvel do locador.
class BookingRequest {
  const BookingRequest({
    required this.id,
    required this.propertyName,
    required this.guestName,
    required this.guests,
    required this.totalAmount,
    required this.modalidade,
    this.city,
    this.checkIn,
    this.checkOut,
    this.createdAt,
    this.guestPhone,
    this.guestEmail,
  });

  final int id;
  final String propertyName;
  final String? city;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int guests;
  final double totalAmount;

  /// 'diaria' ou 'mensal'.
  final String modalidade;
  final DateTime? createdAt;
  final String guestName;
  final String? guestPhone;
  final String? guestEmail;

  factory BookingRequest.fromJson(Map<String, dynamic> json) {
    final userRaw = json['user'];
    final user = userRaw is Map<String, dynamic> ? userRaw : null;
    final imovelRaw = json['imovel'];
    final imovel = imovelRaw is Map<String, dynamic> ? imovelRaw : null;

    return BookingRequest(
      id: (json['id'] as num).toInt(),
      propertyName:
          json['property_name'] as String? ??
          imovel?['titulo'] as String? ??
          'Imóvel',
      city: json['city'] as String? ?? imovel?['cidade'] as String?,
      checkIn: _date(json['check_in']),
      checkOut: _date(json['check_out']),
      guests: (json['guests'] as num?)?.toInt() ?? 1,
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '') ?? 0,
      modalidade: imovel?['periodo_locacao'] == 'mensal' ? 'mensal' : 'diaria',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      guestName: user?['name'] as String? ?? 'Hóspede',
      guestPhone: user?['phone']?.toString(),
      guestEmail: user?['email'] as String?,
    );
  }

  static DateTime? _date(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length < 10 ? null : DateTime.tryParse(text.substring(0, 10));
  }
}

/// Solicitações de reserva dos imóveis do locador.
class BookingRequestsService {
  BookingRequestsService({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_access_token';

  final http.Client _client;
  final FlutterSecureStorage _storage;

  void close() => _client.close();

  /// GET /api/bookings/solicitacoes (pendentes, todas as páginas).
  Future<List<BookingRequest>> pending() async {
    final lista = <BookingRequest>[];
    var page = 1;
    var lastPage = 1;

    do {
      final data = await _send('GET', '/bookings/solicitacoes', query: {'page': '$page'});

      final items = data['data'];
      if (items is List) {
        lista.addAll(
          items.whereType<Map<String, dynamic>>().map(BookingRequest.fromJson),
        );
      }

      lastPage = (data['last_page'] as num?)?.toInt() ?? 1;
      page++;
    } while (page <= lastPage && page <= 20);

    return lista;
  }

  /// PATCH /api/bookings/{id}/confirmar
  Future<void> confirm(int id) async {
    await _send('PATCH', '/bookings/$id/confirmar');
  }

  /// PATCH /api/bookings/{id}/recusar
  Future<void> refuse(int id) async {
    await _send('PATCH', '/bookings/$id/recusar');
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
  }) async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) {
      throw const BookingRequestsException(
        'Sua sessão expirou. Entre novamente.',
        statusCode: 401,
      );
    }

    final base = Uri.parse(apiBaseUrl);
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final uri = base.replace(
      path: '$basePath$path',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );

    try {
      final request = http.Request(method, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        });

      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? decoded['message'] as String?
            : null;
        throw BookingRequestsException(
          message ?? 'Não foi possível concluir a operação.',
          statusCode: response.statusCode,
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const BookingRequestsException('Resposta inválida do servidor.');
      }
      return decoded;
    } on BookingRequestsException {
      rethrow;
    } on TimeoutException {
      throw const BookingRequestsException('O servidor demorou para responder.');
    } on http.ClientException {
      throw const BookingRequestsException('Não foi possível conectar à API.');
    } on FormatException {
      throw const BookingRequestsException('A API retornou uma resposta inválida.');
    }
  }
}