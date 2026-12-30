import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/cards/users/vibe_glow.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('claro', AppTheme.light),
    ('escuro', AppTheme.dark),
  ]) {
    testWidgets('texto do perfil se lê sobre a luz no tema $name', (
      tester,
    ) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final colors = context.colors;
      for (final vibe in Vibe.values.where((v) => v != Vibe.nenhuma)) {
        final (top, middle) = VibeGlow.colorsOf(vibe, colors.noturno);
        for (final light in [top, middle]) {
          final text = Color.alphaBlend(colors.textSecondary, light);
          expect(
            _contrast(text, light),
            greaterThanOrEqualTo(4.5),
            reason: '${vibe.name} $light',
          );
        }
      }
    });
  }

  testWidgets('a luz sobe junto com a rolagem', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: VibeGlow(
          vibe: Vibe.boteco,
          child: ListView(children: const [SizedBox(height: 3000)]),
        ),
      ),
    );
    double top() => tester.getTopLeft(find.byType(AnimatedContainer)).dy;

    expect(top(), 0);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(top(), lessThan(-200));
  });
}
