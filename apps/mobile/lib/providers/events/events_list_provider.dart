import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/service/event/event_service.dart';
import 'package:mobile/utils/data_freshness.dart';

class EventsListProvider extends ChangeNotifier {
  final EventService _service = EventService();

  List<EventModel> _events = [];
  bool isLoading = false;
  String? error;
  DateTime? _eventsLastFetchedAt;

  List<EventModel> get events => _events;

  List<EventModel> get favorites =>
      _events.where((e) => e.isFavorite == true).toList();

  List<EventModel> _checkIns = [];
  bool isLoadingCheckIns = false;
  String? checkInsError;

  List<EventModel> get checkIns => _checkIns;

  String? _accountId;
  bool _checkInsLoaded = false;

  /// Troca de conta: as presenças da anterior não podem aparecer na próxima.
  /// Não notifica porque quem chama já está reconstruindo a árvore.
  void setAccount(String? accountId) {
    if (accountId == _accountId) return;
    _accountId = accountId;
    _checkIns = [];
    _checkInsLoaded = false;
  }

  /// Reflete na lista a presença que o usuário acabou de marcar ou desmarcar.
  /// Se a lista ainda não foi buscada, a busca já traz a mudança.
  void setCheckIn(EventModel event, {required bool confirmed}) {
    if (!_checkInsLoaded) return;
    _checkIns = [
      ..._checkIns.where((e) => e.id != event.id),
      if (confirmed) event,
    ];
    notifyListeners();
  }

  /// Ver [PlaceListProvider.fetchPlaces] para a lógica de staleness: reusa os
  /// dados em memória enquanto estiverem dentro da janela de validade, e
  /// refaz a busca automaticamente após esse período ou quando [force].
  Future<void> fetchEvents({bool force = false}) async {
    if (_events.isNotEmpty && !force && !isDataStale(_eventsLastFetchedAt)) {
      return;
    }

    isLoading = true;
    error = null;
    notifyListeners();

    try {
      _events = await _service.getEvents();
      _eventsLastFetchedAt = DateTime.now();
    } catch (e) {
      error = 'Os rolês não carregaram. Tenta de novo.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchCheckIns({
    required String userId,
    bool force = false,
  }) async {
    if (_checkInsLoaded && !force) {
      return;
    }

    isLoadingCheckIns = true;
    checkInsError = null;
    notifyListeners();

    try {
      final checkIns = await _service.getUserCheckIns(userId);
      // A conta mudou no meio da busca: a resposta é da anterior.
      if (_accountId != null && _accountId != userId) return;
      _checkIns = checkIns;
      _checkInsLoaded = true;
    } catch (e) {
      checkInsError = 'Seus rolês não carregaram. Tenta de novo.';
    } finally {
      isLoadingCheckIns = false;
      notifyListeners();
    }
  }

  // Eventos em destaque
  List<EventModel> _featuredEvents = [];
  bool isLoadingFeatured = false;
  String? featuredError;
  DateTime? _featuredLastFetchedAt;

  List<EventModel> get featuredEvents => _featuredEvents;

  Future<void> fetchFeaturedEvents({bool force = false}) async {
    if (_featuredEvents.isNotEmpty &&
        !force &&
        !isDataStale(_featuredLastFetchedAt)) {
      return;
    }

    isLoadingFeatured = true;
    notifyListeners();

    try {
      final resultado = await _service.getEventsFeatured();
      // Só substitui a lista guardada se a busca realmente trouxe dados
      if (resultado.isNotEmpty) {
        _featuredEvents = resultado;
        featuredError = null;
      }
      _featuredLastFetchedAt = DateTime.now();
    } catch (e) {
      featuredError = 'Os destaques não carregaram. Tenta de novo.';
    } finally {
      isLoadingFeatured = false;
      notifyListeners();
    }
  }

  // Eventos da semana
  List<EventModel> _weekEvents = [];
  bool isLoadingWeek = false;
  String? weekError;
  DateTime? _weekLastFetchedAt;

  List<EventModel> get weekEvents => _weekEvents;

  /// Quando [date] é informado, é sempre uma janela diferente sendo pedida
  /// explicitamente, então a busca ignora o cache de staleness.
  Future<void> fetchWeekEvents({DateTime? date, bool force = false}) async {
    if (date == null &&
        _weekEvents.isNotEmpty &&
        !force &&
        !isDataStale(_weekLastFetchedAt)) {
      return;
    }

    isLoadingWeek = true;
    notifyListeners();

    try {
      final resultado = await _service.getEventsWeek(date: date);
      if (resultado.isNotEmpty) {
        _weekEvents = resultado;
        weekError = null;
      }
      _weekLastFetchedAt = DateTime.now();
    } catch (e) {
      weekError = 'Os rolês da semana não carregaram. Tenta de novo.';
    } finally {
      isLoadingWeek = false;
      notifyListeners();
    }
  }

  //isso meche só com dados locais, eu não mexi ainda, mas quando conectar a API certo isso vai ter que mudar
  void toggleFavorite(String titulo) {
    final event = _events.firstWhere((e) => e.titulo == titulo);
    event.isFavorite = !event.isFavorite;
    notifyListeners();
  }
}
