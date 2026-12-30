import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/screens/onboarding/onboarding_screen.dart';
import 'package:mobile/service/auth_storage_service.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/poster_rip.dart';
import 'package:mobile/widgets/onboarding/interest_strip.dart';
import 'package:mobile/widgets/onboarding/onboarding_posters.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

/// Onboarding: os quatro cartazes em três larguras e dois temas, o rasgo
/// (botão, voltar, pular) e a escolha dos interesses.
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

  const posters = [HookPoster, CityPoster, TastePoster, InvitePoster];
  const ctas = ['Bora', 'Próximo', 'Continuar', 'Começar a explorar'];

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

  Future<void> open(WidgetTester tester, int page) async {
    for (var i = 0; i < page; i++) {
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
          const OnboardingScreen(),
          size: tela.value,
          themeMode: theme,
        );
        await settle(tester);

        for (var page = 0; page < posters.length; page++) {
          expectOnly(page);
          expect(find.text(ctas[page]).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (page < posters.length - 1) {
            await tester.tap(find.text(ctas[page]));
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

    await pumpScreen(tester, const OnboardingScreen(), size: TestScreens.small);
    await settle(tester);
    await open(tester, 3);
    expectOnly(3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('só o botão avança: arrastar e esperar não mexem no cartaz', (
    tester,
  ) async {
    await pumpScreen(tester, const OnboardingScreen());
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
    await pumpScreen(tester, const OnboardingScreen());
    await settle(tester);
    await open(tester, 1);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expectOnly(0);
  });

  testWidgets('pular vai ao último cartaz com um rasgo só', (tester) async {
    await pumpScreen(tester, const OnboardingScreen());
    await settle(tester);

    await tester.tap(find.text('Pular'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CityPoster), findsNothing);
    await settle(tester);

    expectOnly(3);
    expect(find.text('Pular'), findsNothing);
  });

  testWidgets('sem evento, o muro mostra o tipo e nenhuma data', (
    tester,
  ) async {
    await pumpScreen(tester, const OnboardingScreen());
    await settle(tester);
    await open(tester, 1);

    expect(find.text('Show ao vivo'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+h')), findsNothing);
  });

  testWidgets('interesse marcado acende, conta e fica salvo ao avançar', (
    tester,
  ) async {
    await pumpScreen(tester, const OnboardingScreen());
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
      const OnboardingScreen(),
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

    await pumpScreen(tester, const OnboardingScreen());
    await tester.tap(find.text(ctas[0]));
    await tester.pump();
    await tester.pump();

    expectOnly(1);
    for (final paste in tester.widgetList<PasteIn>(find.byType(PasteIn))) {
      expect(paste.animation.value, 1);
    }
  });
}
