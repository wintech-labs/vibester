import 'package:diacritic/diacritic.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/models/highlights/highlight_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/interest_match.dart';

/// Um post do feed e os outros do mesmo lugar, que vão na fileira embaixo.
class FeedBlock {
  const FeedBlock({
    required this.lead,
    required this.position,
    this.others = const [],
  });

  final PublicationModel lead;
  final List<PublicationModel> others;

  /// Lugar do [lead] na tela, contando os posts das fileiras de cima. É o que
  /// vai para a telemetria.
  final int position;

  /// Posição do post [index] da fileira.
  int positionOfOther(int index) => position + 1 + index;
}

/// Junta os posts do mesmo lugar, sem mudar a ordem do servidor: o grupo fica
/// onde estava o primeiro dele.
///
/// Só junta posts da mesma carga ([pageOf]). Se a página 2 pudesse completar
/// uma fileira da página 1, a tela cresceria acima de quem está lendo.
List<FeedBlock> groupByPlace(
  List<PublicationModel> posts, {
  required int Function(PublicationModel) pageOf,
}) {
  final groups = <Object, List<PublicationModel>>{};
  for (final post in posts) {
    final place = post.establishmentId;
    final Object key = place == null || place.isEmpty || post.id == null
        ? post
        : (pageOf(post), place);
    groups.putIfAbsent(key, () => []).add(post);
  }

  final blocks = <FeedBlock>[];
  var position = 0;
  for (final group in groups.values) {
    blocks.add(
      FeedBlock(
        lead: group.first,
        others: group.sublist(1),
        position: position,
      ),
    );
    position += group.length;
  }
  return blocks;
}

/// O que entra entre os posts. Tudo sai de dado da API e de um interesse
/// marcado; sem os dois, não existe.
sealed class FeedExtra {
  const FeedExtra();
}

/// "Você curte games. A 600 m dali fica o Hands."
class NearbyTip extends FeedExtra {
  const NearbyTip({
    required this.place,
    required this.interest,
    required this.meters,
  });

  final PlaceModel place;
  final Interest interest;

  /// Distância até o lugar do post logo acima, não até o usuário.
  final double meters;
}

/// Rolê das próximas 24 horas.
class EventTip extends FeedExtra {
  const EventTip(this.event);
  final EventModel event;
}

class ChoiceOption {
  const ChoiceOption({
    required this.label,
    required this.image,
    required this.places,
  });

  final String label;
  final String image;
  final List<PlaceModel> places;
}

/// "Sentar ou dançar?": dois interesses marcados, um contra o outro.
class InterestChoice extends FeedExtra {
  const InterestChoice({
    required this.title,
    required this.first,
    required this.second,
  });

  final String title;
  final ChoiceOption first;
  final ChoiceOption second;
}

/// Um lugar mostrado pelas fotos de quem postou de lá.
class PlaceSpotlight extends FeedExtra {
  const PlaceSpotlight({
    required this.place,
    required this.interest,
    required this.posts,
  });

  final PlaceModel place;
  final Interest interest;

  /// Posts com foto feitos lá. Nunca vazio: sem foto de gente não há destaque.
  final List<HighlightModel> posts;
}

/// Escolhe as recomendações do feed.
class FeedRecommender {
  FeedRecommender({
    required this.interests,
    required this.places,
    this.events = const [],
    this.postsByPlace = const {},
    this.userPosition,
    this.city = '',
  });

  final List<Interest> interests;
  final List<PlaceModel> places;
  final List<EventModel> events;

  /// Posts com foto já buscados, pelo id do lugar.
  final Map<String, List<HighlightModel>> postsByPlace;
  final LatLng? userPosition;
  final String city;

  /// Além disso a dica deixa de ser "logo ali".
  static const maxTipMeters = 3000.0;

  /// Rolê mais longe que isso é de outra cidade.
  static const maxEventMeters = 50000.0;

  /// O lugar mais perto de [anchorId] que combina com um interesse.
  NearbyTip? tipNear(String? anchorId, {Set<String> except = const {}}) {
    final from = _positionOf(placeById(anchorId));
    if (from == null) return null;

    NearbyTip? best;
    for (final place in places) {
      if (place.id == null || place.id == anchorId) continue;
      if (except.contains(place.id)) continue;
      final to = _positionOf(place);
      final interest = interestForPlace(place, interests);
      if (to == null || interest == null) continue;

      final meters = const Distance()(from, to);
      if (meters <= 0 || meters > maxTipMeters) continue;
      if (best == null || meters < best.meters) {
        best = NearbyTip(place: place, interest: interest, meters: meters);
      }
    }
    return best;
  }

  /// O próximo a começar nas próximas 24 horas; sem nenhum, o que está
  /// rolando.
  EventTip? eventSoon() {
    final fitting =
        events
            .where(
              (e) => interestForEvent(e, interests) != null && _isInTown(e),
            )
            .toList()
          ..sort((a, b) => a.dataDoEvento.compareTo(b.dataDoEvento));

    for (final event in fitting) {
      if (event.countdownLabel != null) return EventTip(event);
    }
    for (final event in fitting) {
      if (event.isHappeningNow) return EventTip(event);
    }
    return null;
  }

  InterestChoice? choice({Set<String> except = const {}}) {
    final options = <String, ChoiceOption>{};
    for (final interest in interests) {
      final found = _ranked(
        places.where(
          (p) =>
              p.id != null &&
              !except.contains(p.id) &&
              placeFitsInterest(p, interest),
        ),
      ).take(2).toList();
      if (found.isEmpty) continue;

      final image = _covers[interest.id] ?? found.first.profileImage;
      if (image.isEmpty) continue;
      options[interest.id] = ChoiceOption(
        label: interest.label,
        image: image,
        places: found,
      );
    }

    final bars = options[InterestId.bars];
    final clubs = options[InterestId.clubs];
    if (bars != null && clubs != null) {
      return InterestChoice(
        title: 'Sentar ou dançar?',
        first: ChoiceOption(
          label: 'Sentar',
          image: bars.image,
          places: bars.places,
        ),
        second: ChoiceOption(
          label: 'Dançar',
          image: clubs.image,
          places: clubs.places,
        ),
      );
    }

    if (options.length < 2) return null;
    final [first, second, ...] = options.values.toList();
    return InterestChoice(
      title: '${first.label} ou ${second.label.toLowerCase()}?',
      first: first,
      second: second,
    );
  }

  /// Lugares para mostrar em destaque, do melhor para o pior. Os que já
  /// aparecem no feed ([inFeed]) vão para o fim da fila.
  List<PlaceModel> spotlightCandidates({
    Set<String> except = const {},
    Set<String> inFeed = const {},
  }) {
    final fitting = _ranked(
      places.where(
        (p) =>
            p.id != null &&
            !except.contains(p.id) &&
            interestForPlace(p, interests) != null,
      ),
    );
    return [
      ...fitting.where((p) => !inFeed.contains(p.id)),
      ...fitting.where((p) => inFeed.contains(p.id)),
    ];
  }

  PlaceModel? placeById(String? id) {
    if (id == null) return null;
    for (final place in places) {
      if (place.id == id) return place;
    }
    return null;
  }

  /// Mais perto primeiro; sem localização, melhor nota primeiro.
  List<PlaceModel> _ranked(Iterable<PlaceModel> places) {
    final list = places.toList();
    final here = userPosition;
    if (here == null) {
      return list..sort((a, b) => b.avaliacao.compareTo(a.avaliacao));
    }
    double meters(PlaceModel p) =>
        metersBetween(here, p) ?? double.infinity;
    return list..sort((a, b) => meters(a).compareTo(meters(b)));
  }

  bool _isInTown(EventModel event) {
    final here = userPosition;
    if (here != null && (event.latitude != 0 || event.longitude != 0)) {
      final there = LatLng(event.latitude, event.longitude);
      return const Distance()(here, there) <= maxEventMeters;
    }
    if (city.trim().isEmpty) return true;
    String plain(String s) => removeDiacritics(s.trim().toLowerCase());
    // 'Maringá - PR' ou 'Maringá, PR' no perfil: só o nome da cidade conta.
    final name = plain(city.split(RegExp(r'[,\-/]')).first);
    return plain(event.localizacao).contains(name);
  }

  static const _covers = {
    InterestId.bars: 'assets/img/bares.jpg',
    InterestId.restaurants: 'assets/img/restaurantes.jpg',
    InterestId.clubs: 'assets/img/baladas.jpg',
    InterestId.shows: 'assets/img/eventos.jpg',
  };
}

/// Metros de [from] até o lugar, ou nulo se ele não tem posição.
double? metersBetween(LatLng? from, PlaceModel? place) {
  final to = _positionOf(place);
  if (from == null || to == null) return null;
  return const Distance()(from, to);
}

LatLng? _positionOf(PlaceModel? place) {
  final latitude = place?.latitude;
  final longitude = place?.longitude;
  if (latitude == null || longitude == null) return null;
  if (latitude == 0 && longitude == 0) return null;
  return LatLng(latitude, longitude);
}

/// Distribui as recomendações entre os posts.
///
/// O que já foi colocado não muda de lugar: a página 2, a localização ou os
/// eventos chegando depois não podem trocar nem empurrar o que a pessoa já
/// está vendo. Só [reset] (puxar para atualizar, trocar de interesses)
/// recomeça.
class FeedComposer {
  /// Um respiro de dois posts entre uma recomendação e outra.
  static const _gap = 2;

  final Map<Object, FeedExtra?> _afterPost = {};
  final Set<String> _usedPlaces = {};
  late List<_Kind> _queue = [..._Kind.values];
  int _sinceLast = _gap;

  void reset() {
    _afterPost.clear();
    _usedPlaces.clear();
    _queue = [..._Kind.values];
    _sinceLast = _gap;
  }

  /// O que vem depois de [block], ou nulo.
  FeedExtra? after(FeedBlock block) => _afterPost[_keyOf(block)];

  /// Lugares que já apareceram numa recomendação.
  Set<String> get usedPlaces => _usedPlaces;

  /// Decide os blocos ainda sem decisão, até [until]. Decidir só quando o bloco
  /// vai ser montado deixa os de baixo aproveitarem o que chegar depois.
  ///
  /// Até [from], onde a pessoa já passou, ficam sem recomendação.
  void fill(
    List<FeedBlock> blocks,
    FeedRecommender recommender, {
    int from = 0,
    int? until,
  }) {
    final end = until == null ? blocks.length : until + 1;
    if (end <= 0 || _afterPost.containsKey(_keyOf(blocks[end - 1]))) return;

    final inFeed = {for (final b in blocks) ?b.lead.establishmentId};
    for (var i = 0; i < end; i++) {
      final key = _keyOf(blocks[i]);
      if (_afterPost.containsKey(key)) continue;

      final extra = i < from || _sinceLast < _gap
          ? null
          : _next(blocks[i], recommender, inFeed);
      _afterPost[key] = extra;
      _sinceLast = extra == null ? _sinceLast + 1 : 1;
    }
  }

  /// O primeiro da fila que tem dado. Frase e lugar voltam para o fim da fila;
  /// rolê e escolha aparecem uma vez só.
  FeedExtra? _next(FeedBlock block, FeedRecommender from, Set<String> inFeed) {
    for (final kind in _queue) {
      final extra = switch (kind) {
        _Kind.tip => from.tipNear(
          block.lead.establishmentId,
          except: _usedPlaces,
        ),
        _Kind.choice => from.choice(except: _usedPlaces),
        _Kind.event => from.eventSoon(),
        _Kind.spotlight => _spotlight(from, inFeed),
      };
      if (extra == null) continue;

      _queue.remove(kind);
      if (kind == _Kind.tip || kind == _Kind.spotlight) _queue.add(kind);
      _usedPlaces.addAll(switch (extra) {
        NearbyTip(:final place) || PlaceSpotlight(:final place) => [?place.id],
        InterestChoice(:final first, :final second) => [
          for (final place in [...first.places, ...second.places]) ?place.id,
        ],
        EventTip() => const [],
      });
      return extra;
    }
    return null;
  }

  PlaceSpotlight? _spotlight(FeedRecommender from, Set<String> inFeed) {
    final place = from
        .spotlightCandidates(except: _usedPlaces, inFeed: inFeed)
        .where((p) => from.postsByPlace[p.id]?.isNotEmpty ?? false)
        .firstOrNull;
    final interest = place == null
        ? null
        : interestForPlace(place, from.interests);
    if (place == null || interest == null) return null;
    return PlaceSpotlight(
      place: place,
      interest: interest,
      posts: from.postsByPlace[place.id]!,
    );
  }

  static Object _keyOf(FeedBlock block) => block.lead.id ?? block.lead;
}

/// Na ordem em que entram no feed.
enum _Kind { tip, choice, event, spotlight }
