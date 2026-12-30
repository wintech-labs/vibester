import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/models/highlights/highlight_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/utils/feed_mix.dart';
import 'package:mobile/utils/interest_match.dart';

void main() {
  Interest interest(String label) =>
      defaultInterests.firstWhere((i) => i.label == label);

  PlaceModel place(
    String id,
    String category, {
    String bio = '',
    double latitude = -23.42,
    double rating = 4,
  }) => PlaceModel(
    id: id,
    nome: id,
    nivelMovimento: 0,
    categoria: category,
    avaliacao: rating,
    nivelPrecoMedio: '',
    bio: bio,
    endereco: '',
    distribuicao: const [],
    qtdAvaliacoes: 0,
    profileImage: 'x.jpg',
    latitude: latitude,
    longitude: -51.93,
  );

  PublicationModel post(String id, String? placeId) => PublicationModel(
    id: id,
    authorId: 'a-$id',
    autor: id,
    autorProfileImage: '',
    publicationImage: '',
    description: '',
    publicatedAt: DateTime(2026),
    likes: 0,
    establishmentId: placeId,
  );

  EventModel party() => EventModel(
    dataDoEvento: DateTime.now().add(const Duration(hours: 2)),
    titulo: 'Rave',
    categoria: 'Festa',
    localizacao: 'Maringá',
    informacoes: '',
    artistas: '',
  );

  final places = [
    place('anchor', 'bar'),
    place('bar', 'bar', latitude: -23.421),
    place('club', 'night_club', latitude: -23.4205),
    place('games', 'bar', bio: 'Mesas de sinuca', latitude: -23.425),
    place('bar2', 'bar', latitude: -23.43),
    place('club2', 'night_club', latitude: -23.44),
  ];

  final photos = {
    for (final p in places)
      p.id!: [
        HighlightModel(
          postId: 'foto-${p.id}',
          userId: 'alguem',
          imagensUrls: const ['x.jpg'],
          legenda: '',
          totalCurtidas: 0,
          totalComentarios: 0,
          foiDeletado: false,
          criadoEm: '',
          atualizadoEm: '',
        ),
      ],
  };

  List<FeedBlock> blocks(int count) => groupByPlace([
    for (var i = 0; i < count; i++) post('p$i', i == 0 ? 'anchor' : null),
  ], pageOf: (_) => 0);

  List<FeedExtra> compose(List<Interest> interests, {int count = 12}) {
    final all = blocks(count);
    final composer = FeedComposer()
      ..fill(
        all,
        FeedRecommender(
          interests: interests,
          places: places,
          events: [party()],
          postsByPlace: photos,
        ),
      );
    return [for (final block in all) ?composer.after(block)];
  }

  group('interesses', () {
    test('cada rótulo do onboarding casa com o tipo certo de lugar', () {
      final club = place('x', 'night_club');
      expect(placeFitsInterest(club, interest('Baladas')), isTrue);
      expect(placeFitsInterest(club, interest('Parques')), isFalse);
      expect(placeFitsInterest(places[3], interest('Games')), isTrue);
      expect(eventFitsInterest(party(), interest('Baladas')), isTrue);
      expect(eventFitsInterest(party(), interest('Parques')), isFalse);
    });

    test('quem só marcou Parques não recebe bar, balada nem festa', () {
      expect(compose([interest('Parques')]), isEmpty);
    });

    test('sem interesse marcado, nenhuma recomendação', () {
      expect(compose([]), isEmpty);
    });

    test('quem só marcou Bares não recebe balada nem escolha', () {
      final extras = compose([interest('Bares')]);
      expect(extras, isNotEmpty);
      expect(extras.whereType<InterestChoice>(), isEmpty);
      expect(extras.whereType<EventTip>(), isEmpty);
      for (final extra in extras) {
        final shown = switch (extra) {
          NearbyTip(:final place) || PlaceSpotlight(:final place) => place,
          _ => fail('inesperado: $extra'),
        };
        expect(shown.categoria, 'bar');
      }
    });

    test('Bares e Baladas viram "Sentar ou dançar?"', () {
      final choice = compose([
        interest('Bares'),
        interest('Baladas'),
      ]).whereType<InterestChoice>().single;
      expect(choice.title, 'Sentar ou dançar?');
      expect(choice.first.places.every((p) => p.categoria == 'bar'), isTrue);
      expect(
        choice.second.places.every((p) => p.categoria == 'night_club'),
        isTrue,
      );
    });
  });

  test('junta o mesmo lugar só dentro da mesma carga', () {
    final posts = [
      post('1', 'x'),
      post('2', 'y'),
      post('3', 'x'),
      post('4', 'x'),
      post('5', null),
      post('6', null),
    ];
    final result = groupByPlace(posts, pageOf: (p) => p.id == '4' ? 1 : 0);

    expect([for (final b in result) b.lead.id], ['1', '2', '4', '5', '6']);
    expect(result.first.others.single.id, '3');
    expect([for (final b in result) b.position], [0, 2, 3, 4, 5]);
  });

  test('a página seguinte não mexe no que já foi colocado', () {
    final recommender = FeedRecommender(
      interests: [interest('Bares')],
      places: places,
      postsByPlace: photos,
    );
    final composer = FeedComposer()..fill(blocks(4), recommender);
    final before = [for (final b in blocks(4)) composer.after(b)];
    composer.fill(blocks(10), recommender);
    expect([for (final b in blocks(4)) composer.after(b)], before);
  });

  test('lugar sem foto de quem foi não vira sugestão', () {
    final all = blocks(8);
    final composer = FeedComposer()
      ..fill(
        all,
        FeedRecommender(interests: [interest('Bares')], places: places),
      );
    expect(all.map(composer.after).whereType<PlaceSpotlight>(), isEmpty);
  });

  test('recomendação que chega tarde só entra depois do ponto lido', () {
    final all = blocks(8);
    final composer = FeedComposer()
      ..fill(
        all,
        FeedRecommender(
          interests: [interest('Bares')],
          places: places,
          postsByPlace: photos,
        ),
        from: 4,
      );
    expect(all.take(4).map(composer.after), everyElement(isNull));
    expect(all.skip(4).map(composer.after), contains(isNotNull));
  });
}
