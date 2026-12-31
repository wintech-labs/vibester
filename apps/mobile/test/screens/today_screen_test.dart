import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/home/today_screen.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/cards/event/event_poster_card.dart';
import 'package:mobile/widgets/common/vibester_chip.dart';
import 'package:mobile/widgets/navigation/navbar_icons.dart';
import 'package:mobile/widgets/today/today_top.dart';

import '../helpers/pump_app.dart';

/// A tela HOJE com respostas de verdade da API: o que o topo diz, o que o
/// balão abre e o que sobra na lista de baixo.
void main() {
  late DateTime tonight, started, tomorrow, lastWeek;

  setUpAll(() async {
    await setUpTestEnvironment();

    // Os models leem o relógio do aparelho. No último minuto do dia "mais
    // tarde hoje" não existe, então espera o dia virar.
    var now = DateTime.now();
    if (now.hour == 23 && now.minute == 59) {
      await Future<void>.delayed(Duration(seconds: 61 - now.second));
      now = DateTime.now();
    }
    final midnight = DateTime(now.year, now.month, now.day);
    tonight = DateTime(now.year, now.month, now.day, 23, 59, 58);
    // Sempre hoje: logo depois da meia-noite, cinco minutos atrás é ontem.
    started = now.subtract(const Duration(minutes: 5));
    if (started.isBefore(midnight)) started = midnight;
    tomorrow = DateTime(now.year, now.month, now.day + 1, 21);
    lastWeek = DateTime(now.year, now.month, now.day - 7, 21);
  });

  Map<String, dynamic> json(String id, DateTime start, [String cat = 'Bar']) =>
      {
        'id': id,
        'name': id,
        'startDate': start.toUtc().toIso8601String(),
        'category': cat,
        'location': 'Casa Amarela',
      };

  /// Nulo = a busca falha.
  List<Map<String, dynamic>>? events;
  var requests = 0;
  late Interceptor api;

  setUp(() {
    events = [];
    requests = 0;
    api = InterceptorsWrapper(
      onRequest: (options, handler) {
        final isEvents = options.path.endsWith('/event/events');
        if (isEvents) requests++;
        if (isEvents && events == null) {
          return handler.reject(DioException(requestOptions: options));
        }
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: isEvents
                ? events
                : options.path.endsWith('/establishments')
                ? {'data': <dynamic>[]}
                : <dynamic>[],
          ),
        );
      },
    );
    ApiClient.dio.interceptors.insert(0, api);
  });
  tearDown(() => ApiClient.dio.interceptors.remove(api));

  /// Sem `pumpAndSettle`: aqui não há GPS, e o esqueleto de "Do seu lado"
  /// brilha para sempre.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<List<RouteSettings>> open(
    WidgetTester tester,
    TodayTopVariant variant, {
    DateTime Function()? clock,
    Size size = TestScreens.medium,
  }) async {
    final pushed = <RouteSettings>[];
    final draw = TodayDraw(random: Random(1), variant: variant, now: clock);
    addTearDown(draw.dispose);
    await pumpScreen(
      tester,
      TodayScreen(key: UniqueKey(), draw: draw),
      size: size,
      user: fakeUser(),
      onGenerateRoute: (settings) {
        pushed.add(settings);
        return MaterialPageRoute(builder: (_) => const SizedBox.shrink());
      },
    );
    return pushed;
  }

  TodayTopData top(WidgetTester tester) =>
      tester.widget<TodayTop>(find.byType(TodayTop)).data;

  Finder card(String id) => find.byWidgetPredicate(
    (w) => w is EventPosterCard && w.event.id == id,
    skipOffstage: false,
  );

  /// Sai do app e volta; [meanwhile] adianta o relógio.
  Future<void> away(WidgetTester tester, VoidCallback meanwhile) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    meanwhile();
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
  }

  /// Quanto da entrada do mascote já passou, de 0 a 1.
  double progress(WidgetTester tester) {
    final builders = find.descendant(
      of: find.byType(TodayTop, skipOffstage: false),
      matching: find.byWidgetPredicate(
        (w) => w is AnimatedBuilder,
        skipOffstage: false,
      ),
      skipOffstage: false,
    );
    return tester
        .widgetList<AnimatedBuilder>(builders)
        .map((w) => w.animation)
        .whereType<AnimationController>()
        .firstWhere((c) => c.duration == TodayEntrance.duration)
        .value;
  }

  bool shown(WidgetTester tester) => tester
      .widget<TodayTop>(find.byType(TodayTop, skipOffstage: false))
      .visible;

  testWidgets('A diz quantos rolês há e mantém a lista inteira', (
    tester,
  ) async {
    events = [json('Samba', started), json('Choro', tonight)];
    await open(tester, TodayTopVariant.banner);

    expect(find.text('1 rolê agora'), findsOneWidget);
    expect(find.text('Mais 1 hoje. O próximo é às 23h59.'), findsOneWidget);
    expect(find.text('Seu próximo rolê'), findsOneWidget);
    expect(card('Samba'), findsOneWidget);
    expect(card('Choro'), findsOneWidget);
  });

  testWidgets('B abre o próximo rolê e não o repete embaixo', (tester) async {
    events = [
      json('Samba', started),
      json('Neon', tonight.add(const Duration(seconds: 1))),
      json('Choro', tonight),
    ];
    final pushed = await open(tester, TodayTopVariant.call);

    expect(card('Choro'), findsNothing);
    expect(card('Samba'), findsOneWidget);
    expect(find.text('E mais tarde'), findsOneWidget);
    expect(card('Neon'), findsOneWidget);

    await tester.tap(find.text('Choro'));
    await settle(tester);
    expect(pushed.single.name, AppRoutes.eventDetail);
    expect((pushed.single.arguments! as EventModel).id, 'Choro');
  });

  testWidgets('rolê de ontem que ainda está rolando aparece uma vez só', (
    tester,
  ) async {
    final now = DateTime.now();
    events = [
      {
        ...json('Virada', DateTime(now.year, now.month, now.day - 1, 21)),
        'endDate': now.add(const Duration(hours: 1)).toUtc().toIso8601String(),
      },
    ];
    // Alta o bastante para a seção da semana também ser montada.
    await open(tester, TodayTopVariant.banner, size: const Size(390, 4000));

    expect(top(tester).situation, TodaySituation.now);
    expect(find.text('Tá rolando'), findsOneWidget);
    expect(card('Virada'), findsOneWidget);
    expect(find.text('Dá pra se planejar', skipOffstage: false), findsNothing);
  });

  testWidgets('B com um rolê só: a lista vazia some', (tester) async {
    events = [json('Choro', tonight)];
    await open(tester, TodayTopVariant.call);
    expect(top(tester).situation, TodaySituation.later);
    expect(find.text('E mais tarde'), findsNothing);
    expect(find.byType(EventPosterCard), findsNothing);
    expect(find.text('Hoje tá quieto'), findsNothing);
  });

  testWidgets('B sem nada hoje indica o da semana, e ele não se repete', (
    tester,
  ) async {
    events = [json('Vinil', tomorrow)];
    await open(tester, TodayTopVariant.call);
    expect(top(tester).situation, TodaySituation.nothing);
    expect(find.text('Dá pra se planejar'), findsNothing);
  });

  for (final variant in TodayTopVariant.values) {
    testWidgets('${variant.name}: falha não vira dia vazio, e dá para tentar '
        'de novo', (tester) async {
      events = null;
      await open(tester, variant);
      expect(top(tester).situation, TodaySituation.failed);
      expect(find.text('Hoje tá quieto'), findsNothing);

      events = [json('Choro', tonight)];
      await tester.tap(find.text('Tentar de novo').first);
      await settle(tester);
      expect(top(tester).situation, TodaySituation.later);

      // Com rolê em memória, uma falha nova não mexe no topo.
      events = null;
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show();
      await settle(tester);
      expect(top(tester).situation, TodaySituation.later);
    });

    testWidgets('${variant.name}: dia vazio é dito como vazio', (tester) async {
      await open(tester, variant);
      expect(top(tester).situation, TodaySituation.emptyWeek);
      expect(find.text('Tentar de novo'), findsNothing);
    });

    testWidgets('${variant.name}: filtrar muda o texto, não a pose', (
      tester,
    ) async {
      events = [
        json('Samba', started, 'Balada'),
        json('Choro', tonight, 'Balada'),
      ];
      await open(tester, variant);
      final pose = top(tester).pose;

      final chip = find.byWidgetPredicate(
        (w) => w is VibesterChip && w.label == 'Bares',
      );
      await tester.tap(chip);
      await tester.pump();
      expect(find.textContaining('em Bares hoje'), findsWidgets);
      expect(top(tester).pose, same(pose));
      expect(tester.takeException(), isNull);
      await settle(tester);
    });
  }

  testWidgets('volta depois de 30 minutos sorteia outra pose', (tester) async {
    var clock = DateTime(2026, 1, 8, 21);
    events = [json('Choro', tonight)];
    await open(tester, TodayTopVariant.banner, clock: () => clock);
    final pose = top(tester).pose;

    await away(tester, () => clock = clock.add(const Duration(minutes: 5)));
    expect(top(tester).pose, same(pose));
    await away(tester, () => clock = clock.add(const Duration(minutes: 31)));
    expect(top(tester).pose, isNot(same(pose)));
  });

  for (final variant in TodayTopVariant.values) {
    testWidgets('${variant.name}: a data acompanha a virada do dia', (
      tester,
    ) async {
      var clock = DateTime(2026, 1, 8, 23, 59, 30);
      events = [json('Choro', tonight)];
      await open(tester, variant, clock: () => clock);
      expect(find.textContaining('8 de janeiro'), findsOneWidget);

      clock = DateTime(2026, 1, 9, 0, 0, 30);
      await tester.pump(const Duration(minutes: 1));
      expect(find.textContaining('8 de janeiro'), findsNothing);
      expect(find.textContaining('9 de janeiro'), findsOneWidget);
    });

    testWidgets('${variant.name}: só rolê passado em memória e falha não é '
        '"nada marcado"', (tester) async {
      events = [json('Velho', lastWeek)];
      await open(tester, variant);
      expect(top(tester).situation, TodaySituation.emptyWeek);

      events = null;
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show();
      await settle(tester);
      expect(top(tester).situation, TodaySituation.failed);
    });

    testWidgets('${variant.name}: rolar e tocar em HOJE de novo não repetem a '
        'entrada', (tester) async {
      events = [
        json('Samba', started),
        for (var i = 0; i < 8; i++) json('Choro $i', tonight),
      ];
      await open(tester, variant);
      expect(progress(tester), 1);

      final list = find.byType(CustomScrollView);
      await tester.drag(list, const Offset(0, -900));
      await settle(tester);
      await tester.drag(list, const Offset(0, 900));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(progress(tester), 1);
      await settle(tester);

      await tester.drag(list, const Offset(0, -400));
      await settle(tester);
      final before = requests;
      tester.state<TodayScreenState>(find.byType(TodayScreen)).resetTab();
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        expect(progress(tester), 1);
      }
      expect(requests, before + 1, reason: 'recarregou de fato');
    });
  }

  testWidgets('voltar horas depois busca de novo; voltar logo, não', (
    tester,
  ) async {
    var clock = DateTime(2026, 1, 8, 21);
    events = null;
    await open(tester, TodayTopVariant.banner, clock: () => clock);
    expect(top(tester).situation, TodaySituation.failed);
    expect(requests, 1);

    events = [json('Choro', tonight)];
    await away(tester, () => clock = clock.add(const Duration(minutes: 5)));
    expect(requests, 1);

    await away(tester, () => clock = clock.add(const Duration(hours: 3)));
    expect(requests, 2);
    expect(top(tester).situation, TodaySituation.later);

    // O que acabou de chegar ainda vale: não há por que buscar.
    await away(tester, () => clock = clock.add(const Duration(hours: 3)));
    expect(requests, 2);
  });

  testWidgets('arrastando até HOJE, o mascote só entra com a página parada', (
    tester,
  ) async {
    events = [json('Choro', tonight)];
    await pumpScreen(tester, const HomeScreen(), user: fakeUser());
    await tester.tap(find.byIcon(NavbarIcons.search).last);
    await settle(tester);

    final pager = find.byType(PageView).first;
    final controller = tester.widget<PageView>(pager).controller!;
    final width = tester.getSize(pager).width;
    final start = controller.page!;
    final here = tester.getCenter(pager);

    // Descobre de que lado HOJE está pelo ícone, para não fixar a ordem aqui.
    final toLeft =
        tester.getCenter(find.byIcon(NavbarIcons.flame).last).dx <
        tester.getCenter(find.byIcon(NavbarIcons.search).last).dx;
    final step = Offset((toLeft ? 1 : -1) * width * 0.15, 0);

    final first = await tester.startGesture(here);
    for (var i = 0; i < 4; i++) {
      await first.moveBy(step);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await first.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    // Outro dedo segura a página antes de ela assentar.
    final second = await tester.startGesture(here);
    await tester.pump(const Duration(milliseconds: 200));
    final held = controller.page!;
    expect((held - held.round()).abs(), greaterThan(0.01));
    expect(shown(tester), isFalse);
    await second.up();

    for (var i = 0; i < 100 && !shown(tester); i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(shown(tester), isTrue);
    expect((controller.page! - start).abs(), closeTo(1, 0.01));
    expect(progress(tester), lessThan(0.2));
    await settle(tester);
    expect(progress(tester), 1);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('na casca, o mascote entra a cada visita e não ao voltar de uma '
      'tela por cima', (tester) async {
    events = [json('Choro', tonight)];
    await pumpScreen(tester, const HomeScreen(), user: fakeUser());

    Future<void> go(IconData icon) async {
      await tester.tap(find.byIcon(icon).last);
      await tester.pump();
    }

    for (var visit = 0; visit < 2; visit++) {
      await go(NavbarIcons.flame);
      for (var i = 0; i < 40 && !shown(tester); i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(shown(tester), isTrue);
      expect(progress(tester), lessThan(0.2), reason: 'começa ao assentar');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(progress(tester), 1);

      // Tela por cima e de volta: fica como estava.
      final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
      navigator.pushNamed('/qualquer');
      await settle(tester);
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(progress(tester), 1);
      await settle(tester);

      await go(NavbarIcons.search);
      expect(progress(tester), 1, reason: 'não some enquanto a página sai');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 20));
      expect(shown(tester), isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(progress(tester), 0, reason: 'nada anda com a aba escondida');
      await tester.pump(const Duration(seconds: 11));
    }
  });
}
