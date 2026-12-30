import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_typography.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';

import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

void main() {
  const type = AppTypography.instance;

  setUpAll(() async {
    await setUpTestEnvironment();
    await loadAppFonts();
  });

  Size tamanho(WidgetTester tester) => tester.getSize(find.byType(FitText));

  Future<void> monta(
    WidgetTester tester,
    Widget child, {
    double width = 350,
    double textScale = 1,
  }) => pumpComponent(
    tester,
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: child,
        ),
      ),
    ),
  );

  testWidgets('título com fill enche a largura disponível', (tester) async {
    await monta(
      tester,
      FitText('Explorar', style: type.displayHuge, fill: true),
    );

    expect(tamanho(tester).width, closeTo(350, 2));
  });

  testWidgets('título curto alarga só até o limite da letra', (tester) async {
    await monta(tester, FitText('Taj', style: type.displayHuge, fill: true));

    expect(tamanho(tester).width, lessThan(240));
  });

  testWidgets('nome comprido estreita e continua em uma linha', (tester) async {
    await monta(
      tester,
      FitText('Coronel Zacarias', style: type.headlineSmall),
      width: 170,
    );

    final size = tamanho(tester);
    expect(size.width, lessThanOrEqualTo(170));
    expect(size.height, lessThan(type.headlineSmall.fontSize! * 1.3));
  });

  testWidgets('título quase na largura cresce o corpo até a margem', (
    tester,
  ) async {
    await monta(
      tester,
      FitText('Perfil', style: type.displayLarge, fill: true),
    );

    final size = tamanho(tester);
    expect(size.width, closeTo(350, 2));
    expect(size.height, greaterThan(type.displayLarge.fontSize!));
  });

  testWidgets('nome com teto de largura não é esticado até a margem', (
    tester,
  ) async {
    await monta(
      tester,
      FitText('Filin', style: type.displayLarge, fill: true, maxWidth: 122),
    );

    final size = tamanho(tester);
    expect(size.width, lessThan(240));
    expect(size.height, lessThan(type.displayLarge.fontSize!));
  });

  testWidgets('sem espaço nem na letra estreita, quebra antes de diminuir', (
    tester,
  ) async {
    Future<Size> mede(int maxLines) async {
      await monta(
        tester,
        FitText(
          'Maximiliano Albuquerque',
          style: type.displayLarge,
          maxLines: maxLines,
        ),
        width: 190,
      );
      return tamanho(tester);
    }

    final umaLinha = await mede(1);
    final duasLinhas = await mede(2);

    // Mais que o dobro da altura: além de quebrar, a letra ficou maior.
    expect(duasLinhas.width, lessThanOrEqualTo(190));
    expect(duasLinhas.height, greaterThan(umaLinha.height * 2.2));
  });

  testWidgets('com duas linhas, quebra entre palavras', (tester) async {
    await monta(
      tester,
      FitText(
        'Sexta sertaneja com convidados e open bar',
        style: type.poster,
        fill: true,
        maxLines: 2,
      ),
      width: 264,
    );

    final size = tamanho(tester);
    expect(size.width, lessThanOrEqualTo(264));
    expect(size.height, greaterThan(type.poster.fontSize! * 1.6));
  });

  testWidgets('traço solto some quando a quebra cai nele', (tester) async {
    Future<Size> mede(String nome) async {
      await monta(
        tester,
        FitText(nome, style: type.displayLarge, fill: true, maxLines: 2),
        width: 270,
      );
      return tamanho(tester);
    }

    expect(
      await mede('Domitilla - Café Bar'),
      await mede('Domitilla Café Bar'),
    );
  });

  testWidgets('nunca passa da largura, em nenhum aumento de fonte', (
    tester,
  ) async {
    const nomes = [
      'Otorrinolaringologistas',
      'Festival de música eletrônica com quatro palcos e after',
      'A',
      '',
    ];

    for (final nome in nomes) {
      for (final escala in [1.0, 1.35, 2.0]) {
        await monta(
          tester,
          FitText(nome, style: type.displayMedium, maxLines: 2),
          width: 140,
          textScale: escala,
        );
        expect(tester.takeException(), isNull);
        expect(
          tamanho(tester).width,
          lessThanOrEqualTo(140.5),
          reason: '"$nome" em ${escala}x',
        );
      }
    }
  });

  testWidgets('funciona dentro de IntrinsicHeight e Row', (tester) async {
    await monta(
      tester,
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(width: 4, child: ColoredBox(color: Colors.white)),
            Expanded(
              child: FitText(
                'Churrasquero sunset',
                style: type.headlineSmall,
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('o leitor de tela lê o texto em caixa normal', (tester) async {
    final semantica = tester.ensureSemantics();
    await monta(
      tester,
      FitText('Contas\nbloqueadas', style: type.displayLarge, fill: true),
    );

    expect(find.bySemanticsLabel('Contas bloqueadas'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('trocar só a cor não refaz a medida', (tester) async {
    Widget com(Color cor) =>
        FitText('Vou nessa', style: type.button.copyWith(color: cor));

    await monta(tester, com(Colors.white));
    final antes = tamanho(tester);
    await monta(tester, com(Colors.black));

    expect(tamanho(tester), antes);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o rasgo não muda o tamanho da foto', (tester) async {
    await monta(
      tester,
      const TornEdge(
        seed: 7,
        child: SizedBox(
          width: 300,
          height: 150,
          child: ColoredBox(color: Colors.teal),
        ),
      ),
    );

    expect(tester.getSize(find.byType(TornEdge)), const Size(300, 150));
    expect(tester.takeException(), isNull);
  });
}
