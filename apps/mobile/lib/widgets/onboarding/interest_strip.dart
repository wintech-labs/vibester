import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/torn_paper.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';

/// Um interesse, numa tira de cartaz.
///
/// Em repouso é xerox cinza. Ao marcar, o xerox rasga a partir do dedo e a
/// impressão colorida aparece por baixo; desmarcar cola o xerox de volta.
class InterestStrip extends StatefulWidget {
  final Interest interest;
  final bool selected;
  final VoidCallback onTap;
  final int seed;

  /// Recuo do texto e do visto: as tiras vazam da tela em lados alternados.
  final EdgeInsets inset;

  const InterestStrip({
    super.key,
    required this.interest,
    required this.selected,
    required this.onTap,
    required this.seed,
    required this.inset,
  });

  @override
  State<InterestStrip> createState() => _InterestStripState();
}

class _InterestStripState extends State<InterestStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ink;
  double _origin = 0.5;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ink = AnimationController(
      vsync: this,
      duration: AppMotion.expressive,
      reverseDuration: AppMotion.enterDuration,
      value: widget.selected ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(InterestStrip old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    if (context.reduceMotion) {
      _ink.value = widget.selected ? 1 : 0;
    } else {
      widget.selected ? _ink.forward() : _ink.reverse();
    }
  }

  @override
  void dispose() {
    _ink.dispose();
    super.dispose();
  }

  void _press(bool value) => setState(() => _pressed = value);

  Widget _print({required bool lit}) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        OnboardingPrints.interest(widget.interest.id, lit: lit),
        fit: BoxFit.cover,
        gaplessPlayback: true,
      ),
      // Sombra só atrás do nome quando aceso, para a cor respirar.
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            stops: lit ? const [0, 0.36, 0.68] : const [0, 0.6, 1],
            colors: lit
                ? const [
                    Color(0xD00C0910),
                    Color(0xB00C0910),
                    Color(0x000C0910),
                  ]
                : const [
                    Color(0xCC0C0910),
                    Color(0x990C0910),
                    Color(0x330C0910),
                  ],
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;

    return Semantics(
      button: true,
      checked: selected,
      label: widget.interest.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            // No meio da volta o rasgo mantém a origem, senão ele saltaria.
            if (!_ink.isAnimating) {
              _origin = (details.localPosition.dx / constraints.maxWidth).clamp(
                0.05,
                0.95,
              );
            }
            _press(true);
          },
          onTapCancel: () => _press(false),
          onTapUp: (_) => _press(false),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _pressed ? AppMotion.scalePress : 1,
            duration: context.adaptiveMotion(
              _pressed ? AppMotion.micro : AppMotion.slow,
            ),
            curve: _pressed ? AppMotion.enter : AppMotion.emphasis,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TornPaper(
                  seed: widget.seed,
                  left: false,
                  right: false,
                  fiber: 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _print(lit: false),
                      TearReveal(
                        animation: _ink,
                        origin: _origin,
                        seed: widget.seed,
                        strip: 16,
                        child: _print(lit: true),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: widget.inset,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FitText(
                            widget.interest.label,
                            style: context.typography.headlineLarge.copyWith(
                              fontSize: math.min(
                                32,
                                constraints.maxHeight * 0.44,
                              ),
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      _Tick(on: selected),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  final bool on;

  const _Tick({required this.on});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: context.adaptiveMotion(AppMotion.normal),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? Colors.white : const Color(0xB30C0910),
        border: Border.all(color: Colors.white, width: 2),
        // Separa o visto das estampas claras.
        boxShadow: const [BoxShadow(color: Color(0x800C0910), spreadRadius: 3)],
      ),
      child: AnimatedScale(
        scale: on ? 1 : 0,
        duration: context.adaptiveMotion(AppMotion.slow),
        curve: on ? AppMotion.emphasis : AppMotion.exit,
        child: const Icon(
          Icons.check_rounded,
          size: 18,
          color: PrintInks.night,
        ),
      ),
    );
  }
}
