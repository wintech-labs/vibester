import 'package:flutter/material.dart';
import 'package:mobile/theme/theme_extensions.dart';

/// Reserva a barra de status no topo de uma rolagem com cabeçalho fixo.
///
/// Um `SliverPersistentHeader` preso encosta no alto da tela, e o filtro ou a
/// aba parava atrás do relógio. Como primeiro sliver da lista, esta faixa
/// segura o cabeçalho logo abaixo. Parada, é transparente, para o brilho do
/// topo aparecer; ao rolar, assume a cor da tela.
class StatusBarSliver extends StatelessWidget {
  const StatusBarSliver({super.key});

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _StatusBarDelegate(
      height: MediaQuery.paddingOf(context).top,
      color: context.colors.noturno,
    ),
  );
}

class _StatusBarDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Color color;

  const _StatusBarDelegate({required this.height, required this.color});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final cover = height == 0 ? 0.0 : (shrinkOffset / height).clamp(0.0, 1.0);
    return SizedBox.expand(
      child: ColoredBox(color: color.withValues(alpha: cover)),
    );
  }

  @override
  bool shouldRebuild(_StatusBarDelegate old) =>
      old.height != height || old.color != color;
}

/// Cobre a barra de status numa tela que abre com foto até o topo.
///
/// Enquanto a foto está atrás do relógio, não aparece. Quando ela sai, a faixa
/// assume a cor da tela, e o texto que sobe não cruza com a hora.
class StatusBarCover extends StatefulWidget {
  /// Rolagem em que a foto termina de sair de trás do relógio.
  final double after;

  /// A rolagem da tela.
  final Widget child;

  const StatusBarCover({super.key, required this.after, required this.child});

  @override
  State<StatusBarCover> createState() => _StatusBarCoverState();
}

class _StatusBarCoverState extends State<StatusBarCover> {
  /// Trecho final da foto em que a faixa aparece.
  static const double _fade = 48;

  final _cover = ValueNotifier<double>(0);

  @override
  void dispose() {
    _cover.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth == 0 && metrics.axis == Axis.vertical) {
      _cover.value = ((metrics.pixels - widget.after) / _fade + 1).clamp(
        0.0,
        1.0,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.noturno;

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: MediaQuery.paddingOf(context).top,
          child: IgnorePointer(
            child: ValueListenableBuilder<double>(
              valueListenable: _cover,
              builder: (context, cover, _) =>
                  ColoredBox(color: color.withValues(alpha: cover)),
            ),
          ),
        ),
      ],
    );
  }
}
