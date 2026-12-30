import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlaceModel place(String name, String category, [String bio = '']) =>
    PlaceModel.fromJson({
      'id': name,
      'name': name,
      'category': category,
      'bio': bio,
    });

EventModel event(
  String name, {
  String category = 'Festa',
  String info = '',
  String? placeId,
  int day = 1,
}) => EventModel.fromJson({
  'id': name,
  'name': name,
  'category': category,
  'informacoes': info,
  'establishmentId': placeId,
  'startDate': DateTime(2026, 1, day).toIso8601String(),
});

void main() {
  final folks = place('Folks', 'night_club', 'O melhor pub sertanejo');
  final ultra = place('Ultra', 'night_club', 'Club com musica eletronica');
  final neco = place('Boteco Do Neco', 'bar', 'Boteco com chope gelado');

  test('lugar: a descrição decide antes da categoria', () {
    expect(vibeForPlace(folks), Vibe.sertanejo);
    expect(vibeForPlace(ultra), Vibe.eletronico);
    expect(vibeForPlace(neco), Vibe.boteco);
    expect(vibeForPlace(place('NYL', 'night_club')), Vibe.balada);
    expect(
      vibeForPlace(place('MPB Rock Bar', 'bar', 'Ambiente intimista')),
      Vibe.rock,
    );
    expect(
      vibeForPlace(place('Cantina', 'restaurant', 'Massas e cervejas')),
      Vibe.gastronomia,
    );
    expect(vibeForPlace(place('Loja', 'store')), isNull);
  });

  test('evento: texto, depois o lugar, depois a categoria', () {
    expect(vibeForEvent(event('Arraiá da X')), Vibe.festival);
    expect(vibeForEvent(event('Quinta'), venue: folks), Vibe.sertanejo);
    expect(vibeForEvent(event('Black Party')), Vibe.balada);
    expect(vibeForEvent(event('Palestra', category: 'Outro')), isNull);
  });

  test('favorito manda, o empate fica com o mais recente, e presença só conta '
      'sem favorito', () {
    expect(vibeOf(favorites: [], events: []), Vibe.nenhuma);
    expect(vibeOf(favorites: [folks, neco], events: []), Vibe.boteco);
    // Vários eventos não passam por cima dos lugares escolhidos na caixa.
    expect(
      vibeOf(
        favorites: [folks, neco],
        events: [
          for (var i = 1; i < 7; i++) event('Baile $i', placeId: 'Ultra'),
        ],
        places: [ultra],
      ),
      Vibe.boteco,
    );
    expect(
      vibeOf(
        favorites: [],
        events: [event('Baile', placeId: 'Ultra')],
        places: [ultra],
      ),
      Vibe.eletronico,
    );
  });

  test('sem favorito vale a vibe gravada no perfil, antes das presenças', () {
    final events = [event('Baile', placeId: 'Ultra')];
    expect(
      vibeOf(favorites: [], events: events, places: [ultra], saved: Vibe.rock),
      Vibe.rock,
    );
    expect(
      vibeOf(favorites: [neco], events: events, saved: Vibe.rock),
      Vibe.boteco,
    );
    expect(Vibe.byId('rock'), Vibe.rock);
    expect(Vibe.byId('vibe do futuro'), isNull);
    expect(Vibe.byId(Vibe.nenhuma.name), isNull);
    expect(Vibe.byId(null), isNull);
  });

  test('toda vibe tem o mascote empacotado', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final vibe in Vibe.values) {
      expect(File(vibe.mascote).existsSync(), isTrue, reason: vibe.mascote);
      expect(pubspec, contains(vibe.mascote));
    }
  });

  test(
    'favorito sobrevive ao fechar do app e não passa para outra conta',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      final first = PlaceListProvider();
      await first.setAccount('a');
      first.toggleFavorite(folks);
      first.toggleFavorite(neco);
      await pumpEventQueue();

      final reopened = PlaceListProvider();
      await reopened.setAccount('a');
      expect(reopened.favorites.map((p) => p.nome), [
        'Folks',
        'Boteco Do Neco',
      ]);
      expect(vibeForPlace(reopened.favorites.first), Vibe.sertanejo);

      await reopened.setAccount('b');
      expect(reopened.favorites, isEmpty);
      await reopened.setAccount('a');
      reopened.toggleFavorite(folks);
      expect(reopened.favorites.single.nome, 'Boteco Do Neco');
    },
  );
}
