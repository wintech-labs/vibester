import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/nearby_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/cards/event/event_poster_card.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/place/place_tile.dart';
import 'package:mobile/widgets/common/section_header.dart';
import 'package:mobile/widgets/common/status_bar_sliver.dart';
import 'package:mobile/widgets/common/vibester_chip.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/motion/staggered_entrance.dart';
import 'package:mobile/widgets/today/today_top.dart';
import 'package:provider/provider.dart';

/// HOJE — a tela de descoberta do Vibester.
///
/// A Home anterior era um `TabBar` de três abas (FEED / DESTAQUES / EM ALTA)
/// onde a pergunta central do produto — *o que eu faço hoje?* — não era
/// respondida por nenhuma delas isoladamente: destaques trazia carrossel
/// automático de eventos da semana misturado com ofertas fictícias, e "em
/// alta" era uma lista de estabelecimentos com busca.
///
/// Aqui a tela é uma sequência editorial, e cada bloco responde uma
/// pergunta concreta, na ordem em que ela ocorre a quem está decidindo o
/// rolê:
///
/// ```text
/// ACONTECENDO AGORA   → dá pra sair agora?   (carrossel automático)
/// AINDA HOJE          → e mais tarde?
/// PERTO DE VOCÊ       → o que tem do meu lado?
/// EM ALTA             → onde tem gente?
/// ESSA SEMANA         → e se eu quiser planejar?
/// ```
///
/// As seções que não têm dado real simplesmente não aparecem — a tela nunca
/// mostra um trilho vazio nem uma promessa que os
/// dados não sustentam. A seção de "ofertas exclusivas" da versão anterior
/// foi removida: ela era alimentada por uma lista fixa no código (descontos,
/// nomes de bares e condições inventados), e conteúdo fabricado apresentado
/// como oferta real não é opção.
///
/// **Quando o dia está vazio**, o bloco 02 não vira uma tela de "nada por
/// aqui": a semana sobe pro lugar dele, em carrossel, e o estado vazio de
/// verdade só aparece se a semana também estiver vazia. O aviso de que hoje
/// não tem nada continua sendo dado — vai no subtítulo da seção, senão o
/// usuário lê os cards da semana como se fossem de hoje.
///
/// **O topo** ([TodayTop]) responde antes de tudo isso, com um dos dois
/// desenhos sorteados pelo [TodayDraw]. No que traz o balão, o rolê indicado
/// ali sai da lista de baixo.
class TodayScreen extends StatefulWidget {
  /// Se a aba está à vista. A tela continua montada quando a pessoa troca de
  /// aba, então é a casca quem avisa. Nulo = sempre à vista.
  final ValueListenable<bool>? visible;

  /// O sorteio do topo. Nulo = o do processo.
  final TodayDraw? draw;

  const TodayScreen({super.key, this.visible, this.draw});

  @override
  State<TodayScreen> createState() => TodayScreenState();
}

/// Os rolês da tela, separados por quando acontecem.
typedef _Agenda = ({
  List<EventModel> now,
  List<EventModel> later,
  List<EventModel> week,
});

class TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  /// Categoria selecionada na régua de filtros. Nula = tudo.
  String? _category;

  final _scrollController = ScrollController();
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  /// Muda a cada reset para a régua de categorias nascer de novo, rolada até
  /// o começo — senão "Tudo" ficaria selecionado fora da vista.
  int _railGeneration = 0;

  /// Impede dois resets empilhados por toques seguidos no botão.
  bool _resetting = false;

  late final TodayDraw _draw = widget.draw ?? TodayDraw.shared;

  /// A primeira busca já foi pedida. Antes disso, lista vazia não quer dizer
  /// dia vazio.
  bool _asked = false;

  /// Já houve uma resposta sobre a noite. Recarregar um dia vazio não volta o
  /// topo para o esqueleto.
  bool _answered = false;

  /// De minuto em minuto confere se um rolê começou ou acabou. Só anda com a
  /// aba à vista.
  Timer? _clock;
  String _shownAgenda = '';

  bool get _visible => widget.visible?.value ?? true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.visible?.addListener(_onVisibility);
    _runClock();
    _draw
      ..watchApp()
      ..addListener(_onNewOpening);
    if (!_draw.isReady) {
      _draw.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      if (mounted) setState(() => _asked = true);
    });
  }

  /// O app voltou depois de tempo bastante para contar como aberto de novo: o
  /// que está em memória pode ser de outra noite. Sem `force`, o provider só
  /// busca o que venceu, e a localização não volta a pedir permissão.
  ///
  /// Até a resposta chegar, o topo não afirma um dia vazio com dado velho.
  void _onNewOpening() {
    setState(() => _answered = false);
    _load(askLocation: false);
  }

  void _onVisibility() {
    setState(() {});
    _runClock();
  }

  void _runClock() {
    _clock?.cancel();
    _clock = null;
    if (!_visible) return;
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final agenda = _agendaOf(context.read<EventsListProvider>());
      if (_signature(agenda) != _shownAgenda) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Mesmo sem sorteio novo, a hora andou enquanto o app estava fora.
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.visible?.removeListener(_onVisibility);
    _draw.removeListener(_onNewOpening);
    _clock?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  /// Chamado pela casca da Home quando o usuário toca em HOJE estando nela:
  /// tira o filtro, sobe até o topo e recarrega tudo.
  ///
  /// O recarregamento passa pelo `RefreshIndicator` em vez de chamar `_load`
  /// direto: assim o giro aparece e a pessoa vê que a tela está atualizando.
  Future<void> resetTab() async {
    if (_resetting) return;
    _resetting = true;

    setState(() {
      _category = null;
      _railGeneration++;
    });

    try {
      if (_scrollController.hasClients && _scrollController.offset > 0) {
        await _scrollController.animateTo(
          0,
          duration: AppMotion.slow,
          curve: AppMotion.standard,
        );
      }
      if (!mounted) return;
      await _refreshKey.currentState?.show();
    } finally {
      _resetting = false;
    }
  }

  Future<void> _load({bool force = false, bool askLocation = true}) async {
    if (!mounted) return;
    await Future.wait([
      context.read<EventsListProvider>().fetchEvents(force: force),
      context.read<EventsListProvider>().fetchWeekEvents(force: force),
      context.read<PlaceListProvider>().fetchPlaces(force: force),
      askLocation
          ? context.read<NearbyProvider>().load(force: force)
          : context.read<NearbyProvider>().loadIfAllowed(),
    ]);
  }

  /// Filtro por categoria, aplicado do lado do cliente sobre o que já está em
  /// memória: o backend não expõe filtro combinado de evento por categoria, e
  /// uma ida à rede a cada toque de chip deixaria o filtro lento justamente
  /// no gesto que precisa parecer instantâneo.
  bool _matches(String categoria) =>
      _category == null || categoryMatches(categoria, _category!);

  List<PlaceModel> _filterPlaces(List<PlaceModel> source) =>
      source.where((p) => _matches(p.categoria)).toList();

  _Agenda _agendaOf(EventsListProvider events) {
    int byStart(EventModel a, EventModel b) =>
        a.dataDoEvento.compareTo(b.dataDoEvento);

    // A semana sai da união de duas fontes, não só do endpoint /events/week:
    // ele responde por uma janela de datas que a tela não controla (pode
    // começar na segunda e vir cheio de coisa já passada, que o isUpcoming
    // corta), enquanto events.events já está em memória e costuma trazer bem
    // mais. Juntar as duas e deduplicar por id dá o que realmente existe de
    // futuro, sem depender do recorte que o backend escolheu.
    //
    // O que está rolando já fica de fora: depois da meia-noite, o rolê que
    // começou ontem não é "de hoje" e apareceria nas duas listas.
    String keyOf(EventModel e) => e.id ?? '${e.titulo}|${e.dataDoEvento}';
    final now = events.events.where((e) => e.isHappeningNow).toList();
    final seen = now.map(keyOf).toSet();
    return (
      now: now,
      later:
          events.events
              .where((e) => e.isToday && !e.isHappeningNow && e.isUpcoming)
              .toList()
            ..sort(byStart),
      week:
          [...events.weekEvents, ...events.events]
              .where((e) => e.isUpcoming && !e.isToday)
              .where((e) => seen.add(keyOf(e)))
              .toList()
            ..sort(byStart),
    );
  }

  _Agenda _filterAgenda(_Agenda all) {
    List<EventModel> only(List<EventModel> source) =>
        source.where((e) => _matches(e.categoria)).toList();
    return (now: only(all.now), later: only(all.later), week: only(all.week));
  }

  String _signature(_Agenda agenda) => [
    todayStamp(_draw.now()),
    for (final part in [agenda.now, agenda.later, agenda.week])
      part.map((e) => e.id ?? e.titulo).join(','),
  ].join('|');

  /// A situação da noite sem filtro: é ela que sabe se o app tem resposta.
  TodaySituation _overallOf(EventsListProvider events, _Agenda all) {
    final empty = events.events.isEmpty;
    final hasWeek = all.week.isNotEmpty;

    final situation = todaySituation(
      loading:
          !_draw.isReady ||
          !_answered &&
              (!_asked || events.isLoading || events.isLoadingWeek && !hasWeek),
      // Sem a lista de rolês, a semana sozinha não diz que hoje não tem nada. E
      // uma lista só com rolês passados não diz que não há nada marcado.
      failed: events.error != null && (empty || !hasWeek),
      hasNow: _draw.isReady && all.now.isNotEmpty,
      hasLater: _draw.isReady && all.later.isNotEmpty,
      hasWeek: hasWeek,
    );
    if (situation != TodaySituation.loading) {
      _answered = situation != TodaySituation.failed;
    }
    return situation;
  }

  TodayTopData _topData(
    TodaySituation overall,
    _Agenda agenda,
    List<PlaceModel> hot,
  ) {
    final unknown =
        overall == TodaySituation.loading || overall == TodaySituation.failed;
    final mood = overall.mood;
    // A semana pode trazer um rolê que começou ontem e ainda não acabou.
    final toCome = agenda.week.where((e) => !e.isHappeningNow).toList();
    final next =
        firstToStart(agenda.later, _draw.tieBreaker) ??
        firstToStart(toCome, _draw.tieBreaker);

    return TodayTopData(
      date: todayStamp(_draw.now()),
      situation: unknown
          ? overall
          : todaySituation(
              loading: false,
              failed: false,
              hasNow: agenda.now.isNotEmpty,
              hasLater: agenda.later.isNotEmpty,
              hasWeek: next != null,
            ),
      overall: overall,
      pose: mood == null ? null : _draw.poseFor(mood),
      category: _category,
      nowCount: agenda.now.length,
      laterCount: agenda.later.length,
      next: next,
      featured: next ?? firstToStart(agenda.now, _draw.tieBreaker),
      hotPlace: hot.firstOrNull,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final events = context.watch<EventsListProvider>();
    final places = context.watch<PlaceListProvider>();
    final nearby = context.watch<NearbyProvider>();

    final all = _agendaOf(events);
    _shownAgenda = _signature(all);
    final agenda = _filterAgenda(all);

    final hot =
        _filterPlaces(places.places).where((p) => p.nivelMovimento > 0).toList()
          ..sort((a, b) => b.nivelMovimento.compareTo(a.nivelMovimento));

    final nearbyPlaces = _filterPlaces(nearby.places);

    final overall = _overallOf(events, all);
    final top = _topData(overall, agenda, hot);
    final firstLoad =
        overall == TodaySituation.loading &&
        events.events.isEmpty &&
        places.places.isEmpty;

    // O rolê do balão não se repete na lista de baixo.
    final called =
        _draw.variant == TodayTopVariant.call &&
            top.situation != TodaySituation.failed &&
            top.situation != TodaySituation.loading
        ? top.featured
        : null;
    List<EventModel> rest(List<EventModel> source) => called == null
        ? source
        : source
              .where(
                (e) => called.id == null
                    ? !identical(e, called)
                    : e.id != called.id,
              )
              .toList();
    final happeningNow = rest(agenda.now);
    final laterToday = rest(agenda.later);
    final week = rest(agenda.week);

    // Nada hoje → a semana assume o lugar; nada hoje **e** nada na semana → aí
    // sim o estado vazio com a lua. E quando a semana assume aqui em cima, ela
    // não pode aparecer de novo lá embaixo.
    final weekTakesOver =
        agenda.now.isEmpty && agenda.later.isEmpty && week.isNotEmpty;

    // Contador das seções que realmente vão à tela: a primeira ganha o traço
    // de pincel.
    var section = 0;
    int next() => ++section;

    return Scaffold(
      backgroundColor: colors.noturno,
      body: RefreshIndicator(
        key: _refreshKey,
        color: colors.ambar,
        backgroundColor: colors.surface,
        onRefresh: () => _load(force: true),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Segura a régua de categorias abaixo do relógio ao rolar.
            const StatusBarSliver(),

            SliverToBoxAdapter(
              child: TodayTop(
                variant: _draw.variant,
                data: top,
                opening: _draw.opening,
                upcoming: overall == TodaySituation.loading && _draw.isReady
                    ? [for (final mood in MascotMood.values) _draw.peek(mood)]
                    : const [],
                visible: _visible,
                onRetry: () => _load(force: true),
              ),
            ),

            SliverPersistentHeader(
              pinned: true,
              delegate: _CategoryRailDelegate(
                selected: _category,
                onSelected: (value) => setState(() => _category = value),
                background: colors.noturno,
                generation: _railGeneration,
              ),
            ),

            if (firstLoad)
              const SliverToBoxAdapter(child: _HomeSkeleton())
            else ...[
              if (happeningNow.isNotEmpty)
                _EventCarousel(
                  title: 'Tá rolando',
                  events: happeningNow,
                  brush: next() == 1,
                  // Primeira seção da tela: é ela que participa da transição
                  // de Hero pro detalhe do evento.
                  hero: true,
                ),

              if (laterToday.isNotEmpty)
                _rail(
                  index: next(),
                  title: called == null ? 'Seu próximo rolê' : 'E mais tarde',
                  items: laterToday,
                ),

              if (weekTakesOver)
                _EventCarousel(
                  title: 'Dá pra se planejar',
                  events: week.take(12).toList(),
                  subtitle: _category == null
                      ? 'Isso é o que vem aí.'
                      : 'Isso é o que vem aí em $_category.',
                )
              else if (top.situation == TodaySituation.emptyWeek)
                SliverToBoxAdapter(child: _NothingToday(category: _category)),

              _NearbySection(places: nearbyPlaces, provider: nearby),

              if (hot.isNotEmpty) _HotSection(places: hot.take(5).toList()),

              if (week.isNotEmpty && !weekTakesOver)
                _WeekSection(events: week.take(6).toList()),
            ],

            const SliverToBoxAdapter(child: _Colophon()),
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpacing.dockGap),
            ),
          ],
        ),
      ),
    );
  }

  /// Trilho horizontal de cartazes de evento.
  Widget _rail({
    required int index,
    required String title,
    required List<EventModel> items,
  }) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            brush: index == 1,
            onActionTap: () =>
                Navigator.pushNamed(context, AppRoutes.eventList),
          ),
          // O cartaz acompanha a largura da tela (com o próximo aparecendo
          // pela metade na borda, que é o que convida a arrastar) em vez de
          // uma largura fixa em pixel, que em aparelho estreito não deixa
          // espaço pro "espia" e em tela larga fica pequena demais.
          _HeroRail(items: items, hero: index == 1),
        ],
      ),
    );
  }
}

class _HeroRail extends StatelessWidget {
  final List<EventModel> items;
  final bool hero;

  const _HeroRail({required this.items, required this.hero});

  @override
  Widget build(BuildContext context) {
    // Largura e altura vêm do próprio card: o trilho não tem opinião sobre o
    // tamanho do cartaz, só reserva a altura que ele declara.
    final width = EventPosterCard.railWidth(context);

    return SizedBox(
      height: EventPosterCard.railHeight(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        clipBehavior: Clip.none,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) => StaggeredEntrance(
          index: i,
          child: EventPosterCard(
            event: items[i],
            width: width,
            // Dois cartazes do mesmo evento em trilhos diferentes da mesma
            // tela dariam duas tags de Hero iguais e quebrariam a transição;
            // só o primeiro trilho participa dela.
            hero: hero,
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Régua de categorias (fixa no topo ao rolar)
// -----------------------------------------------------------------------

class _CategoryRailDelegate extends SliverPersistentHeaderDelegate {
  final String? selected;
  final ValueChanged<String?> onSelected;
  final Color background;

  /// Trocado a cada reset da tela: vira a chave da régua, que é recriada já
  /// rolada até o começo.
  final int generation;

  const _CategoryRailDelegate({
    required this.selected,
    required this.onSelected,
    required this.background,
    required this.generation,
  });

  /// Altura declarada da régua. O filho **precisa** preencher exatamente
  /// isto: um `SliverPersistentHeader` fixo que pinta menos do que declara
  /// dispara `layoutExtent exceeds paintExtent` e derruba o viewport inteiro.
  static const _extent = 60.0;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return SizedBox.expand(
      child: ColoredBox(
        color: background,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VibesterChipRail(
              key: ValueKey(generation),
              children: [
                VibesterChip(
                  label: 'Tudo',
                  selected: selected == null,
                  onTap: () => onSelected(null),
                ),
                // Interesses do usuário primeiro (escolhidos no onboarding e
                // guardados localmente), depois o resto — a régua abre no que
                // ele curte sem esconder nada.
                for (final interest in [
                  ...InterestsStorage.selected,
                  ...defaultInterests.where((i) => !i.selected),
                ])
                  VibesterChip(
                    label: interest.label,
                    emoji: interest.emoji,
                    selected: selected == interest.label,
                    onTap: () => onSelected(
                      selected == interest.label ? null : interest.label,
                    ),
                  ),
              ],
            ),
            // Fio que só aparece quando há conteúdo passando por baixo — marca
            // que a régua está fixa, sem sombra pesada.
            AnimatedOpacity(
              opacity: overlaps || shrinkOffset > 0 ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Container(height: 1, color: context.colors.hairline),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_CategoryRailDelegate old) =>
      old.selected != selected ||
      old.background != background ||
      old.generation != generation;
}

// -----------------------------------------------------------------------
// Seções
// -----------------------------------------------------------------------

/// Carrossel de eventos que anda sozinho. Usado em "Acontecendo agora" e em
/// "Essa semana" quando ela ocupa o lugar do dia vazio.
///
/// O card é o mesmo [EventPosterCard] usado no trilho de "Ainda hoje"
/// (variante `hero`, cartaz com imagem e texto por cima),
/// em vez de um cartão próprio: o carrossel é só um *layout* diferente
/// (`PageView` de um item por vez) para o mesmo componente de evento do
/// resto do app, não uma composição visual à parte.
///
/// `PageView` com `viewportFraction` abaixo de 1 e `padEnds: false` é o que
/// deixa a borda do próximo card à mostra e convida a arrastar.
///
/// O avanço automático foi mantido, com três diferenças em relação ao
/// original: o timer é anulável e cancelado no `dispose` (não explode se a
/// tela morrer antes do primeiro tick), ele reinicia a contagem quando o
/// usuário arrasta — em vez de puxar o card da mão dele no meio do gesto — e
/// a volta pro começo é `jumpToPage`, não `animateToPage`: animar do último
/// pro primeiro é o que fazia o carrossel rebobinar passando por todos os
/// cards de trás pra frente.
class _EventCarousel extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<EventModel> events;

  /// Traço de pincel no cabeçalho — só na primeira seção da tela.
  final bool brush;

  /// Se os cartazes participam do Hero pro detalhe. Só uma seção por tela
  /// pode ligar isso, senão o mesmo evento gera duas tags iguais.
  final bool hero;

  const _EventCarousel({
    required this.title,
    required this.events,
    this.subtitle,
    this.brush = false,
    this.hero = false,
  });

  @override
  State<_EventCarousel> createState() => _EventCarouselState();
}

class _EventCarouselState extends State<_EventCarousel> {
  /// Fração da viewport que cada página ocupa. É o valor que faz o cartaz da
  /// semana sair com a mesma largura do cartaz dos trilhos
  /// (`EventPosterCard.railWidth`, 74% da tela) — a semana é a mesma fileira
  /// de opções das outras seções, só que andando sozinha. O que sobra à
  /// direita é o próximo cartaz espiando.
  static const _viewportFraction = 0.82;

  /// Teto de largura do cartaz. O `viewportFraction` é relativo à tela, e sem
  /// isso o card viraria um pôster de 600pt em tablet.
  static const _maxCardWidth = 340.0;

  static const _cardGap = AppSpacing.md;
  static const _interval = Duration(seconds: 4);
  static const _transition = Duration(milliseconds: 700);

  final _controller = PageController(viewportFraction: _viewportFraction);
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(covariant _EventCarousel old) {
    super.didUpdateWidget(old);
    // A lista muda quando o filtro de categoria muda, e o índice atual pode
    // acabar apontando pra fora dela.
    if (old.events.length != widget.events.length) {
      _page = _page.clamp(0, math.max(0, widget.events.length - 1));
      _restart();
    }
  }

  void _restart() {
    _timer?.cancel();
    if (widget.events.length < 2) return;
    _timer = Timer.periodic(_interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || !_controller.hasClients) return;
    // Quem desligou animações no sistema não quer carrossel andando sozinho.
    if (MediaQuery.disableAnimationsOf(context)) return;

    final next = _page + 1;
    if (next >= widget.events.length) {
      _controller.jumpToPage(0);
      _page = 0;
      return;
    }
    _controller.animateToPage(
      next,
      duration: _transition,
      curve: Curves.easeInOut,
    );
    _page = next;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A conta parte do que sobra depois da margem lateral padrão de tela: o
    // primeiro card encosta no mesmo lugar que todo o resto do conteúdo, e o
    // `viewportFraction` abaixo de 1 é o que deixa o próximo espiar na borda
    // direita. A proporção do cartaz é a mesma do card em qualquer trilho.
    final pageWidth =
        (MediaQuery.sizeOf(context).width - AppSpacing.screen) *
        _viewportFraction;
    final cardWidth = math.min(pageWidth - _cardGap, _maxCardWidth);
    final cardHeight = cardWidth / EventPosterCard.posterAspect;

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: widget.title,
            subtitle: widget.subtitle,
            brush: widget.brush,
            onActionTap: () =>
                Navigator.pushNamed(context, AppRoutes.eventList),
          ),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.screen),
            child: SizedBox(
              height: cardHeight,
              child: NotificationListener<UserScrollNotification>(
                // Mão no carrossel zera a contagem: o próximo salto
                // automático só vem 4s depois que a pessoa parou de mexer.
                onNotification: (_) {
                  _restart();
                  return false;
                },
                child: PageView.builder(
                  padEnds: false,
                  controller: _controller,
                  onPageChanged: (i) => _page = i,
                  clipBehavior: Clip.none,
                  itemCount: widget.events.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(right: _cardGap),
                    child: EventPosterCard(
                      event: widget.events[i],
                      width: cardWidth,
                      hero: widget.hero,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NearbySection extends StatelessWidget {
  final List<PlaceModel> places;
  final NearbyProvider provider;

  const _NearbySection({required this.places, required this.provider});

  @override
  Widget build(BuildContext context) {
    final Widget body;

    if (provider.status == LocationStatus.unavailable) {
      body = _InlineNotice(
        icon: Icons.location_off_outlined,
        message:
            'Liga a localização pra gente mostrar o que tá acontecendo do '
            'seu lado.',
        actionLabel: 'Permitir',
        onAction: provider.allowLocation,
      );
    } else if (provider.isLoading && places.isEmpty) {
      body = _RailSkeleton(
        height: PlaceTile.railHeight(context),
        itemWidth: PlaceTile.railWidth,
      );
    } else if (provider.error != null && places.isEmpty) {
      body = _InlineNotice(
        icon: Icons.wifi_off_rounded,
        message: provider.error!,
        actionLabel: 'Tentar de novo',
        onAction: () => provider.load(force: true),
      );
    } else if (places.isEmpty) {
      body = const _InlineNotice(
        icon: Icons.explore_off_outlined,
        message: 'Nada cadastrado num raio de 15km por enquanto.',
      );
    } else {
      body = SizedBox(
        height: PlaceTile.railHeight(context),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          itemCount: places.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
          itemBuilder: (context, i) => StaggeredEntrance(
            index: i,
            child: PlaceTile(
              place: places[i],
              variant: PlaceTileVariant.rail,
              hero: false,
            ),
          ),
        ),
      );
    }

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: 'Do seu lado'),
          body,
        ],
      ),
    );
  }
}

class _HotSection extends StatelessWidget {
  final List<PlaceModel> places;

  const _HotSection({required this.places});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Onde tem gente',
            subtitle: 'Os mais cheios agora',
            onActionTap: () =>
                Navigator.pushNamed(context, AppRoutes.hotPlaces),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              children: [
                for (final (i, place) in places.indexed)
                  StaggeredEntrance(
                    index: i,
                    child: PlaceTile(place: place, hero: false),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekSection extends StatelessWidget {
  final List<EventModel> events;

  const _WeekSection({required this.events});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Dá pra se planejar',
            onActionTap: () =>
                Navigator.pushNamed(context, AppRoutes.eventList),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              children: [
                for (final (i, event) in events.indexed)
                  StaggeredEntrance(
                    index: i,
                    child: EventPosterCard(
                      event: event,
                      variant: EventCardVariant.wide,
                      hero: false,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Estados
// -----------------------------------------------------------------------

/// Último recurso: não há nada hoje **nem** na semana (ou nada nessa
/// categoria). O texto muda conforme o motivo, porque "nada por aqui" sem
/// explicar o filtro ativo faz o usuário achar que o app está quebrado.
class _NothingToday extends StatelessWidget {
  final String? category;

  const _NothingToday({required this.category});

  @override
  Widget build(BuildContext context) {
    return VibesterState(
      headline: 'Hoje tá quieto',
      message: category == null
          ? 'Nenhum evento marcado pra hoje nem pra essa semana. Dá uma '
                'olhada nos lugares em alta enquanto isso.'
          : 'Nenhum rolê de $category por aqui. Tira o filtro pra ver o resto '
                'do que tá rolando.',
      icon: Icons.nightlight_outlined,
    );
  }
}

/// Aviso curto dentro de uma seção — não ocupa a tela toda como
/// [VibesterState], porque o resto da Home continua útil.
class _InlineNotice extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _InlineNotice({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.sm,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22, color: colors.ambar),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    message,
                    style: context.typography.bodyMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              VibesterButton(
                label: actionLabel!,
                onPressed: onAction,
                compact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Esqueleto da primeira carga: reproduz o ritmo da tela (um trilho de
/// cartazes, um de lugares) pra a página não pular quando os dados chegam.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xl),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: VibesterSkeleton(width: 180, height: 26),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Mesma medida do cartaz de verdade: quando os dados chegam, a
        // página não pula.
        _RailSkeleton(
          height: EventPosterCard.railHeight(context),
          itemWidth: EventPosterCard.railWidth(context),
        ),
        const SizedBox(height: AppSpacing.xxl),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: VibesterSkeleton(width: 140, height: 26),
        ),
        const SizedBox(height: AppSpacing.lg),
        _RailSkeleton(
          height: PlaceTile.railHeight(context),
          itemWidth: PlaceTile.railWidth,
        ),
      ],
    );
  }
}

class _RailSkeleton extends StatelessWidget {
  final double height;
  final double itemWidth;

  const _RailSkeleton({required this.height, required this.itemWidth});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (_, _) => VibesterSkeleton(
          width: itemWidth,
          height: height,
          borderRadius: AppRadius.mdAll,
        ),
      ),
    );
  }
}

/// Fecho da página — o "assinado" do cartaz. Encerra o scroll em vez de
/// deixar a lista terminar no vazio.
class _Colophon extends StatelessWidget {
  const _Colophon();

  /// O par oficial: "STER" branco no escuro, preto no claro.
  static const _logo = 'assets/img/logo/tipografia.png';
  static const _logoLight = 'assets/img/logo/tipografia_preto.png';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final logo = Theme.of(context).brightness == Brightness.light
        ? _logoLight
        : _logo;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.huge,
        AppSpacing.screen,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: 0.4,
            child: Image.asset(
              logo,
              height: 22,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Chegou até aqui. Puxa pra atualizar.',
            style: context.typography.meta.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
