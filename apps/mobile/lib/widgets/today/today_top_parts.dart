import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/providers/notification/notification_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/today/today_top.dart';
import 'package:provider/provider.dart';

/// Largura em que o mascote e o texto passam para a medida menor.
bool isNarrowTop(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 360;

/// Teto de aumento de fonte da frase do mascote e do título da faixa. As duas
/// já nascem grandes; passando disso as palavras sairiam cortadas em 320.
const maxSpeechScale = 1.3;

/// 'às 22h', 'à 1h'.
String atTime(EventModel event) =>
    '${event.dataDoEvento.hour == 1 ? 'à' : 'às'} ${event.timeLabel}';

/// Data e cidade. Sem cidade no perfil, só a data.
class TodayStamp extends StatelessWidget {
  final String date;

  /// Cidade na linha de baixo em vez de depois do ponto.
  final bool stacked;

  const TodayStamp(this.date, {super.key, this.stacked = false});

  @override
  Widget build(BuildContext context) {
    final city = context.select<UserProvider, String>(
      (p) => (p.user?.cidade ?? '').trim(),
    );
    return Text(
      [date, if (city.isNotEmpty) city].join(stacked ? '\n' : ' · '),
      style: context.typography.meta.copyWith(
        color: context.colors.textSecondary,
      ),
    );
  }
}

/// O sino, com o ponto de não lidas.
class TodayBell extends StatelessWidget {
  const TodayBell({super.key});

  /// A tela de notificações marca tudo como lido ao abrir, então o selo está
  /// desatualizado quando a pessoa volta: espera o retorno e relê o contador.
  Future<void> _open(BuildContext context) async {
    final userId = context.read<UserProvider>().user?.accountId;

    await Navigator.pushNamed(context, AppRoutes.notifications);
    if (!context.mounted || userId == null) return;

    context.read<NotificationProvider>().fetchUnreadCount(userId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final unread = context.select<NotificationProvider, int>(
      (p) => p.unreadCount,
    );

    return Semantics(
      button: true,
      label: unread > 0 ? 'Notificações, $unread não lidas' : 'Notificações',
      child: VibesterPressable(
        borderRadius: AppRadius.pillAll,
        onTap: () => _open(context),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 24,
                color: colors.textSecondary,
              ),
              if (unread > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: colors.brasa,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.noturno, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pose, encostada no chão da caixa e decodificada no tamanho dela.
/// Decorativa: o que ele diz está no texto.
class TodayMascot extends StatelessWidget {
  final String asset;
  final Size size;

  const TodayMascot({super.key, required this.asset, required this.size});

  static ImageProvider provider(BuildContext context, String asset, Size size) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return ResizeImage(
      AssetImage(asset),
      width: (size.width * ratio).ceil(),
      height: (size.height * ratio).ceil(),
      policy: ResizeImagePolicy.fit,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.fromSize(
        size: size,
        child: Image(
          image: provider(context, asset, size),
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          // Arquivo faltando não derruba o topo.
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Frase digitada em Inter.
///
/// O texto inteiro já está no lugar, com o que falta transparente: a caixa
/// nasce do tamanho final e palavra nenhuma troca de linha no meio.
class TypedText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TodayEntrance entrance;

  const TypedText(
    this.text, {
    super.key,
    required this.style,
    required this.entrance,
  });

  @override
  Widget build(BuildContext context) {
    final letters = text.characters;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: entrance.progress,
        builder: (context, _) {
          final spoken = entrance.spoken(letters.length);
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: letters.take(spoken).string),
                TextSpan(
                  text: letters.skip(spoken).string,
                  style: const TextStyle(color: Colors.transparent),
                ),
              ],
            ),
            style: style,
            // A frase inteira, uma vez. Letra a letra o leitor repetiria.
            semanticsLabel: text,
          );
        },
      ),
    );
  }
}

/// Frase digitada em Anybody.
///
/// O [FitText] mede o que recebe, então uma frase pela metade sairia com outra
/// letra e outra quebra. Aqui as linhas e a largura da letra são decididas com
/// a frase inteira, e cada [FitText] só escreve o pedaço já dito.
class TypedFitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TodayEntrance entrance;

  const TypedFitText(
    this.text, {
    super.key,
    required this.style,
    required this.entrance,
  });

  /// Os mesmos limites do [FitText]: estreita até o confortável, quebra, e só
  /// então estreita até o mínimo e diminui o corpo.
  static const _comfort = 78.0;
  static const _narrowest = 62.0;
  static const _minScale = 0.62;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: maxSpeechScale,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaler = MediaQuery.textScalerOf(context);
            final (:lines, :style) = _compose(constraints.maxWidth, scaler);
            final height = scaler.scale(style.fontSize!) * (style.height ?? 1);

            return AnimatedBuilder(
              animation: entrance.progress,
              builder: (context, _) {
                var left = entrance.spoken(text.characters.length);
                final rows = <Widget>[];
                for (final line in lines) {
                  final said = line.characters.take(math.max(0, left)).string;
                  // O espaço da quebra também conta como letra dita.
                  left -= line.characters.length + 1;
                  rows.add(
                    SizedBox(
                      width: double.infinity,
                      height: height,
                      child: said.trim().isEmpty
                          ? null
                          : FitText(said, style: style),
                    ),
                  );
                }
                return Column(mainAxisSize: MainAxisSize.min, children: rows);
              },
            );
          },
        ),
      ),
    );
  }

  ({List<String> lines, TextStyle style}) _compose(
    double available,
    TextScaler scaler,
  ) {
    // A folga evita que o arredondamento faça o FitText estreitar de novo.
    final room = math.max(0.0, available - 1);
    final words = text.split(' ');

    var lines = [text];
    var width = _letterFor(lines, room, scaler);
    if (width < _comfort && words.length > 1) {
      // A quebra que deixa as duas linhas mais parelhas.
      final split =
          [
            for (var i = 1; i < words.length; i++)
              [words.take(i).join(' '), words.skip(i).join(' ')],
          ].reduce(
            (a, b) => _widest(b, 100, scaler) < _widest(a, 100, scaler) ? b : a,
          );
      final fitted = _letterFor(split, room, scaler);
      if (fitted > width) {
        width = fitted;
        lines = split;
      }
    }

    var scale = 1.0;
    if (width < _narrowest) {
      width = _narrowest;
      scale = (room / _widest(lines, _narrowest, scaler)).clamp(_minScale, 1.0);
    }
    return (
      lines: lines,
      style: _at(width).copyWith(fontSize: style.fontSize! * scale),
    );
  }

  /// Largura de letra (até 100) em que todas as [lines] cabem em [room]. Entre
  /// 50 e 100 a Anybody cresce em linha reta.
  double _letterFor(List<String> lines, double room, TextScaler scaler) {
    final normal = _widest(lines, 100, scaler);
    if (normal <= room) return 100;
    final thin = _widest(lines, 50, scaler);
    if (normal - thin < 0.01) return 0;
    return 50 + 50 * (room - thin) / (normal - thin);
  }

  double _widest(List<String> lines, double width, TextScaler scaler) {
    var widest = 0.0;
    for (final line in lines) {
      final painter = TextPainter(
        text: TextSpan(text: line.toUpperCase(), style: _at(width)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest;
  }

  TextStyle _at(double width) => style.copyWith(
    fontVariations: [
      for (final v in style.fontVariations ?? const <FontVariation>[])
        if (v.axis != 'wdth') v,
      FontVariation('wdth', width),
    ],
  );
}
