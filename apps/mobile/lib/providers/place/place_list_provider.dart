import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/service/places/favorite_places_storage.dart';
import 'package:mobile/service/places/place_service.dart';
import 'package:mobile/utils/data_freshness.dart';

class PlaceListProvider extends ChangeNotifier {
  final PlaceService _service = PlaceService();
  bool isLoading = false;
  String? error;

  List<PlaceModel> _places = [];
  DateTime? _lastFetchedAt;

  List<PlaceModel> get places => _places;

  /// Favoritos da conta atual, na ordem em que foram marcados. Guardam o lugar
  /// inteiro porque a listagem da API é paginada: um favorito pode não estar
  /// em [places].
  List<PlaceModel> _favorites = [];
  String? _accountId;

  /// Do mais antigo para o mais novo. Usa os dados frescos da listagem quando
  /// o lugar está nela.
  List<PlaceModel> get favorites => [
    for (final saved in _favorites)
      _places.where((p) => _same(p, saved)).firstOrNull ?? saved,
  ];

  bool isFavorite(PlaceModel place) => _favorites.any((p) => _same(p, place));

  static bool _same(PlaceModel a, PlaceModel b) =>
      a.id != null && b.id != null ? a.id == b.id : a.nome == b.nome;

  /// Troca de conta (login, logout): cada uma tem os seus favoritos.
  Future<void> setAccount(String? accountId) async {
    if (accountId == _accountId) return;
    _accountId = accountId;
    _favorites = [];

    // Sempre assíncrono: isto roda durante o build do provider, e avisar os
    // ouvintes ali derrubaria a árvore.
    final saved = await (accountId == null
        ? Future.value(<PlaceModel>[])
        : FavoritePlacesStorage.load(accountId));
    if (accountId != _accountId) return;
    // O que foi marcado enquanto o disco respondia continua marcado.
    final during = _favorites;
    _favorites = [
      ...saved.where((s) => !during.any((p) => _same(p, s))),
      ...during,
    ];
    _syncFlags();
    notifyListeners();
  }

  void _syncFlags() {
    for (final place in _places) {
      place.isFavorite = isFavorite(place);
    }
  }

  /// Busca os estabelecimentos.
  ///
  /// Se já houver dados carregados e ainda dentro da janela de validade
  /// ([staleDataAfter]), não refaz a requisição — a menos que [force] seja
  /// true (usado no pull-to-refresh). Passada essa janela, a próxima chamada
  /// (ex: ao entrar na tela) já dispara uma nova busca automaticamente.
  Future<void> fetchPlaces({bool force = false}) async {
    if (_places.isNotEmpty && !force && !isDataStale(_lastFetchedAt)) return;

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      _places = await _service.getPlaces();
      _lastFetchedAt = DateTime.now();
      _syncFlags();
    } catch (e) {
      error = 'Não foi possível carregar os estabelecimentos';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void toggleFavorite(PlaceModel place) {
    if (isFavorite(place)) {
      _favorites.removeWhere((p) => _same(p, place));
    } else {
      _favorites.add(place);
    }
    _syncFlags();
    notifyListeners();

    final accountId = _accountId;
    if (accountId != null) {
      FavoritePlacesStorage.save(accountId, List.of(_favorites));
    }
  }
}
