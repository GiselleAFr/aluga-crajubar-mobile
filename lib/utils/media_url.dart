import '../services/auth_service.dart' show apiBaseUrl;

/// Hosts que só existem na máquina de desenvolvimento.
const _hostsLocais = {'localhost', '127.0.0.1', '10.0.2.2', '0.0.0.0'};

/// Ajusta o endereço de imagens enviadas pela API.
///
/// O back monta o link com o APP_URL (por exemplo http://localhost, sem a
/// porta), que não funciona no celular nem no emulador. Para hosts locais e
/// caminhos relativos, usamos o mesmo endereço da API que o app já usa.
String? resolveMediaUrl(String? url) {
  if (url == null || url.trim().isEmpty) return null;

  final uri = Uri.tryParse(url.trim());
  if (uri == null) return url;

  final api = Uri.parse(apiBaseUrl);

  String refazer(String path, String? query) => Uri(
    scheme: api.scheme,
    host: api.host,
    port: api.hasPort ? api.port : null,
    path: path,
    query: query,
  ).toString();

  if (!uri.hasScheme) {
    final path = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
    return refazer(path, uri.hasQuery ? uri.query : null);
  }

  if (_hostsLocais.contains(uri.host)) {
    return refazer(uri.path, uri.hasQuery ? uri.query : null);
  }

  return url;
}