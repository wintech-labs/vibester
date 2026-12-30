import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/graffiti/spray_glow.dart';

/// A luz da vibe no topo do perfil: a cor acende atrás da foto e do nome e
/// some no fundo da tela perto do cartão.
///
/// Envolve a lista rolável da tela e rola junto com ela. Sem vibe fica o brilho
/// quente de sempre.
class VibeGlow extends StatefulWidget {
  final Vibe? vibe;
  final Widget child;

  const VibeGlow({super.key, required this.vibe, required this.child});

  /// As cores de cima e do meio da luz sobre [background]. No tema claro a cor
  /// entra diluída, porque o texto por cima é escuro.
  static (Color, Color) colorsOf(Vibe vibe, Color background) =>
      background.computeLuminance() < 0.5
      ? (
          Color.lerp(background, vibe.traco, 0.62)!,
          Color.lerp(background, vibe.fundo, 0.8)!,
        )
      : (
          Color.lerp(background, vibe.traco, 0.3)!,
          Color.lerp(background, vibe.traco, 0.18)!,
        );

  @override
  State<VibeGlow> createState() => _VibeGlowState();
}

class _VibeGlowState extends State<VibeGlow> {
  /// Altura da luz abaixo da barra de status.
  static const double _height = 420;

  final _offset = ValueNotifier<double>(0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    // Só a lista da tela: o trilho de favoritos rola de lado dentro dela.
    if (notification.depth == 0) _offset.value = notification.metrics.pixels;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = colors.noturno;
    final topPadding = MediaQuery.paddingOf(context).top;
    final vibe = widget.vibe == Vibe.nenhuma ? null : widget.vibe;
    final (top, middle) = vibe == null
        ? (background, background)
        : VibeGlow.colorsOf(vibe, background);

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topPadding + _height,
          child: IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _offset,
              builder: (context, offset, light) =>
                  Transform.translate(offset: Offset(0, -offset), child: light),
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: context.adaptiveMotion(AppMotion.slow),
                    curve: AppMotion.standard,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.43, 1],
                        colors: [top, middle, background],
                      ),
                    ),
                  ),
                  if (vibe == null)
                    Positioned(
                      right: -50,
                      top: topPadding - 42,
                      child: SprayGlow(
                        color: colors.brasa,
                        size: 200,
                        intensity: 0.16,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
      ],
    );
  }
}
