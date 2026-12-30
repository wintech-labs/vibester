import 'package:diacritic/diacritic.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';

/// Ids de [defaultInterests] pelo que o usuário **leu** ao marcar.
///
/// Os rótulos mudaram e os ids ficaram: 'cafes' aparece como Baladas,
/// 'churrasco' como Parques. Os valores já estão gravados nos aparelhos, então
/// não dá para renomear; estes nomes evitam recomendar pelo id errado.
abstract final class InterestId {
  static const bars = 'bars';
  static const restaurants = 'restaurantes';
  static const clubs = 'cafes';
  static const games = 'sushi';
  static const parks = 'churrasco';
  static const cars = 'vegano';
  static const shows = 'sobremesas';
}

/// Se o lugar é do tipo que [interest] descreve.
///
/// A categoria da API só separa bar, balada, restaurante e café. Os outros
/// interesses saem da descrição do lugar. Na dúvida a resposta é não: melhor
/// não recomendar do que mandar para uma balada quem só marcou Parques.
bool placeFitsInterest(PlaceModel place, Interest interest) {
  final category = _normalize(place.categoria);
  final text = _normalize('${place.nome} ${place.bio}');

  return switch (interest.id) {
    InterestId.bars => category == 'bar',
    InterestId.restaurants =>
      category == 'restaurant' || category.startsWith('restaurante'),
    InterestId.clubs => category == 'night_club' || category == 'balada',
    InterestId.games => _games.hasMatch(text),
    InterestId.parks => category == 'park' || _parks.hasMatch(text),
    InterestId.cars => _cars.hasMatch(text),
    InterestId.shows => _shows.hasMatch(text),
    _ => false,
  };
}

/// Se o rolê é do tipo que [interest] descreve. Mesma regra: na dúvida, não.
bool eventFitsInterest(EventModel event, Interest interest) {
  final category = _normalize(event.categoria);
  final text = _normalize('${event.titulo} ${event.informacoes}');
  final music = const {'music', 'musica', 'show', 'shows'}.contains(category);
  final party = const {'festa', 'party', 'balada'}.contains(category);

  return switch (interest.id) {
    InterestId.clubs => party || music,
    InterestId.shows => music || _shows.hasMatch(text),
    InterestId.bars => _bars.hasMatch(text),
    InterestId.restaurants => _food.hasMatch(text),
    InterestId.games => _games.hasMatch(text),
    InterestId.parks => _parks.hasMatch(text),
    InterestId.cars => _cars.hasMatch(text),
    _ => false,
  };
}

/// O primeiro interesse marcado que combina, ou nulo. É ele que explica a
/// recomendação na tela ("Você curte games").
Interest? interestForPlace(PlaceModel place, List<Interest> interests) =>
    _first(interests, (i) => placeFitsInterest(place, i));

Interest? interestForEvent(EventModel event, List<Interest> interests) =>
    _first(interests, (i) => eventFitsInterest(event, i));

/// Os lugares na ordem do gosto: primeiro os que combinam com [interests],
/// depois o resto, cada parte do mais bem avaliado para o menos.
///
/// Os que combinam saem um de cada interesse por vez. Em sequência, os bares,
/// que são a maioria, empurrariam para o fim o único lugar de games.
({List<PlaceModel> matches, List<PlaceModel> others}) placesByTaste(
  List<PlaceModel> places,
  List<Interest> interests,
) {
  final ranked = [...places]
    ..sort((a, b) => b.avaliacao.compareTo(a.avaliacao));
  final queues = [
    for (final interest in interests)
      [
        for (final place in ranked)
          if (placeFitsInterest(place, interest)) place,
      ],
  ];

  final matches = <PlaceModel>{};
  for (var i = 0; queues.any((queue) => i < queue.length); i++) {
    for (final queue in queues) {
      if (i < queue.length) matches.add(queue[i]);
    }
  }
  return (
    matches: matches.toList(),
    others: ranked.where((place) => !matches.contains(place)).toList(),
  );
}

Interest? _first(List<Interest> interests, bool Function(Interest) test) {
  for (final interest in interests) {
    if (test(interest)) return interest;
  }
  return null;
}

final _games = RegExp(
  r'\b(games?|boardgames?|jogos|sinuca|snooker|fliperamas?|arcade)\b',
);
final _parks = RegExp(
  r'\b(parques?|trilhas?|corridas?|caminhadas?|pedal|ciclismo)\b',
);
final _cars = RegExp(r'\b(carros?|automotivos?|kart|drift|autodromo)\b');
final _shows = RegExp(r'\b(shows?|ao vivo)\b');
final _bars = RegExp(r'\b(bar|bares|boteco|chope?|cervejas?|happy hour)\b');
final _food = RegExp(r'\b(gastronomic[oa]s?|gastronomia|jantar|comidas?)\b');

String _normalize(String text) => removeDiacritics(text.trim().toLowerCase());
