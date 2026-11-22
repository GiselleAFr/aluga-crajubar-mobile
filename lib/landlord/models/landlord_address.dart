import 'package:latlong2/latlong.dart';

/// Cidades atendidas pelo app, com o centro de cada uma (usado no mapa).
const Map<String, LatLng> kCrajubarCities = {
  'Crato': LatLng(-7.2342, -39.4094),
  'Juazeiro do Norte': LatLng(-7.2130, -39.3153),
  'Barbalha': LatLng(-7.3019, -39.3028),
};

/// Endereço informado pelo locador ao cadastrar um imóvel.
class LandlordAddress {
  const LandlordAddress({
    required this.city,
    required this.neighborhood,
    required this.street,
    required this.number,
    this.complement = '',
    this.latitude,
    this.longitude,
  });

  final String city;
  final String neighborhood;
  final String street;

  /// Número da casa, ou "s/n" quando não há.
  final String number;
  final String complement;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  /// Texto gravado no campo "endereco" da API.
  String get endereco {
    final base = '$street, $number';
    return complement.trim().isEmpty ? base : '$base - ${complement.trim()}';
  }

  String get formatted => '$endereco, $neighborhood, $city';
}