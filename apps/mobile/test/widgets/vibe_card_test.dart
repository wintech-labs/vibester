import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/app_typography.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/cards/users/vibe_card.dart';
import 'package:mobile/widgets/common/fit_text.dart';

import '../helpers/fonts.dart';

Future<void> _pumpCard(
  WidgetTester tester,
  Vibe vibe, {
  required double width,
  required double textScale,
  EdgeInsets padding = AppSpacing.screenH,
  VoidCallback? onTap,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: padding,
            child: RepaintBoundary(
              child: VibeCard(vibe: vibe, onTap: onTap),
            ),
          ),
        ),
      ),
    ),
  );
  // Sem a arte decodificada o mascote mede zero e caberia em qualquer lugar.
  await tester.runAsync(
    () => precacheImage(
      AssetImage(vibe.mascote),
      tester.element(find.byType(VibeCard)),
    ),
  );
  await tester.pump();
}

/// O parágrafo que [text] de fato pinta. Vale para `Text` e para `FitText`, que
/// tem desenho próprio e não expõe se cortou.
ui.Paragraph _painted(WidgetTester tester, String text) {
  final canvas = TestRecordingCanvas();
  tester
      .renderObject(find.text(text))
      .paint(TestRecordingPaintingContext(canvas), Offset.zero);
  return canvas.invocations
          .map((i) => i.invocation)
          .singleWhere((i) => i.memberName == #drawParagraph)
          .positionalArguments
          .first
      as ui.Paragraph;
}

void main() {
  setUpAll(loadAppFonts);

  for (final width in const [320.0, 390.0]) {
    for (final textScale in const [1.0, 1.5, 2.0]) {
      testWidgets('mascote dentro do cartão em $width, fonte ${textScale}x', (
        tester,
      ) async {
        for (final vibe in Vibe.values) {
          await _pumpCard(tester, vibe, width: width, textScale: textScale);
          expect(tester.takeException(), isNull, reason: vibe.name);

          final card = tester.getRect(find.byType(VibeCard));
          final mascot = tester.getRect(find.byType(RawImage));
          expect(mascot.height, greaterThan(56), reason: vibe.name);
          expect(card.expandToInclude(mascot), card, reason: vibe.name);

          final art = tester.widget<RawImage>(find.byType(RawImage)).image!;
          expect(
            mascot.width / mascot.height,
            closeTo(art.width / art.height, 0.02),
            reason: '${vibe.name}: a caixa tem a forma da arte, sem corte',
          );

          for (final text in [vibe.nome, vibe.frase]) {
            final rect = tester.getRect(find.text(text));
            expect(card.expandToInclude(rect), card, reason: text);
            expect(rect.overlaps(mascot), isFalse, reason: text);
            expect(
              _painted(tester, text).didExceedMaxLines,
              isFalse,
              reason: 'texto cortado: $text',
            );
          }

          final title = _painted(tester, vibe.nome);
          expect(
            title.height / title.numberOfLines,
            closeTo(16 * 1.05 * textScale, 0.6),
            reason: '${vibe.name}: mesmo corpo em todas, na escala do sistema',
          );
          expect(
            title.computeLineMetrics().every((line) => line.hardBreak),
            isTrue,
            reason: '${vibe.name}: só quebra entre palavras',
          );
        }
      });
    }
  }

  testWidgets('em 390 o cartão é compacto', (tester) async {
    for (final vibe in Vibe.values) {
      await _pumpCard(tester, vibe, width: 390, textScale: 1);
      expect(
        tester.getSize(find.byType(VibeCard)).height,
        inInclusiveRange(76, 80),
        reason: vibe.name,
      );
    }
  });

  testWidgets('o nome usa a letra dos títulos, em corpo menor', (tester) async {
    await _pumpCard(tester, Vibe.balada, width: 390, textScale: 1);
    final title = tester.widget<FitText>(find.byType(FitText));
    final block = AppTypography.instance.headlineMedium;
    expect(title.uppercase, isTrue);
    expect(title.style!.fontFamily, block.fontFamily);
    expect(title.style!.fontVariations, block.fontVariations);
    expect(title.style!.fontSize, lessThan(block.fontSize!));
  });

  testWidgets('com fonte 2x o cartão cresce', (tester) async {
    for (final vibe in Vibe.values) {
      await _pumpCard(tester, vibe, width: 390, textScale: 1);
      final normal = tester.getSize(find.byType(VibeCard)).height;
      await _pumpCard(tester, vibe, width: 390, textScale: 2);
      expect(
        tester.getSize(find.byType(VibeCard)).height,
        greaterThan(normal),
        reason: vibe.name,
      );
    }
  });

  for (final (vibe, opacity) in const [
    (Vibe.churrasco, .45),
    (Vibe.aconchego, .5),
  ]) {
    testWidgets('chão de ${vibe.name} chega à borda num cartão largo', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        vibe,
        width: 900,
        textScale: 1,
        padding: EdgeInsets.zero,
      );
      final size = tester.getSize(find.byType(VibeCard));
      expect(size.width, 900);

      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byType(VibeCard),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      final pixels = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data!;
      }))!;

      final floor = Color.alphaBlend(
        vibe.traco.withValues(alpha: opacity),
        vibe.fundo,
      );
      // Logo abaixo do início do chão, onde o canto redondo quase não come.
      final y = size.height.toInt() - 6;
      for (final x in const [4, 40, 120, 450]) {
        final at = (y * 900 + x) * 4;
        for (final (i, channel) in [floor.r, floor.g, floor.b].indexed) {
          expect(
            pixels.getUint8(at + i),
            closeTo(channel * 255, 2),
            reason: 'x=$x, canal $i',
          );
        }
      }
    });
  }

  testWidgets('com onTap é botão e chama o callback', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await _pumpCard(
      tester,
      Vibe.rock,
      width: 390,
      textScale: 1,
      onTap: () => taps++,
    );

    await tester.tap(find.byType(VibeCard));
    await tester.pumpAndSettle();
    expect(taps, 1);

    final data = tester
        .getSemantics(find.text(Vibe.rock.nome))
        .getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    expect(data.label, contains(Vibe.rock.frase));
    semantics.dispose();
  });

  testWidgets('sem onTap só informa, não é botão', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpCard(tester, Vibe.rock, width: 390, textScale: 1);

    final data = tester
        .getSemantics(find.text(Vibe.rock.nome))
        .getSemanticsData();
    expect(data.flagsCollection.isButton, isFalse);
    expect(data.hasAction(ui.SemanticsAction.tap), isFalse);
    expect(data.label, contains(Vibe.rock.nome));
    semantics.dispose();
  });
}
