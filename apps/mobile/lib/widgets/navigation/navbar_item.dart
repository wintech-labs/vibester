import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/navigation/navbar_pressable.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';

/// Um destino da navbar.
class NavbarDestination {
  /// Em repouso, só o traço.
  final IconData icon;

  /// No destino atual, preenchido. Igual a [icon] quando o desenho não tem
  /// versão cheia: aí só a cor muda.
  final IconData activeIcon;

  /// Nome para o leitor de tela. A barra não mostra texto.
  final String label;

  /// Foto no lugar do ícone (a de quem está logado). Vazia, vale o ícone.
  final String photo;

  const NavbarDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.photo = '',
  });
}

/// Vaga de um destino.
///
/// O atual se distingue pela forma, e não só pela cor: o traço vira ícone
/// cheio, e a foto ganha um anel. A passagem segue o dedo quando a tela é
/// arrastada para o lado ([dragPosition]) e é animada no toque.
class NavbarItem extends StatefulWidget {
  final NavbarDestination destination;

  /// Lugar do destino na fileira, para comparar com [dragPosition].
  final int index;

  final bool active;
  final VoidCallback onTap;

  /// Não lidas. Acima de zero, acende o ponto.
  final int badgeCount;

  /// Ver `VibesterNavbar.dragPosition`.
  final ValueNotifier<double?>? dragPosition;

  const NavbarItem({
    super.key,
    required this.destination,
    required this.index,
    required this.active,
    required this.onTap,
    this.badgeCount = 0,
    this.dragPosition,
  });

  @override
  State<NavbarItem> createState() => _NavbarItemState();
}

class _NavbarItemState extends State<NavbarItem>
    with SingleTickerProviderStateMixin {
  /// Quanto este destino é o atual, de 0 a 1.
  late final AnimationController _selection;

  @override
  void initState() {
    super.initState();
    _selection = AnimationController(
      vsync: this,
      value: widget.active ? 1 : 0,
      duration: NavbarTokens.select,
    );
    widget.dragPosition?.addListener(_syncSelection);
  }

  @override
  void didUpdateWidget(covariant NavbarItem old) {
    super.didUpdateWidget(old);

    if (widget.dragPosition != old.dragPosition) {
      old.dragPosition?.removeListener(_syncSelection);
      widget.dragPosition?.addListener(_syncSelection);
    }
    if (widget.active != old.active) _syncSelection();
  }

  @override
  void dispose() {
    widget.dragPosition?.removeListener(_syncSelection);
    _selection.dispose();
    super.dispose();
  }

  void _syncSelection() {
    final finger = widget.dragPosition?.value;

    // Seguir o dedo vale mesmo com movimento reduzido: é resposta ao gesto,
    // não animação.
    if (finger != null) {
      final near = 1 - (finger - widget.index).abs();
      _selection.value = near.clamp(0.0, 1.0);
      return;
    }

    final target = widget.active ? 1.0 : 0.0;
    if (context.reduceMotion) {
      _selection.value = target;
    } else {
      _selection.animateTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;
    final unread = widget.badgeCount;

    return NavbarPressable(
      onTap: widget.onTap,
      scale: NavbarTokens.pressScale,
      label: destination.label,
      value: switch (unread) {
        <= 0 => null,
        1 => '1 notificação não lida',
        _ => '$unread notificações não lidas',
      },
      selected: widget.active,
      child: SizedBox.square(
        dimension: NavbarTokens.iconSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            destination.photo.isEmpty
                ? _Glyph(destination: destination, selection: _selection)
                : _Photo(source: destination.photo, selection: _selection),
            if (unread > 0) const _UnreadDot(),
          ],
        ),
      ),
    );
  }
}

class _Glyph extends StatelessWidget {
  final NavbarDestination destination;
  final Animation<double> selection;

  const _Glyph({required this.destination, required this.selection});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: selection,
      builder: (context, _) {
        final t = selection.value;
        final color = Color.lerp(colors.textMuted, colors.textPrimary, t)!;

        Widget icon(IconData data, double opacity) => Icon(
          data,
          size: NavbarTokens.iconSize,
          color: color.withValues(alpha: color.a * opacity),
        );

        if (destination.icon == destination.activeIcon) {
          return icon(destination.icon, 1);
        }

        return Stack(
          children: [
            if (t < 1) icon(destination.icon, 1 - t),
            if (t > 0)
              Transform.scale(
                scale: lerpDouble(
                  NavbarTokens.fillScale,
                  1,
                  AppMotion.emphasis.transform(t),
                ),
                child: icon(destination.activeIcon, t),
              ),
          ],
        );
      },
    );
  }
}

/// Foto do perfil. Em repouso, um fio rente a ela; no destino atual, um anel
/// afastado da borda.
class _Photo extends StatelessWidget {
  final String source;
  final Animation<double> selection;

  const _Photo({required this.source, required this.selection});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: selection,
      builder: (context, photo) {
        final t = selection.value;
        final stroke = lerpDouble(AppStroke.hairline, 2, t)!;
        final outset = -(NavbarTokens.gap * t + stroke);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            photo!,
            Positioned(
              left: outset,
              top: outset,
              right: outset,
              bottom: outset,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Color.lerp(colors.hairline, colors.textPrimary, t)!,
                    width: stroke,
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: ClipOval(
        child: VibesterImage(
          source: source,
          width: NavbarTokens.iconSize,
          height: NavbarTokens.iconSize,
          placeholderIcon: Icons.person_outline_rounded,
        ),
      ),
    );
  }
}

/// Ponto de não lidas, no alto do ícone. É só um aviso: o número fica no sino
/// de Rolês, e o leitor de tela o ouve daqui mesmo.
class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Positioned(
      top: -4,
      right: -6,
      child: Container(
        width: NavbarTokens.dotSize + NavbarTokens.gap * 2,
        height: NavbarTokens.dotSize + NavbarTokens.gap * 2,
        padding: const EdgeInsets.all(NavbarTokens.gap),
        decoration: BoxDecoration(
          color: colors.background,
          shape: BoxShape.circle,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.brasa,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
