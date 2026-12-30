import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/status_bar_sliver.dart';
import 'package:mobile/widgets/common/vibester_confirm.dart';
import 'package:mobile/widgets/common/vibester_tabs.dart';

import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

/// Peças que várias telas dividem: abas, título de bloco e confirmação.
void main() {
  setUpAll(() async {
    await setUpTestEnvironment();
    await loadAppFonts();
  });

  test('contagem usa ponto de milhar, sem abreviar', () {
    expect(formatCount(0), '0');
    expect(formatCount(999), '999');
    expect(formatCount(1349), '1.349');
    expect(formatCount(1204530), '1.204.530');
  });

  group('VibesterTabs', () {
    testWidgets('mostra a contagem de todas e avisa a troca', (tester) async {
      int? tocada;
      await pumpComponent(
        tester,
        VibesterTabs(
          tabs: const [
            VibesterTab('Lugares', count: 4),
            VibesterTab('Rolês', count: 1200),
            VibesterTab('Pessoas'),
          ],
          selected: 0,
          onSelected: (i) => tocada = i,
        ),
      );

      expect(find.text('4'), findsOneWidget);
      expect(find.text('1.200'), findsOneWidget);

      await tester.tap(find.text('Pessoas'));
      expect(tocada, 2);
    });

    testWidgets('tocar na aba ativa não dispara nada', (tester) async {
      var toques = 0;
      await pumpComponent(
        tester,
        VibesterTabs(
          tabs: const [VibesterTab('Vou ir'), VibesterTab('Lugares')],
          selected: 0,
          onSelected: (_) => toques++,
        ),
      );

      await tester.tap(find.text('Vou ir'));
      expect(toques, 0);
    });

    testWidgets('três abas com contagem cabem na tela estreita', (
      tester,
    ) async {
      for (final escala in [1.0, 1.35, 2.0]) {
        await pumpComponent(
          tester,
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(escala)),
            child: VibesterTabs(
              tabs: const [
                VibesterTab('Lugares', count: 128),
                VibesterTab('Rolês', count: 96),
                VibesterTab('Pessoas', count: 1349),
              ],
              selected: 2,
              onSelected: (_) {},
            ),
          ),
          size: TestScreens.small,
        );
        expect(tester.takeException(), isNull, reason: 'texto em ${escala}x');
      }
    });
  });

  testWidgets('BlockTitle anuncia cabeçalho e mostra a contagem', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await pumpComponent(tester, const BlockTitle('Seus registros', count: '6'));

    expect(find.text('Seus registros'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Seus registros')),
      matchesSemantics(label: 'Seus registros', isHeader: true),
    );
    semantica.dispose();
  });

  group('showVibesterConfirm', () {
    Future<bool?> pergunta(WidgetTester tester, String toque) async {
      bool? resposta;
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => resposta = await showVibesterConfirm(
              context,
              title: 'Bloquear quem_tem_um_nome_de_usuario_bem_comprido?',
              message: 'Ninguém é avisado.',
              confirmLabel: 'Bloquear',
              destructive: true,
            ),
            child: const Text('abrir'),
          ),
        ),
        size: TestScreens.small,
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      if (toque == 'fora') {
        await tester.tapAt(const Offset(4, 4));
      } else {
        await tester.tap(find.text(toque));
      }
      await tester.pumpAndSettle();
      return resposta;
    }

    testWidgets('só confirma no botão de confirmar', (tester) async {
      expect(await pergunta(tester, 'Bloquear'), isTrue);
    });

    testWidgets('cancelar e tocar fora respondem não', (tester) async {
      expect(await pergunta(tester, 'Cancelar'), isFalse);
      expect(await pergunta(tester, 'fora'), isFalse);
    });
  });

  group('barra de status', () {
    const relogio = 47.0;

    Future<void> monta(WidgetTester tester, Widget tela) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 800);
      tester.view.padding = const FakeViewPadding(top: relogio);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(body: tela),
        ),
      );
    }

    testWidgets('o cabeçalho fixo para logo abaixo do relógio', (tester) async {
      await monta(
        tester,
        const CustomScrollView(
          slivers: [
            StatusBarSliver(),
            SliverToBoxAdapter(child: SizedBox(height: 300)),
            PinnedHeaderSliver(child: SizedBox(height: 50, child: Text('aba'))),
            SliverToBoxAdapter(child: SizedBox(height: 2000)),
          ],
        ),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pump();
      expect(tester.getTopLeft(find.text('aba')).dy, relogio);
    });

    testWidgets('a faixa só cobre depois que a foto saiu', (tester) async {
      double cobertura() => tester
          .widget<ColoredBox>(
            find.descendant(
              of: find.byType(StatusBarCover),
              matching: find.byWidgetPredicate(
                (w) => w is ColoredBox && w.child == null,
              ),
            ),
          )
          .color
          .a;

      await monta(
        tester,
        const StatusBarCover(
          after: 400,
          child: CustomScrollView(
            slivers: [SliverToBoxAdapter(child: SizedBox(height: 3000))],
          ),
        ),
      );
      expect(cobertura(), 0);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      expect(cobertura(), 0);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      expect(cobertura(), 1);
    });
  });
}
