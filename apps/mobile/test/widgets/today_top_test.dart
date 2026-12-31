import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/today/today_top.dart';
import 'package:mobile/widgets/today/today_top_parts.dart';

import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

EventModel _event(
  String title,
  DateTime start, [
  String location = 'Casa Amarela',
]) => EventModel(
  id: title,
  dataDoEvento: start,
  titulo: title,
  categoria: 'Bar',
  localizacao: location,
  informacoes: '',
  artistas: '',
);

void main() {
  setUpAll(() async {
    await setUpTestEnvironment();
    await loadAppFonts();
  });

  final today = DateTime.now();
  final later = _event(
    'Roda de Choro',
    DateTime(today.year, today.month, today.day, 23, 59, 59),
  );
  final tomorrow = _event(
    'Grande Festival de Inverno da Praça Central com Muitos Convidados',
    DateTime(today.year, today.month, today.day + 1, 21),
    'Rua Conselheiro Brotero, 1200, Santa Cecília, São Paulo',
  );

  TodayTopData data(
    TodaySituation situation, {
    MascotPose? pose,
    String? category,
    TodaySituation? overall,
  }) {
    final mood = (overall ?? situation).mood;
    final next = switch (situation) {
      TodaySituation.now || TodaySituation.later => later,
      TodaySituation.nothing => tomorrow,
      _ => null,
    };
    return TodayTopData(
      date: 'Quinta, 8 de janeiro',
      situation: situation,
      overall: overall ?? situation,
      pose: pose ?? (mood == null ? null : mascotCast[mood]!.first),
      category: category,
      nowCount: situation == TodaySituation.now ? 12 : 0,
      laterCount: next == later ? 4 : 0,
      next: next,
      featured: next,
    );
  }

  Widget host(
    TodayTopVariant variant,
    TodayTopData data, {
    bool visible = true,
    int opening = 1,
    bool still = false,
    double textScale = 1,
  }) => Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: SingleChildScrollView(
          child: TodayTop(
            variant: variant,
            data: data,
            opening: opening,
            visible: visible,
            onRetry: () {},
          ),
        ),
      ),
    ),
  );

  /// Um host que troca de argumento sem remontar.
  Future<void Function(Widget)> pumpLive(
    WidgetTester tester,
    Widget first,
  ) async {
    final child = ValueNotifier(first);
    addTearDown(child.dispose);
    await pumpScreen(
      tester,
      ValueListenableBuilder(valueListenable: child, builder: (_, w, _) => w),
      user: fakeUser(),
    );
    return (next) => child.value = next;
  }

  /// O que já foi escrito da frase do mascote.
  String spoken(WidgetTester tester, TodayTopVariant variant) {
    if (variant == TodayTopVariant.banner) {
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byType(TypedText),
          matching: find.byType(Text),
        ),
      );
      return ((text.textSpan! as TextSpan).children!.first as TextSpan).text!;
    }
    return tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(TypedFitText),
            matching: find.bySubtype<Text>(),
          ),
        )
        .map((t) => t.data)
        .join(' ');
  }

  for (final variant in TodayTopVariant.values) {
    group('topo ${variant.name}', () {
      final speech = mascotCast[MascotMood.now]![3].speech;
      final now = data(
        TodaySituation.now,
        pose: mascotCast[MascotMood.now]![3],
      );

      testWidgets('digita a frase até o fim sem mudar de tamanho', (
        tester,
      ) async {
        final show = await pumpLive(tester, host(variant, now, visible: false));
        expect(spoken(tester, variant), isEmpty);
        final size = tester.getSize(find.byType(TodayTop));

        show(host(variant, now));
        await tester.pump();
        final seen = <String>{};
        for (var ms = 0; ms < 700; ms += 20) {
          await tester.pump(const Duration(milliseconds: 20));
          seen.add(spoken(tester, variant));
          expect(tester.getSize(find.byType(TodayTop)), size);
        }
        await tester.pump(const Duration(milliseconds: 20));

        expect(spoken(tester, variant), speech);
        expect(seen.length, greaterThan(8), reason: 'letra a letra');
        expect(seen.every(speech.startsWith), isTrue, reason: '$seen');
        expect(tester.hasRunningAnimations, isFalse, reason: 'sem repouso');
      });

      testWidgets('fora da vista não anda, e entrar de novo repete', (
        tester,
      ) async {
        final show = await pumpLive(tester, host(variant, now, visible: false));
        expect(tester.hasRunningAnimations, isFalse);
        expect(spoken(tester, variant), isEmpty);

        for (var visit = 0; visit < 2; visit++) {
          show(host(variant, now));
          await tester.pump();
          expect(tester.hasRunningAnimations, isTrue);
          await tester.pumpAndSettle();
          expect(spoken(tester, variant), speech);

          show(host(variant, now, visible: false));
          await tester.pump();
          expect(tester.hasRunningAnimations, isFalse);
        }
      });

      testWidgets('situação nova e abertura nova repetem; filtro não', (
        tester,
      ) async {
        final show = await pumpLive(tester, host(variant, now));
        await tester.pumpAndSettle();

        show(
          host(
            variant,
            data(
              TodaySituation.nothing,
              overall: TodaySituation.now,
              category: 'Baladas',
            ),
          ),
        );
        await tester.pump();
        expect(tester.hasRunningAnimations, isFalse);

        final quiet = data(TodaySituation.nothing);
        show(host(variant, quiet));
        await tester.pump();
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pumpAndSettle();

        show(host(variant, quiet, opening: 2));
        await tester.pump();
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pumpAndSettle();
      });

      testWidgets('com redução de movimento tudo já está pronto', (
        tester,
      ) async {
        final show = await pumpLive(
          tester,
          host(variant, now, visible: false, still: true),
        );
        expect(spoken(tester, variant), speech);
        show(host(variant, now, still: true));
        await tester.pump();
        expect(spoken(tester, variant), speech);
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets('o leitor de tela recebe a frase inteira desde o começo', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final show = await pumpLive(tester, host(variant, now, visible: false));
        show(host(variant, now));
        await tester.pump();
        for (final ms in [10, 400, 400]) {
          await tester.pump(Duration(milliseconds: ms));
          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(speech))),
            findsOneWidget,
          );
        }
        handle.dispose();
      });

      for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
        for (final mode in [ThemeMode.dark, ThemeMode.light]) {
          for (final scale in [1.0, 2.0]) {
            testWidgets('cabe em tela $name, ${mode.name}, fonte ${scale}x', (
              tester,
            ) async {
              for (final state in [
                for (final s in TodaySituation.values) data(s),
                data(
                  TodaySituation.nothing,
                  overall: TodaySituation.now,
                  category: 'Restaurantes',
                ),
                for (final poses in mascotCast.entries)
                  for (final pose in poses.value)
                    data(
                      TodaySituation.values.firstWhere(
                        (s) => s.mood == poses.key,
                      ),
                      pose: pose,
                    ),
              ]) {
                await pumpScreen(
                  tester,
                  host(variant, state, textScale: scale),
                  size: size,
                  themeMode: mode,
                  user: fakeUser(),
                );
                expect(tester.takeException(), isNull);
              }
            });
          }
        }
      }
    });
  }

  testWidgets('altura em 390: A 221, B 230', (tester) async {
    for (final (variant, height) in [
      (TodayTopVariant.banner, 221),
      (TodayTopVariant.call, 230),
    ]) {
      await pumpScreen(
        tester,
        host(variant, data(TodaySituation.now)),
        user: fakeUser(),
      );
      expect(tester.getSize(find.byType(TodayTop)).height.round(), height);
    }
  });

  testWidgets('sem cidade, só a data', (tester) async {
    await pumpScreen(
      tester,
      host(TodayTopVariant.call, data(TodaySituation.now)),
      user: fakeUser(cidade: ''),
    );
    final stamp = tester.widget<Text>(
      find.descendant(of: find.byType(TodayStamp), matching: find.byType(Text)),
    );
    expect(stamp.data, isNot(contains('·')));
  });

  for (final variant in TodayTopVariant.values) {
    testWidgets('${variant.name}: sino e "Tentar de novo" têm 44 de toque', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        host(variant, data(TodaySituation.failed)),
        size: TestScreens.all.values.reduce(
          (a, b) => a.width < b.width ? a : b,
        ),
        user: fakeUser(),
      );
      // A área de verdade é a do botão, não a do texto dentro dele.
      final retry = find.ancestor(
        of: find.text('Tentar de novo'),
        matching: find.byWidgetPredicate(
          (w) => w is VibesterPressable || w is ButtonStyleButton,
        ),
      );
      for (final target in [find.byType(TodayBell), retry]) {
        expect(
          tester.getSize(target.first).shortestSide,
          greaterThanOrEqualTo(44),
        );
      }
    });
  }

  testWidgets('B: o balão do rolê tem pelo menos 44 de toque', (tester) async {
    await pumpScreen(
      tester,
      host(TodayTopVariant.call, data(TodaySituation.later)),
      user: fakeUser(),
    );
    final bubble = find.ancestor(
      of: find.text('Roda de Choro'),
      matching: find.byType(VibesterPressable),
    );
    expect(tester.getSize(bubble).shortestSide, greaterThanOrEqualTo(44));
  });

  testWidgets('B não muda de altura quando os dados chegam', (tester) async {
    for (final size in TestScreens.all.values) {
      final heights = <double>[];
      for (final state in [
        data(TodaySituation.loading),
        // Nome em duas linhas e endereço comprido.
        data(TodaySituation.nothing),
        data(TodaySituation.later),
        data(TodaySituation.failed),
      ]) {
        await pumpScreen(
          tester,
          host(TodayTopVariant.call, state),
          size: size,
          user: fakeUser(),
        );
        heights.add(tester.getSize(find.byType(TodayTop)).height);
      }
      expect(heights.toSet(), hasLength(1), reason: '$size: $heights');
    }
  });
}
