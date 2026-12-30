import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/utils/profile_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> placeJson(String id) => {
  'id': id,
  'name': id,
  'category': 'Bar',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> profile;
  late List<Map<String, dynamic>> sent;
  late bool offline;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    profile = {'name': 'Ana', 'username': 'ana', 'favoritePlaceIds': []};
    sent = [];
    offline = false;
    final api = InterceptorsWrapper(
      onRequest: (options, handler) {
        if (offline) {
          return handler.reject(DioException(requestOptions: options));
        }
        if (options.method == 'PUT') {
          sent.add(Map.of(options.data as Map<String, dynamic>));
          profile = {...profile, ...sent.last};
        }
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: options.path.endsWith('/establishments')
                ? {
                    'data': [placeJson('a'), placeJson('b')],
                  }
                : profile,
          ),
        );
      },
    );
    ApiClient.dio.interceptors.insert(0, api);
    addTearDown(() => ApiClient.dio.interceptors.remove(api));
  });

  /// Um aparelho com a conta aberta.
  (ProfileSync, PlaceListProvider) device() {
    final places = PlaceListProvider()..setAccount('conta');
    final user = UserProvider()
      ..setUser(UserModel.fromProfileJson({'name': 'Ana'}, accountId: 'conta'));
    return (ProfileSync(user, places, EventsListProvider()), places);
  }

  test('marcar e desmarcar chega ao perfil, e sem mudança não envia', () async {
    final (sync, places) = device();
    final a = PlaceModel.fromJson(placeJson('a'));
    places.toggleFavorite(a);
    await sync.push();
    expect(sent.single['favoritePlaceIds'], ['a']);

    await sync.push();
    expect(sent, hasLength(1));

    places.toggleFavorite(a);
    await sync.push();
    expect(sent.last['favoritePlaceIds'], isEmpty);
  });

  test('aparelho novo traz os favoritos em vez de apagá-los', () async {
    profile['favoritePlaceIds'] = ['b', 'a'];
    final (sync, places) = device();

    offline = true;
    await sync.push();
    offline = false;
    expect(sent, isEmpty);
    expect(places.favorites, isEmpty);

    await sync.push();
    expect(places.favorites.map((p) => p.id), ['b', 'a']);
    expect(profile['favoritePlaceIds'], ['b', 'a']);
  });

  test('servidor sem o campo não recebe envio', () async {
    profile.remove('favoritePlaceIds');
    final (sync, places) = device();
    places.toggleFavorite(PlaceModel.fromJson(placeJson('a')));
    await sync.push();
    expect(sent, isEmpty);
    expect(places.favorites, hasLength(1));
  });

  test('esconder favoritos grava só isso, e volta atrás sem rede', () async {
    final user = UserProvider()
      ..setUser(
        UserModel.fromProfileJson({
          'name': 'Ana',
          'favoritesHidden': false,
        }, accountId: 'conta'),
      );
    final saving = user.setFavoritesHidden(true);
    expect(user.user!.favoritesHidden, isTrue);
    expect(await saving, isTrue);
    expect(sent.single, {'favoritesHidden': true});

    offline = true;
    expect(await user.setFavoritesHidden(false), isFalse);
    expect(user.user!.favoritesHidden, isTrue);
  });

  test('envio que falha é tentado de novo', () async {
    final (sync, places) = device();
    await sync.push();
    sent.clear();
    places.toggleFavorite(PlaceModel.fromJson(placeJson('a')));
    offline = true;
    await sync.push();
    expect(sent, isEmpty);
    offline = false;
    await sync.push();
    expect(sent.single['favoritePlaceIds'], ['a']);
  });
}
