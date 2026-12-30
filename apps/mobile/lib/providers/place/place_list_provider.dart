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

  /// Os favoritos desta conta já estão neste aparelho. Enquanto não, a lista
  /// daqui não vale contra a do servidor (ver [restoreFavorites]).
  bool favoritesReady = false;
  Future<void> _loading = Future.value();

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
  Future<void> setAccount(String? accountId) {
    if (accountId == _accountId) return _loading;
    _accountId = accountId;
    _favorites = [];
    favoritesReady = false;
    return _loading = _loadFavorites(accountId);
  }

  Future<void> _loadFavorites(String? accountId) async {
    // Sempre assíncrono: isto roda durante o build do provider, e avisar os
    // ouvintes ali derrubaria a árvore.
    final saved = await (accountId == null
        ? Future<List<PlaceModel>?>.value()
        : FavoritePlacesStorage.load(accountId));
    if (accountId != _accountId) return;
    favoritesReady = saved != null;
    _addBefore(saved ?? const []);
  }

  /// Junta [saved] antes do que foi marcado enquanto ele não chegava.
  void _addBefore(List<PlaceModel> saved) {
    final during = _favorites;
    _favorites = [
      ...saved.where((s) => !during.any((p) => _same(p, s))),
      ...during,
    ];
    _syncFlags();
    notifyListeners();
  }

  /// Aparelho novo: traz os favoritos gravados no perfil. Não faz nada se a
  /// conta já tem os seus aqui. Lança se os lugares não puderem ser lidos.
  Future<void> restoreFavorites(List<String> ids) async {
    await _loading;
    final accountId = _accountId;
    if (favoritesReady || accountId == null) return;
    final places = await byIds(ids);
    if (accountId != _accountId || favoritesReady) return;
    favoritesReady = true;
    _addBefore([for (final place in places) place..isFavorite = true]);
    await FavoritePlacesStorage.save(accountId, List.of(_favorites));
  }

  /// Lugares já buscados por [byIds], para não repetir a busca a cada perfil.
  final Map<String, PlaceModel> _seen = {};

  /// Os lugares de [ids], na mesma ordem. O que não existe mais fica de fora.
  Future<List<PlaceModel>> byIds(List<String> ids) async {
    final known = _seen;
    known.addAll({
      for (final place in [..._favorites, ..._places])
        if (place.id != null) place.id!: place,
    });
    // Uma página grande resolve quase sempre; só o que sobrar vai um a um.
    if (!ids.every(known.containsKey)) {
      for (final place in await _service.getPlaces(limit: 100)) {
        if (place.id != null) known.putIfAbsent(place.id!, () => place);
      }
      await Future.wait([
        for (final id in ids)
          if (!known.containsKey(id))
            _service
                .getPlaceById(id)
                .then<void>((place) => known[id] = place)
                .catchError((Object _) {}),
      ]);
    }
    return [for (final id in ids) ?known[id]];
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
