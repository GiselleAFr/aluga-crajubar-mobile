import 'package:flutter/foundation.dart';

import '../home/models/property.dart';
import '../services/favorites_service.dart';

/// Fonte única dos favoritos do app (Home, Buscar e Favoritos).
///
/// Os favoritos ficam gravados na API, por usuário. Aqui ficam uma cópia em
/// memória para a tela responder na hora. Ao favoritar ou desfavoritar, a tela
/// muda imediatamente e a gravação acontece em segundo plano; se falhar, a
/// mudança é desfeita e [onError] avisa a pessoa.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();

  static final FavoritesStore instance = FavoritesStore._();

  final FavoritesService _service = FavoritesService();
  final Map<int, Property> _items = <int, Property>{};

  /// Mudanças que o usuário fez e que ainda estão sendo gravadas (id -> valor).
  final Map<int, bool> _pending = <int, bool>{};

  /// Fila: as gravações acontecem uma de cada vez, na ordem dos toques.
  Future<void> _queue = Future<void>.value();
  bool _loading = false;

  /// Chamado quando uma operação com o servidor falha.
  void Function(String message)? onError;

  /// Favoritos do mais antigo para o mais novo.
  List<Property> get items => List<Property>.unmodifiable(_items.values);

  int get count => _items.length;

  bool isFavorite(int id) => _items.containsKey(id);

  /// Muda só no aparelho (não fala com o servidor).
  void setFavorite(Property property, bool value) {
    bool mudou;
    if (value) {
      mudou = !_items.containsKey(property.id);
      if (mudou) _items[property.id] = property;
    } else {
      mudou = _items.remove(property.id) != null;
    }
    if (mudou) notifyListeners();
  }

  /// Favorita ou desfavorita: muda na tela na hora e grava na API.
  void toggle(Property property) {
    final value = !isFavorite(property.id);
    setFavorite(property, value);
    _pending[property.id] = value;
    _queue = _queue.then((_) => _sync(property, value));
  }

  Future<void> _sync(Property property, bool value) async {
    try {
      if (value) {
        await _service.add(property.id);
      } else {
        await _service.remove(property.id);
      }
    } on FavoritesApiException catch (error) {
      _revert(property, value, error.message);
    } catch (_) {
      _revert(
        property,
        value,
        'Não foi possível atualizar o favorito. Tente novamente.',
      );
    } finally {
      if (_pending[property.id] == value) _pending.remove(property.id);
    }
  }

  /// Desfaz a mudança na tela (se a pessoa não mudou de ideia nesse meio tempo).
  void _revert(Property property, bool value, String message) {
    if (_pending[property.id] == value) {
      setFavorite(property, !value);
    }
    onError?.call(message);
  }

  /// Carrega os favoritos da conta logada.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;

    final antes = Map<int, Property>.of(_items);

    try {
      final doServidor = await _service.list();

      _items.clear();
      for (final property in doServidor) {
        _items[property.id] = property;
      }

      // Reaplica o que a pessoa mudou enquanto a lista carregava.
      _pending.forEach((id, desejado) {
        if (desejado) {
          final local = antes[id];
          if (local != null) _items[id] = local;
        } else {
          _items.remove(id);
        }
      });

      notifyListeners();
    } on FavoritesApiException catch (error) {
      onError?.call(error.message);
    } catch (_) {
      onError?.call('Não foi possível carregar seus favoritos.');
    } finally {
      _loading = false;
    }
  }

  /// Use ao sair da conta, para não vazar favoritos para o próximo usuário.
  void clear() {
    _pending.clear();
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}