import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';

/// Linha de manchete subindo e aparecendo, na largura toda (seção 28 do
/// briefing de motion 2.0) — reservado para momentos de alto impacto, não
/// para texto comum.
class WordRevealText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const WordRevealText({super.key, required this.text, this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: context.adaptiveMotion(AppMotion.expressive),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * AppMotion.distanceMedium),
          child: child,
        ),
      ),
      child: FitText(text, fill: true, style: style),
    );
  }
}
