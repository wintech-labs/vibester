import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';

/// Toque da navbar: a vaga inteira responde, e só o desenho encolhe.
///
/// A resposta começa no dedo descendo, antes de a tela trocar. Também é quem
/// apresenta a vaga ao leitor de tela, já que a barra não mostra nomes.
class NavbarPressable extends StatefulWidget {
  final VoidCallback onTap;

  /// Escala do desenho com o dedo em cima.
  final double scale;

  final String label;

  /// Complemento lido depois do nome ("3 notificações não lidas").
  final String? value;

  /// Destino atual. Nulo no que não é destino, como publicar.
  final bool? selected;

  final Widget child;

  const NavbarPressable({
    super.key,
    required this.onTap,
    required this.scale,
    required this.label,
    required this.child,
    this.value,
    this.selected,
  });

  @override
  State<NavbarPressable> createState() => _NavbarPressableState();
}

class _NavbarPressableState extends State<NavbarPressable> {
  bool _pressed = false;

  void _setPressed(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      value: widget.value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: Center(
          child: AnimatedScale(
            scale: _pressed ? widget.scale : 1,
            duration: context.adaptiveMotion(NavbarTokens.press),
            // Ao soltar, passa um pouco do tamanho antes de assentar.
            curve: _pressed ? AppMotion.enter : AppMotion.emphasis,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
