import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/today/today_banner_top.dart';
import 'package:mobile/widgets/today/today_call_top.dart';
import 'package:mobile/widgets/today/today_top_parts.dart';

/// O que o topo da aba Rolês mostra, já com o filtro de categoria aplicado.
@immutable
class TodayTopData {
  /// 'Quinta, 12 de setembro'. Vem de quem monta a tela, que sabe quando o dia
  /// vira.
  final String date;

  final TodaySituation situation;

  /// Situação sem o filtro. É ela que escolhe a pose e dispara a entrada:
  /// filtrar muda texto e número, não o mascote.
  final TodaySituation overall;

  /// Nula enquanto carrega.
  final MascotPose? pose;

  /// Filtro ativo. Nulo = tudo.
  final String? category;

  final int nowCount;
  final int laterCount;

  /// O próximo rolê a começar, hoje ou na semana.
  final EventModel? next;

  /// O rolê do balão: [next] ou, sem nenhum por vir, um que está rolando.
  final EventModel? featured;

  /// O lugar mais cheio agora, para quando a semana está vazia.
  final PlaceModel? hotPlace;

  const TodayTopData({
    required this.date,
    required this.situation,
    required this.overall,
    this.pose,
    this.category,
    this.nowCount = 0,
    this.laterCount = 0,
    this.next,
    this.featured,
    this.hotPlace,
  });

  bool get _nothingToday =>
      situation == TodaySituation.nothing ||
      situation == TodaySituation.emptyWeek;

  /// 'Nada em Baladas hoje', quando é o filtro que está vazio.
  String? get emptyFilterLabel =>
      category != null && _nothingToday ? 'Nada em $category hoje' : null;

  /// A frase do mascote. Quando o filtro desmente a frase da pose ("É agora!"
  /// sem nada na categoria), entra uma que continua verdadeira.
  String speechFor(TodayTopVariant variant) {
    if (variant == TodayTopVariant.call && emptyFilterLabel != null) {
      return emptyFilterLabel!;
    }
    if (situation.mood == overall.mood) return pose?.speech ?? '';
    return _nothingToday ? 'E sem o filtro?' : 'Olha o que achei';
  }
}

/// Topo da aba Rolês: a resposta da noite, com o mascote.
///
/// Desenha o topo sorteado ([variant]) e cuida da entrada: o mascote chega e a
/// frase dele é digitada. Toca quando a aba aparece, quando a situação da
/// noite muda e quando o app conta como aberto de novo ([opening]). Com a aba
/// fora da vista nada anda, e parado o mascote não se mexe: ele só tem a
/// entrada, sem laço de repouso.
class TodayTop extends StatefulWidget {
  final TodayTopVariant variant;
  final TodayTopData data;
  final int opening;

  /// A aba está à vista.
  final bool visible;

  /// Poses que podem entrar quando os dados chegarem. Os desenhos são
  /// carregados desde já, para a entrada não começar sem o mascote.
  final List<MascotPose> upcoming;

  final VoidCallback onRetry;

  const TodayTop({
    super.key,
    required this.variant,
    required this.data,
    required this.opening,
    required this.visible,
    this.upcoming = const [],
    required this.onRetry,
  });

  @override
  State<TodayTop> createState() => _TodayTopState();
}

class _TodayTopState extends State<TodayTop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _preloaded;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TodayEntrance.duration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _preload();
    if (context.reduceMotion) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _play();
    }
  }

  @override
  void didUpdateWidget(TodayTop old) {
    super.didUpdateWidget(old);
    _preload();
    if (old.visible != widget.visible ||
        old.opening != widget.opening ||
        old.data.overall != widget.data.overall) {
      _play();
    }
  }

  void _preload() {
    if (widget.upcoming.isEmpty || _preloaded == widget.opening) return;
    _preloaded = widget.opening;
    for (final pose in widget.upcoming) {
      final (asset, size) = switch (widget.variant) {
        TodayTopVariant.banner => TodayBannerTop.mascotFor(context, pose),
        TodayTopVariant.call => TodayCallTop.mascotFor(context, pose),
      };
      precacheImage(
        TodayMascot.provider(context, asset, size),
        context,
        onError: (_, _) {},
      );
    }
  }

  void _play() {
    if (context.reduceMotion) {
      _controller.value = 1;
      return;
    }
    // Fora da vista fica no começo, pronto para a próxima entrada.
    _controller.value = 0;
    if (widget.visible && widget.data.pose != null) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entrance = TodayEntrance(_controller);
    return RepaintBoundary(
      child: SafeArea(
        // O alto já vem reservado pelo `StatusBarSliver`.
        top: false,
        bottom: false,
        child: switch (widget.variant) {
          TodayTopVariant.banner => TodayBannerTop(
            data: widget.data,
            entrance: entrance,
            onRetry: widget.onRetry,
          ),
          TodayTopVariant.call => TodayCallTop(
            data: widget.data,
            entrance: entrance,
            onRetry: widget.onRetry,
          ),
        },
      ),
    );
  }
}

/// A linha do tempo da entrada: 700ms, metade para o mascote chegar e metade
/// para ele falar.
class TodayEntrance {
  final Animation<double> progress;

  const TodayEntrance(this.progress);

  static const _arrive = AppMotion.enterDuration;
  static const _speak = AppMotion.enterDuration;
  static const duration = Duration(milliseconds: 700);

  /// Teto por letra, para frase curta não sair arrastada.
  static const _letter = Duration(milliseconds: 30);

  double get _ms => progress.value * duration.inMilliseconds;

  /// O mascote chegando, de 0 a 1, passando um pouco do ponto antes de assentar.
  double get arrival => AppMotion.emphasis.transform(
    (_ms / _arrive.inMilliseconds).clamp(0.0, 1.0),
  );

  /// O balão surgindo, junto com ele.
  double get bubble => AppMotion.enter.transform(
    (_ms / AppMotion.normal.inMilliseconds).clamp(0.0, 1.0),
  );

  /// Balanço de quem acabou de parar, em radianos: some até o fim.
  double get sway {
    final t = progress.value;
    return math.sin(t * math.pi * 4) * 0.06 * (1 - t);
  }

  /// Quantas de [total] letras já foram ditas.
  int spoken(int total) {
    if (progress.value >= 1) return total;
    final elapsed = _ms - _arrive.inMilliseconds;
    if (elapsed <= 0 || total == 0) return 0;
    final step = math.min(
      _letter.inMilliseconds.toDouble(),
      _speak.inMilliseconds / total,
    );
    return math.min(total, (elapsed / step).floor());
  }
}
