import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../home/models/property.dart';
import 'auth_service.dart' show apiBaseUrl;

class FavoritesApiException implements Exception {
  const FavoritesApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Favoritos do usuário na API (tabela favoritos: user_id + imovel_id).
class FavoritesService {
  FavoritesService({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_access_token';

  final http.Client _client;
  final FlutterSecureStorage _storage;

  void close() => _client.close();

  /// GET /api/favoritos (todas as páginas), do mais antigo ao mais novo.
  Future<List<Property>> list() async {
    final lista = <({Property property, DateTime? addedAt})>[];
    var page = 1;
    var lastPage = 1;

    do {
      final data = await _send('GET', '/favoritos', query: {'page': '$page'});

      final items = data['data'];
      if (items is List) {
        for (final raw in items.whereType<Map<String, dynamic>>()) {
          final pivot = raw['pivot'];
          final addedAt = pivot is Map
              ? DateTime.tryParse(pivot['created_at']?.toString() ?? '')
              : null;
          lista.add((property: Property.fromJson(raw), addedAt: addedAt));
        }
      }

      lastPage = (data['last_page'] as num?)?.toInt() ?? 1;
      page++;
    } while (page <= lastPage && page <= 20);

    final inicio = DateTime.fromMillisecondsSinceEpoch(0);
    lista.sort(
      (a, b) => (a.addedAt ?? inicio).compareTo(b.addedAt ?? inicio),
    );
    return lista.map((item) => item.property).toList();
  }

  /// POST /api/favoritos/{imovel}
  Future<void> add(int imovelId) async {
    await _send('POST', '/favoritos/$imovelId');
  }

  /// DELETE /api/favoritos/{imovel}. Se já não estava nos favoritos (404),
  /// o resultado desejado já foi alcançado.
  Future<void> remove(int imovelId) async {
    try {
      await _send('DELETE', '/favoritos/$imovelId');
    } on FavoritesApiException catch (error) {
      if (error.statusCode != 404) rethrow;
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
  }) async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) {
      throw const FavoritesApiException(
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
        throw FavoritesApiException(
          message ?? 'Não foi possível concluir a operação.',
          statusCode: response.statusCode,
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const FavoritesApiException('Resposta inválida do servidor.');
      }
      return decoded;
    } on FavoritesApiException {
      rethrow;
    } on TimeoutException {
      throw const FavoritesApiException('O servidor demorou para responder.');
    } on http.ClientException {
      throw const FavoritesApiException('Não foi possível conectar à API.');
    } on FormatException {
      throw const FavoritesApiException(
        'A API retornou uma resposta inválida.',
      );
    }
  }
}