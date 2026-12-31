import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regras do topo da aba Rolês, sem nada de tela: em que pé está a noite,
/// qual topo e qual pose saem no sorteio e que rolê o mascote indica.
///
/// Quem desenha é `widgets/today/`.

/// Os dois topos que existem. Cada abertura do app sorteia um.
enum TodayTopVariant {
  /// A: o mascote se debruça numa faixa de rua que traz a resposta.
  banner,

  /// B: o mascote fala num balão que abre um rolê.
  call,
}

/// O que dá para dizer sobre a noite com os dados que a tela tem.
enum TodaySituation {
  loading,

  /// A busca falhou e o que há em memória não basta para dizer "nada hoje".
  failed,
  now,
  later,

  /// Nada hoje, mas a semana tem.
  nothing,
  emptyWeek;

  /// Grupo de poses. Nulo enquanto carrega: o mascote entra com a resposta.
  MascotMood? get mood => switch (this) {
    loading => null,
    failed => MascotMood.offline,
    now => MascotMood.now,
    later => MascotMood.later,
    nothing || emptyWeek => MascotMood.quiet,
  };
}

TodaySituation todaySituation({
  required bool loading,
  required bool failed,
  required bool hasNow,
  required bool hasLater,
  required bool hasWeek,
}) {
  if (hasNow) return TodaySituation.now;
  if (hasLater) return TodaySituation.later;
  if (loading) return TodaySituation.loading;
  if (failed) return TodaySituation.failed;
  return hasWeek ? TodaySituation.nothing : TodaySituation.emptyWeek;
}

/// O que começa primeiro em [events]. Empate na hora fica com o sorteio da
/// abertura ([tieBreaker]); a ordem por id impede a escolha de mudar quando a
/// API devolve a mesma lista embaralhada.
EventModel? firstToStart(List<EventModel> events, int tieBreaker) {
  if (events.isEmpty) return null;
  final start = events
      .map((e) => e.dataDoEvento)
      .reduce((a, b) => b.isBefore(a) ? b : a);
  final tied =
      events.where((e) => e.dataDoEvento.isAtSameMomentAs(start)).toList()
        ..sort((a, b) => (a.id ?? a.titulo).compareTo(b.id ?? b.titulo));
  return tied[tieBreaker % tied.length];
}

enum MascotMood { now, later, quiet, offline }

/// Uma pose do mascote e o que ele diz com ela.
class MascotPose {
  final String asset;

  /// Pose usada na faixa, onde ele fica à direita e precisa apontar para o
  /// outro lado. Nula: a mesma.
  final String? bannerAsset;

  final String speech;

  /// Quanto da pose aparece acima da faixa, de cima para baixo. Cada valor
  /// deixa mãos e objetos inteiros à vista e só as pernas atrás.
  final double aboveBanner;

  /// Só entra no sorteio a partir desta hora.
  final int fromHour;

  const MascotPose(
    this.asset,
    this.speech, {
    this.bannerAsset,
    this.aboveBanner = 0.72,
    this.fromHour = 0,
  });
}

const _face = 'assets/img/icon-mascote';
const _acts = 'assets/img/icon-mascote_atividades';

/// O elenco. Cada arquivo precisa estar no `pubspec.yaml`.
const mascotCast = <MascotMood, List<MascotPose>>{
  MascotMood.now: [
    MascotPose('$_face/02_comemorando.png', 'Bora lá!'),
    MascotPose('$_face/13_vitoria.png', 'É agora!'),
    MascotPose(
      '$_face/14_apontando.png',
      'Tá rolando,\u00A0ó',
      bannerAsset: '$_face/28_apontando_esquerda.png',
      aboveBanner: 0.77,
    ),
    MascotPose('$_face/03_surpreso.png', 'Eita, já começou'),
    MascotPose('$_acts/15_selfie.png', 'Partiu?'),
  ],
  MascotMood.later: [
    MascotPose('$_face/16_confiante.png', 'Hoje tem, viu?', aboveBanner: 0.78),
    MascotPose(
      '$_acts/01_escovando_dentes.png',
      'Só vou me arrumar',
      aboveBanner: 0.8,
      fromHour: 17,
    ),
    MascotPose('$_acts/08_no_celular.png', 'Chama a galera'),
    MascotPose('$_acts/13_ouvindo_musica.png', 'Já tô no clima'),
    MascotPose(
      '$_face/24_pensativo_sorriso.png',
      'Qual vai ser?',
      aboveBanner: 0.79,
    ),
  ],
  MascotMood.quiet: [
    MascotPose(
      '$_face/07_bracos_cruzados.png',
      'Hoje fico por aqui',
      aboveBanner: 0.77,
    ),
    MascotPose(
      '$_face/27_bocejando_oculos_com_braco.png',
      'Hoje tá quieto',
      aboveBanner: 0.78,
    ),
    MascotPose(
      '$_acts/10_comendo_pizza.png',
      'Hoje é pizza',
      aboveBanner: 0.81,
    ),
    MascotPose('$_face/06_desconfiado.png', 'Ué, nada hoje?'),
    MascotPose(
      '$_acts/02_tomando_cafe.png',
      'Hoje eu descanso',
      aboveBanner: 0.8,
    ),
  ],
  MascotMood.offline: [
    MascotPose(
      '$_face/12_serio_mao_na_cintura.png',
      'Sem sinal por aqui',
      aboveBanner: 0.78,
    ),
  ],
};

/// O sorteio de uma abertura do app.
///
/// Topo e pose saem uma vez e ficam: trocar de aba, rolar, filtrar ou
/// recarregar não mexe neles. Só um processo novo, ou a volta depois de
/// [awayToRedraw] em segundo plano, sorteia de novo.
///
/// A pose nunca repete a última do mesmo grupo, nem de uma abertura para a
/// outra: a última fica no aparelho. Se essa leitura falhar, o pior que
/// acontece é uma repetição.
///
/// Ele mesmo acompanha o app ir e voltar do segundo plano ([watchApp]), então
/// a regra vale também sem a tela montada. Avisa quem escuta a cada sorteio.
class TodayDraw extends ChangeNotifier with WidgetsBindingObserver {
  TodayDraw({
    Random? random,
    DateTime Function()? now,
    TodayTopVariant? variant,
  }) : _random = random ?? Random(),
       _now = now ?? DateTime.now,
       _forced = variant ?? _fromEnvironment {
    _draw();
  }

  /// O do processo: sobrevive a sair da conta e entrar de novo.
  static final TodayDraw shared = TodayDraw();

  static const awayToRedraw = Duration(minutes: 30);
  static const _storageTimeout = Duration(milliseconds: 300);
  static const _keyPrefix = 'today_last_pose_';

  /// `--dart-define=VIBESTER_TOPO=a|b` fixa o topo, só em debug.
  static TodayTopVariant? get _fromEnvironment {
    if (!kDebugMode) return null;
    return switch (const String.fromEnvironment('VIBESTER_TOPO')) {
      'a' => TodayTopVariant.banner,
      'b' => TodayTopVariant.call,
      _ => null,
    };
  }

  final Random _random;
  final DateTime Function() _now;
  final TodayTopVariant? _forced;

  final _last = <MascotMood, String>{};
  final _poses = <MascotMood, MascotPose>{};
  Future<void>? _loading;
  DateTime? _awaySince;
  bool _watching = false;

  /// O relógio do sorteio.
  DateTime now() => _now();

  late TodayTopVariant _variant;
  TodayTopVariant get variant => _variant;

  late int _tieBreaker;

  /// Desempate entre rolês que começam na mesma hora.
  int get tieBreaker => _tieBreaker;

  /// Muda a cada sorteio; a tela usa para repetir a entrada.
  int _opening = 0;
  int get opening => _opening;

  bool _ready = false;

  /// As últimas poses já foram lidas (ou a leitura desistiu).
  bool get isReady => _ready;

  void _draw() {
    _variant =
        _forced ??
        (_random.nextBool() ? TodayTopVariant.banner : TodayTopVariant.call);
    _tieBreaker = _random.nextInt(1 << 20);
    _poses.clear();
    _opening++;
  }

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _storageTimeout,
      );
      for (final mood in MascotMood.values) {
        final saved = prefs.getString('$_keyPrefix${mood.name}');
        if (saved != null) _last.putIfAbsent(mood, () => saved);
      }
    } catch (e) {
      debugPrint('Não foi possível ler a última pose: $e');
    }
    _ready = true;
  }

  /// A pose de [mood] nesta abertura: sorteada na primeira vez, a mesma daí
  /// em diante. Conta como vista, e a próxima abertura não a repete.
  MascotPose poseFor(MascotMood mood) {
    final pose = peek(mood);
    if (_last[mood] != pose.asset) {
      _last[mood] = pose.asset;
      unawaited(_save(mood, pose));
    }
    return pose;
  }

  /// A pose que [poseFor] vai devolver, sem contar como vista: serve para
  /// carregar o desenho antes de a situação ser conhecida.
  MascotPose peek(MascotMood mood) => _poses[mood] ??= _pick(mood);

  MascotPose _pick(MascotMood mood) {
    final hour = _now().hour;
    final cast = mascotCast[mood]!.where((p) => hour >= p.fromHour).toList();
    final fresh = cast.where((p) => p.asset != _last[mood]).toList();
    final options = fresh.isEmpty ? cast : fresh;
    return options[_random.nextInt(options.length)];
  }

  Future<void> _save(MascotMood mood, MascotPose pose) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_keyPrefix${mood.name}', pose.asset);
    } catch (e) {
      debugPrint('Não foi possível guardar a pose: $e');
    }
  }

  /// Começa a acompanhar o app. Pode ser chamado mais de uma vez.
  void watchApp() {
    if (_watching) return;
    _watching = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) appPaused();
    if (state == AppLifecycleState.resumed) appResumed();
  }

  void appPaused() => _awaySince ??= _now();

  /// Devolve se a volta contou como abertura nova.
  bool appResumed() {
    final since = _awaySince;
    _awaySince = null;
    if (since == null || _now().difference(since) < awayToRedraw) return false;
    _draw();
    notifyListeners();
    return true;
  }
}
