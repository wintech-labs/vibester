import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/place/place_category_covers.dart';
import 'package:mobile/screens/explore/explore_screen.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';

import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

/// Os nomes das categorias da BUSCA ficam sempre numa linha, inteiros e dentro
/// do bloco: a letra estreita para isso.
void main() {
  setUpAll(() async {
    await setUpTestEnvironment();
    await loadAppFonts();
  });

  // Altura grande para o mosaico inteiro ser montado de uma vez.
  for (final largura in [320.0, 390.0, 600.0]) {
    for (final escala in [1.0, 1.35]) {
      testWidgets('nomes inteiros em ${largura.toInt()}px, fonte $escala', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = escala;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpScreen(
          tester,
          const ExploreScreen(),
          size: Size(largura, 1600),
        );

        for (final (nome, _) in placeCategoryCovers) {
          final texto = find.widgetWithText(TornEdge, nome);
          final rotulo = find.descendant(
            of: texto,
            matching: find.byType(FitText),
          );
          final caixa = tester.renderObject<RenderBox>(rotulo);
          final bloco = tester.getRect(texto);
          final area = tester.getRect(rotulo);

          // Menor largura em que o nome sai sem reticências.
          expect(
            caixa.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(caixa.constraints.maxWidth - 0.5),
            reason: '$nome seria cortado',
          );

          final estilo = tester.widget<FitText>(rotulo).style!;
          expect(
            area.height,
            lessThan(estilo.fontSize! * escala * estilo.height! * 1.5),
            reason: '$nome saiu em mais de uma linha',
          );

          expect(area.left, greaterThanOrEqualTo(bloco.left), reason: nome);
          expect(area.right, lessThanOrEqualTo(bloco.right), reason: nome);
          expect(area.top, greaterThanOrEqualTo(bloco.top), reason: nome);
          // A faixa de baixo é do papel rasgado.
          expect(
            bloco.bottom - area.bottom,
            greaterThanOrEqualTo(14),
            reason: '$nome encosta no papel',
          );
        }
      });
    }
  }
}
