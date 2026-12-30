import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/screens/onboarding/onboarding_screen.dart';
import 'package:mobile/service/auth_storage_service.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/poster_rip.dart';
import 'package:mobile/widgets/onboarding/interest_strip.dart';
import 'package:mobile/widgets/onboarding/onboarding_posters.dart';
import 'package:mobile/widgets/onboarding/places_poster.dart';
import 'package:mobile/widgets/onboarding/vibe_box_poster.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

/// Onboarding: os seis cartazes em três larguras e dois temas, o rasgo (botão,
/// voltar, pular), a escolha dos interesses e dos lugares e a caixa da vibe.
///
/// Sem rede no teste, os eventos chegam vazios: é o caminho dos cartazes só
/// com o tipo do rolê, que não pode inventar data.
void main() {
  setUpAll(setUpTestEnvironment);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    for (final interest in defaultInterests) {
      interest.selected = false;
    }
  });

  const posters = [
    HookPoster,
    CityPoster,
    TastePoster,
    PlacesPoster,
    VibeBoxPoster,
    InvitePoster,
  ];
  const ctas = [
    'Bora',
    'Próximo',
    'Continuar',
    'Descobrir minha vibe',
    'Abrir a caixa',
    'Começar a explorar',
  ];

  PlaceModel place(String name, String category, [String bio = '']) =>
      PlaceModel.fromJson({
        'id': name,
        'name': name,
        'category': category,
        'bio': bio,
      });

  final city = [
    for (final name in ['Neco', 'Liu', 'Budega', 'Primos', 'Quintal', 'Gin'])
      place(name, 'bar', 'Boteco com chope'),
    place('Folks', 'night_club', 'Pub sertanejo'),
    place('Ultra', 'night_club', 'Musica eletronica'),
    place('Atari', 'bar', 'Games classicos'),
  ];
  Widget onboarding() => OnboardingScreen(loadPlaces: () async => city);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void expectOnly(int page) {
    for (final (i, poster) in posters.indexed) {
      expect(
        find.byType(poster),
        i == page ? findsOneWidget : findsNothing,
        reason: '$poster no passo ${page + 1}',
      );
    }
  }

  Future<void> pick(WidgetTester tester, List<String> names) async {
    for (final name in names) {
      await tester.ensureVisible(find.text(name));
      await tester.pump();
      await tester.tap(find.text(name));
      await tester.pump();
    }
  }

  Future<void> open(WidgetTester tester, int page) async {
    for (var i = 0; i < page; i++) {
      if (i == 3) await pick(tester, ['Neco', 'Liu', 'Budega']);
      if (i == 4) {
        await tester.tap(find.text(ctas[i]));
        await settle(tester);
        await tester.tap(find.text('Continuar'));
        await settle(tester);
        continue;
      }
      await tester.tap(find.text(ctas[i]));
      await settle(tester);
    }
  }

  for (final theme in [ThemeMode.dark, ThemeMode.light]) {
    for (final tela in TestScreens.all.entries) {
      testWidgets('todos os cartazes cabem em ${tela.key} (${theme.name})', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          onboarding(),
          size: tela.value,
          themeMode: theme,
        );
        await settle(tester);

        for (var page = 0; page < posters.length; page++) {
          expectOnly(page);
          expect(find.text(ctas[page]).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (page < posters.length - 1) {
            if (page == 3) await pick(tester, ['Neco', 'Liu', 'Budega']);
            if (page == 4) {
              await tester.tap(find.text(ctas[page]));
              for (var i = 0; i < 40; i++) {
                await tester.pump(const Duration(milliseconds: 80));
                expect(tester.takeException(), isNull);
              }
            }
            await tester.tap(find.text(page == 4 ? 'Continuar' : ctas[page]));
            // No meio do rasgo as duas folhas dividem a tela.
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.byType(posters[page]), findsOneWidget);
            expect(find.byType(posters[page + 1]), findsOneWidget);
            expect(tester.takeException(), isNull);
            await settle(tester);
          }
        }
      });
    }
  }

  testWidgets('cabe com a fonte do sistema aumentada', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpScreen(tester, onboarding(), size: TestScreens.small);
    await settle(tester);
    for (var page = 1; page < posters.length; page++) {
      if (page == 4) {
        await pick(tester, ['Neco', 'Liu', 'Budega']);
      } else if (page == 5) {
        await tester.tap(find.text(ctas[4]));
        await settle(tester);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text(page == 5 ? 'Continuar' : ctas[page - 1]));
      await settle(tester);
      expectOnly(page);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('só o botão avança: arrastar e esperar não mexem no cartaz', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);

    await tester.fling(
      find.byType(OnboardingScreen),
      const Offset(-260, 0),
      1200,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expectOnly(0);
    await settle(tester);
    expectOnly(0);

    await tester.tap(find.text(ctas[0]));
    await settle(tester);
    expectOnly(1);
  });

  testWidgets('o voltar do sistema cola o cartaz anterior', (tester) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 1);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expectOnly(0);
  });

  testWidgets('pular vai ao último cartaz com um rasgo só', (tester) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);

    await tester.tap(find.text('Pular'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CityPoster), findsNothing);
    await settle(tester);

    expectOnly(5);
    expect(find.text('Pular'), findsNothing);

    // Sem lugares escolhidos não há caixa para abrir, nem voltando.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expectOnly(3);
  });

  testWidgets('sem evento, o muro mostra o tipo e nenhuma data', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 1);

    expect(find.text('Show ao vivo'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+h')), findsNothing);
  });

  testWidgets('interesse marcado acende, conta e fica salvo ao avançar', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 2);
    expect(find.text('Pode escolher depois'), findsOneWidget);

    await tester.tap(find.text('Bares'));
    await tester.tap(find.text('Shows'));
    await settle(tester);
    expect(find.text('2 escolhidos'), findsOneWidget);
    final strip = tester.widget<InterestStrip>(
      find.byType(InterestStrip).first,
    );
    expect(strip.selected, isTrue);
    // Nada sai da tela antes de avançar.
    expect(InterestsStorage.selected, isEmpty);

    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expect(InterestsStorage.selected.map((i) => i.label), ['Bares', 'Shows']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('user_interests'), ['bars', 'sobremesas']);
  });

  testWidgets('só aparecem os lugares do gosto, e três viram favoritos', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 2);
    await tester.tap(find.text('Bares'));
    await tester.tap(find.text('Continuar'));
    await settle(tester);

    expect(find.text('Neco'), findsOneWidget);
    expect(find.text('Folks'), findsNothing);
    expect(find.text('Mais da cidade'), findsNothing);

    // Faltando um, o botão não leva a lugar nenhum.
    await pick(tester, ['Neco', 'Atari']);
    expect(find.text('2 de 3'), findsOneWidget);
    await tester.tap(find.text(ctas[3]));
    await settle(tester);
    expectOnly(3);

    // O quarto não entra.
    await pick(tester, ['Liu', 'Budega']);
    expect(find.text('Desmarca um pra trocar'), findsOneWidget);
    await tester.tap(find.text(ctas[3]));
    await settle(tester);
    expectOnly(4);

    final places = tester
        .element(find.byType(OnboardingScreen))
        .read<PlaceListProvider>();
    expect(places.favorites.map((p) => p.nome), ['Neco', 'Atari', 'Liu']);

    // Voltar e trocar um substitui o favorito em vez de somar.
    await tester.binding.handlePopRoute();
    await settle(tester);
    await pick(tester, ['Atari', 'Budega']);
    await tester.tap(find.text(ctas[3]));
    await settle(tester);
    expect(places.favorites.map((p) => p.nome), ['Neco', 'Liu', 'Budega']);
  });

  testWidgets('com pouco lugar do gosto, o resto da cidade completa', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 2);
    await tester.tap(find.text('Games'));
    await tester.tap(find.text('Continuar'));
    await settle(tester);

    expect(find.text('Atari'), findsOneWidget);
    expect(find.text('Mais da cidade'), findsOneWidget);
    expect(find.text('Neco'), findsOneWidget);
  });

  testWidgets('a caixa abre na vibe dos três lugares, e só quando mandam', (
    tester,
  ) async {
    await pumpScreen(tester, onboarding());
    await settle(tester);
    await open(tester, 3);
    await pick(tester, ['Neco', 'Folks', 'Liu']);
    await tester.tap(find.text(ctas[3]));
    await settle(tester);

    Finder mascot(Vibe vibe) => find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == vibe.mascote,
    );
    expect(mascot(Vibe.boteco), findsNothing);

    await tester.tap(find.text('Abrir a caixa'));
    await tester.pump();
    // Toque repetido não pula a surpresa.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expectOnly(4);
    expect(mascot(Vibe.boteco), findsOneWidget);
    expect(find.text(Vibe.boteco.nome), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expectOnly(5);
  });

  testWidgets('sem conexão, os lugares não prendem ninguém', (tester) async {
    await pumpScreen(
      tester,
      OnboardingScreen(loadPlaces: () => Future.error('sem rede')),
    );
    await settle(tester);
    await open(tester, 3);
    expect(find.text('Tentar de novo'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await settle(tester);
    expectOnly(5);
  });

  testWidgets('o último botão fecha o cadastro e sai rasgando para a Home', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({
      'etapa_cadastro': 'apresentacao',
    });
    // GPS desligado: a saída não pode depender dele.
    const gps = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(gps, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(gps, null));

    RouteSettings? saida;
    await pumpScreen(
      tester,
      onboarding(),
      onGenerateRoute: (settings) {
        saida = settings;
        return vibesterRipRoute(const Text('Home'), settings);
      },
    );
    await settle(tester);
    await tester.tap(find.text('Pular'));
    await settle(tester);

    await tester.tap(find.text('Começar a explorar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(saida?.name, AppRoutes.home);
    expect(saida?.arguments, AppRoutes.homeFromOnboarding);
    expect(tester.takeException(), isNull);

    await settle(tester);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(await AuthStorageService.etapaPendente(), isNull);
  });

  testWidgets('com movimento reduzido o cartaz troca inteiro, na hora', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await pumpScreen(tester, onboarding());
    await tester.tap(find.text(ctas[0]));
    await tester.pump();
    await tester.pump();

    expectOnly(1);
    for (final paste in tester.widgetList<PasteIn>(find.byType(PasteIn))) {
      expect(paste.animation.value, 1);
    }
  });
}
