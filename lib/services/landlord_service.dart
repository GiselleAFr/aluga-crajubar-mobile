import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../home/models/property.dart';
import 'auth_service.dart' show apiBaseUrl;

class LandlordApiException implements Exception {
  const LandlordApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;

  /// Primeira mensagem de cada campo em `errors` (respostas 422 do Laravel).
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

/// Imagem escolhida pelo usuário (ainda não enviada).
class PickedPhoto {
  const PickedPhoto({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

enum HostDocumentType {
  rg,
  cnh,
  passport;

  String get label => switch (this) {
    HostDocumentType.rg => 'RG',
    HostDocumentType.cnh => 'CNH',
    HostDocumentType.passport => 'Passaporte',
  };

  /// Valor aceito pela API (rg, cnh, passport).
  String get apiValue => name;
}

/// Dados do cadastro "Tornar-se locador".
class HostRegistration {
  const HostRegistration({
    required this.fullName,
    required this.cpf,
    required this.birthDate,
    required this.documentType,
    required this.email,
    required this.primaryPhone,
    this.secondaryPhone = '',
    this.commercialPhone = '',
  });

  final String fullName;
  final String cpf;
  final DateTime birthDate;
  final HostDocumentType documentType;
  final String email;
  final String primaryPhone;
  final String secondaryPhone;
  final String commercialPhone;

  String get birthDateIso {
    final y = birthDate.year.toString().padLeft(4, '0');
    final m = birthDate.month.toString().padLeft(2, '0');
    final d = birthDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Cadastro de locador e gestão dos imóveis do locador na API.
class LandlordService {
  LandlordService({http.Client? client, FlutterSecureStorage? storage})
    : _client = client ?? http.Client(),
      _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_access_token';

  final http.Client _client;
  final FlutterSecureStorage _storage;

  void close() => _client.close();

  // ---------------------------------------------------------------------------
  // Tornar-se locador: POST /api/landlord-request
  // ---------------------------------------------------------------------------
  Future<void> becomeLandlord(HostRegistration form) async {
    await _sendJson(
      'POST',
      '/landlord-request',
      body: {
        'full_name': form.fullName,
        'cpf': form.cpf,
        'birth_date': form.birthDateIso,
        'document_type': form.documentType.apiValue,
        if (form.email.isNotEmpty) 'email': form.email,
        'primary_phone': form.primaryPhone,
        if (form.secondaryPhone.isNotEmpty)
          'secondary_phone': form.secondaryPhone,
        if (form.commercialPhone.isNotEmpty)
          'commercial_phone': form.commercialPhone,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Imóveis do locador
  // ---------------------------------------------------------------------------

  /// GET /api/landlord/imoveis (todas as páginas).
  Future<List<Property>> myProperties() async {
    final lista = <Property>[];
    var page = 1;
    var lastPage = 1;

    do {
      final data = await _sendJson(
        'GET',
        '/landlord/imoveis',
        query: {'page': '$page', 'per_page': '50'},
      );

      final items = data['data'];
      if (items is List) {
        lista.addAll(
          items.whereType<Map<String, dynamic>>().map(Property.fromJson),
        );
      }

      lastPage = (data['last_page'] as num?)?.toInt() ?? 1;
      page++;
    } while (page <= lastPage && page <= 20);

    return lista;
  }

  /// POST /api/imoveis
  Future<Property> createProperty(Map<String, dynamic> payload) async {
    final data = await _sendJson('POST', '/imoveis', body: payload);
    return _propertyFrom(data);
  }

  /// PATCH /api/imoveis/{id}
  Future<Property> updateProperty(int id, Map<String, dynamic> payload) async {
    final data = await _sendJson('PATCH', '/imoveis/$id', body: payload);
    return _propertyFrom(data);
  }

  /// DELETE /api/imoveis/{id}
  Future<void> deleteProperty(int id) async {
    await _sendJson('DELETE', '/imoveis/$id');
  }

  /// POST /api/imoveis/{id}/fotos (envio de arquivos).
  Future<Property> uploadPhotos(int propertyId, List<PickedPhoto> photos) async {
    final token = await _token();
    final request = http.MultipartRequest('POST', _uri('/imoveis/$propertyId/fotos'))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

    for (var i = 0; i < photos.length; i++) {
      final name = photos[i].name.contains('.')
          ? photos[i].name
          : 'foto-${i + 1}.jpg';
      request.files.add(
        http.MultipartFile.fromBytes('fotos[]', photos[i].bytes, filename: name),
      );
    }

    final data = await _execute(request, const Duration(seconds: 120));
    return _propertyFrom(data);
  }

  /// PATCH /api/imoveis/{id}/fotos/{foto}/principal
  Future<Property> setCover(int propertyId, int photoId) async {
    final data = await _sendJson(
      'PATCH',
      '/imoveis/$propertyId/fotos/$photoId/principal',
    );
    return _propertyFrom(data);
  }

  /// DELETE /api/imoveis/{id}/fotos/{foto}
  Future<Property> deletePhoto(int propertyId, int photoId) async {
    final data = await _sendJson('DELETE', '/imoveis/$propertyId/fotos/$photoId');
    return _propertyFrom(data);
  }

  // ---------------------------------------------------------------------------
  // Internos
  // ---------------------------------------------------------------------------
  Property _propertyFrom(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is! Map<String, dynamic>) {
      throw const LandlordApiException('Resposta inválida do servidor.');
    }
    return Property.fromJson(raw);
  }

  Future<String> _token() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) {
      throw const LandlordApiException(
        'Sua sessão expirou. Entre novamente.',
        statusCode: 401,
      );
    }
    return token;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(apiBaseUrl);
    final basePath = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    return base.replace(
      path: '$basePath$path',
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final token = await _token();
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      });
    if (body != null) request.body = jsonEncode(body);

    return _execute(request, const Duration(seconds: 20));
  }

  Future<Map<String, dynamic>> _execute(
    http.BaseRequest request,
    Duration timeout,
  ) async {
    try {
      final streamed = await _client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);

      final decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw LandlordApiException(
          _errorMessage(decoded),
          statusCode: response.statusCode,
          fieldErrors: _fieldErrors(decoded),
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const LandlordApiException('Resposta inválida do servidor.');
      }
      return decoded;
    } on LandlordApiException {
      rethrow;
    } on TimeoutException {
      throw const LandlordApiException('O servidor demorou para responder.');
    } on http.ClientException {
      throw const LandlordApiException('Não foi possível conectar à API.');
    } on FormatException {
      throw const LandlordApiException('A API retornou uma resposta inválida.');
    }
  }

  Map<String, String> _fieldErrors(dynamic data) {
    if (data is! Map<String, dynamic>) return const {};
    final errors = data['errors'];
    if (errors is! Map<String, dynamic>) return const {};
    return {
      for (final entry in errors.entries)
        if (entry.value is List && (entry.value as List).isNotEmpty)
          entry.key: (entry.value as List).first.toString(),
    };
  }

  String _errorMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is Map<String, dynamic>) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) return value.first.toString();
        }
      }
      final message = data['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return 'Não foi possível concluir a solicitação.';
  }
}