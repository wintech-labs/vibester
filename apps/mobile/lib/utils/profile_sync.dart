import 'package:flutter/widgets.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:provider/provider.dart';

/// Mantém no servidor o que o perfil mostra a quem visita: a vibe e os lugares
/// favoritos, que nascem no aparelho.
class ProfileSync {
  final UserProvider _user;
  final PlaceListProvider _places;
  final EventsListProvider _events;

  ProfileSync(this._user, this._places, this._events);

  ProfileSync.of(BuildContext context)
    : _user = context.read<UserProvider>(),
      _places = context.read<PlaceListProvider>(),
      _events = context.read<EventsListProvider>();

  /// O servidor aceita até aqui; passando disso ficam os mais novos.
  static const _maxPlaces = 100;

  /// Lê o perfil de quem está logado e traz os favoritos num aparelho novo.
  /// Falha de rede deixa tudo como está.
  Future<void> pull() async {
    final before = _user.user;
    final accountId = before?.accountId;
    if (accountId == null) return;
    try {
      final profile = UserModel.fromProfileJson(
        await UserService().getProfile(accountId),
        accountId: accountId,
        token: before?.token,
      );
      // Saiu ou trocou de conta enquanto a resposta vinha.
      if (_user.user?.accountId != accountId) return;
      _user.setUser(profile);
      if (profile.favoritePlaceIds case final ids?) {
        await _places.restoreFavorites(ids);
      }
    } catch (e) {
      debugPrint('Não foi possível atualizar o perfil: $e');
    }
  }

  /// Envia o que mudou. Lê o perfil antes se ainda não se sabe o que há nele, e
  /// sem essa resposta não envia nada: a lista vazia de um aparelho novo
  /// apagaria a do perfil.
  Future<void> push() async {
    if (!_places.favoritesReady || _user.user?.favoritePlaceIds == null) {
      await pull();
    }
    if (!_places.favoritesReady) return;
    final ids = [for (final place in _places.favorites) ?place.id];
    await _user.publishTaste(
      myVibe(_user, _places, _events),
      ids.length > _maxPlaces ? ids.sublist(ids.length - _maxPlaces) : ids,
    );
  }
}

/// A vibe de quem está logado.
Vibe myVibe(
  UserProvider user,
  PlaceListProvider places,
  EventsListProvider events,
) => vibeOf(
  favorites: places.favorites,
  events: events.checkIns,
  places: places.places,
  saved: Vibe.byId(user.user?.vibe),
);
