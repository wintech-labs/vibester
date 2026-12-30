import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/theme/app_colors.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';

/// O que todo cartaz recebe da tela: a própria entrada e as ações.
class PosterScope {
  final int index;
  final int total;

  /// Entrada do cartaz, tocada uma vez só.
  final AnimationController intro;

  /// Nulo enquanto falta alguma coisa para seguir: o botão fica apagado.
  final VoidCallback? onNext;

  /// Nulo no último, que não tem o que pular.
  final VoidCallback? onSkip;

  const PosterScope({
    required this.index,
    required this.total,
    required this.intro,
    required this.onNext,
    this.onSkip,
  });

  /// Duração da [intro]. Os tempos de [beat] são contados dentro dela.
  static const introDuration = Duration(milliseconds: 1500);

  Animation<double> beat(int start, int length) =>
      paperBeat(intro, start: start, length: length);
}

/// A folha: um fundo impresso e o que vai colado nele.
///
/// O tema acompanha o papel, e não o aparelho, porque a tinta do cartaz é
/// sempre a mesma: letra branca no papel escuro, preta no colorido.
class PosterSheet extends StatelessWidget {
  final String ground;

  /// Cor média do papel, para o instante em que a imagem ainda não abriu.
  final Color color;

  final bool darkInk;

  /// Recebe o contexto de dentro da folha, já com a tinta certa.
  final WidgetBuilder builder;

  const PosterSheet({
    super.key,
    required this.ground,
    required this.color,
    required this.builder,
    this.darkInk = false,
  });

  /// No papel colorido a tinta é a preta da impressão, não o marinho do tema.
  static final ThemeData _inked = AppTheme.light.copyWith(
    extensions: [
      AppTheme.light.extension<AppColors>()!.copyWith(
        textPrimary: PrintInks.night,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: darkInk ? _inked : AppTheme.dark,
      child: Material(
        color: color,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                ground,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
            Builder(builder: builder),
          ],
        ),
      ),
    );
  }
}

/// Frase do cartaz: cada linha ocupa a largura toda e aparece rasgando, uma
/// depois da outra.
class PosterTitle extends StatelessWidget {
  final PosterScope scope;
  final List<String> lines;

  /// Linha que sai em âmbar.
  final int? accent;

  /// Corpo no aparelho de referência (390 × 844).
  final double size;

  /// Quando a primeira linha começa, em ms da entrada.
  final int start;

  const PosterTitle({
    super.key,
    required this.scope,
    required this.lines,
    this.accent,
    this.size = 66,
    this.start = 200,
  });

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final scale = math.min(screen.width / 390, screen.height / 844);
    final style = context.typography.displayHuge.copyWith(
      fontSize: size * scale.clamp(0.6, 1.35),
      color: context.colors.textPrimary,
    );

    return Semantics(
      header: true,
      label: lines.join(' '),
      excludeSemantics: true,
      // A frase já ocupa a largura toda: aumentar a fonte só a faria estreitar.
      child: MediaQuery.withNoTextScaling(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, line) in lines.indexed)
              TearReveal(
                animation: scope.beat(start + i * 130, 520),
                seed: 11 + scope.index * 10 + i,
                child: FitText(
                  line,
                  fill: true,
                  style: i == accent
                      ? style.copyWith(color: context.colors.ambar)
                      : style,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Texto que acompanha o papel: surge subindo pouco, sem disputar com ele.
class PosterFade extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const PosterFade({super.key, required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final v = AppMotion.enter.transform(animation.value);
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, AppMotion.distanceMedium * (1 - v)),
            child: child,
          ),
        );
      },
    );
  }
}

/// "Pular", no alto do cartaz.
class PosterSkip extends StatelessWidget {
  final VoidCallback? onTap;

  const PosterSkip({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(56, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        foregroundColor: context.colors.textPrimary,
        textStyle: context.typography.labelLarge,
      ),
      child: const Text('Pular'),
    );
  }
}

/// Onde a pessoa está e o botão que rasga o cartaz.
class PosterFooter extends StatelessWidget {
  final PosterScope scope;
  final String cta;
  final bool busy;

  /// Aviso curto ao lado do progresso.
  final String? note;

  const PosterFooter({
    super.key,
    required this.scope,
    required this.cta,
    this.busy = false,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return PosterFade(
      animation: scope.beat(520, 420),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.md,
          AppSpacing.screen,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Semantics(
                  label: 'Passo ${scope.index + 1} de ${scope.total}',
                  child: Row(
                    children: [
                      for (var i = 0; i < scope.total; i++)
                        Container(
                          width: i == scope.index ? 28 : 12,
                          height: 3,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: colors.textPrimary.withValues(
                              alpha: i == scope.index ? 1 : 0.38,
                            ),
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                    ],
                  ),
                ),
                if (note case final note?)
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: context.adaptiveMotion(AppMotion.normal),
                      child: Align(
                        key: ValueKey(note),
                        alignment: Alignment.centerRight,
                        child: Text(
                          note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typography.labelMedium.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            VibesterButton(
              label: cta,
              onPressed: scope.onNext,
              // Âmbar some no papel colorido; ali a ação é tinta cheia.
              variant: dark
                  ? VibesterButtonVariant.primary
                  : VibesterButtonVariant.inverse,
              state: busy
                  ? VibesterButtonState.loading
                  : VibesterButtonState.idle,
              shakeOnStateChange: false,
            ),
          ],
        ),
      ),
    );
  }
}
