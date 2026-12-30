import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/models/highlights/highlight_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/feed/publication_list_provider.dart';
import 'package:mobile/providers/place/nearby_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/preferences/preferences_provider.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/models/interaction/interaction_event_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/routes/route_observer.dart';
import 'package:mobile/screens/feed/place_publications_screen.dart';
import 'package:mobile/service/highlights/highlights_service.dart';
import 'package:mobile/service/interaction/interaction_tracker.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/feed_mix.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/feed/publication_card.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/feed/event_line.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/feed/interest_choice_view.dart';
import 'package:mobile/widgets/feed/nearby_tip_line.dart';
import 'package:mobile/widgets/feed/place_spotlight_view.dart';
import 'package:mobile/widgets/feed/same_place_strip.dart';
import 'package:mobile/widgets/motion/staggered_entrance.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';
import 'package:mobile/widgets/tracking/tracked_feed_item.dart';
import 'package:provider/provider.dart';

/// FEED — o que as pessoas estão postando.
///
/// Mudou de lugar na arquitetura: era a primeira aba *dentro* da Home, ou
/// seja, a tela que abria o app era a rede social, e a descoberta ficava
/// escondida atrás de uma segunda aba. Aqui o feed é um destino próprio, e
/// quem abre o Vibester cai em HOJE — o produto abre respondendo "o que tem
/// pra fazer", não "quem postou".
///
/// O botão flutuante de publicar saiu: publicar agora é o botão central do
/// dock, disponível de qualquer destino, sem um FAB competindo com ele na
/// mesma tela.
class FeedScreen extends StatefulWidget {
  /// Mantido por compatibilidade com quem ainda navega para a rota `/feed`
  /// direto; a casca da Home não precisa mais dele para esconder a navegação.
  final ValueNotifier<bool>? navbarVisibleNotifier;

  /// Leva à aba Rolês, no fim do feed. Nulo fora da Home: o botão não aparece.
  final VoidCallback? onSeeToday;

  const FeedScreen({super.key, this.navbarVisibleNotifier, this.onSeeToday});

  @override
  State<FeedScreen> createState() => FeedScreenState();
}

class FeedScreenState extends State<FeedScreen> with RouteAware {
  final _scrollController = ScrollController();

  /// O que vai entre os posts, segundo os interesses do onboarding.
  final _composer = FeedComposer();
  String _interestKey = '';

  /// Posts com foto dos lugares que podem virar sugestão, por id.
  final Map<String, List<HighlightModel>> _postsByPlace = {};
  final _highlights = HighlightsService();
  bool _searching = false;
  int _spotlightTries = 0;

  /// Teto de buscas de foto por carga do feed.
  static const _maxSpotlightTries = 5;

  /// Último bloco já montado. Recomendação que fica pronta tarde só entra
  /// daqui para baixo, senão empurraria o post que a pessoa está vendo.
  int _lastBuilt = 0;

  /// Proporções que se revezam para o ritmo não ficar igual. A API não informa
  /// o tamanho da foto; tocar nela abre o post em 4:5.
  static const _ratios = [1 / 1.08, 4 / 3, 4 / 5, 1.0];

  /// Guardado aqui porque `context.read` não pode ser chamado no `dispose`.
  InteractionTracker? _tracker;

  /// Altura do cabeçalho com a logo. O conteúdo reserva esse espaço no topo
  /// do scroll, então com o cabeçalho à vista nada nasce escondido atrás dele.
  static const double _headerHeight = 50;

  /// Mesmo par de logotipos da tela inicial: `tipografia.png` tem o "STER"
  /// branco, para o fundo escuro; a versão azul tem o "STER" preto, para o
  /// claro.
  static const _logo = 'assets/img/logo/tipografia.png';
  static const _logoLight = 'assets/img/logo/tipografia_preto.png';

  /// Mesmo gesto do dock: some ao descer, volta ao subir.
  bool _headerVisible = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final userId = context.read<UserProvider>().user?.accountId;
    if (userId == null) return;
    final posts = context.read<PublicationListProvider>().fetchPublications(
      userId,
      force: force,
    );
    // Matéria-prima das recomendações. Cada provider reusa o que já tem, e uma
    // falha aqui só deixa o feed com posts.
    context.read<PlaceListProvider>().fetchPlaces();
    context.read<EventsListProvider>().fetchEvents();
    context.read<NearbyProvider>().loadIfAllowed();
    await posts;
  }

  Future<void> _refresh() async {
    await _load(force: true);
    if (!mounted) return;
    setState(() {
      _composer.reset();
      _lastBuilt = 0;
      _postsByPlace.clear();
      _spotlightTries = 0;
    });
  }

  LatLng? _userPosition(NearbyProvider nearby) => nearby.hasLocation
      ? LatLng(nearby.latitude!, nearby.longitude!)
      : null;

  /// Recomeça as recomendações quando os interesses mudam nos Ajustes.
  void _checkInterests(FeedRecommender recommender) {
    final key = recommender.interests.map((i) => i.id).join(',');
    if (key != _interestKey) {
      _interestKey = key;
      _composer.reset();
      _lastBuilt = 0;
    }
  }

  /// Procura um lugar com foto de quem foi, para a próxima sugestão. Tenta um
  /// por vez e poucos por vez: a maioria dos lugares ainda não tem post.
  Future<void> _findSpotlight(
    List<FeedBlock> blocks,
    FeedRecommender recommender,
  ) async {
    if (_searching) return;
    final candidates = recommender.spotlightCandidates(
      except: _composer.usedPlaces,
      inFeed: {for (final b in blocks) ?b.lead.establishmentId},
    );
    final ready = candidates.any((p) => _postsByPlace[p.id]?.isNotEmpty ?? false);
    if (ready || _spotlightTries >= _maxSpotlightTries) return;

    _searching = true;
    try {
      for (final place in candidates) {
        final id = place.id!;
        if (_postsByPlace.containsKey(id)) continue;
        if (!mounted || _spotlightTries++ >= _maxSpotlightTries) return;
        final posts = await _highlights.getHighlightsByEstablishmentId(id);
        _postsByPlace[id] = [
          for (final post in posts)
            if (!post.foiDeletado && post.imagensUrls.isNotEmpty) post,
        ];
        if (_postsByPlace[id]!.isNotEmpty) return;
      }
    } catch (e) {
      debugPrint('Feed sem sugestão de lugar ($e)');
    } finally {
      _searching = false;
    }
  }

  TrackedItem? _tracked(PublicationModel post, int position) {
    // Post recém-criado, ainda só local: sem id não há o que rastrear, e um
    // itemId vazio reprovaria o lote inteiro no interaction-service.
    final id = post.id;
    if (id == null) return null;
    return TrackedItem(
      itemId: id,
      itemType: InteractionItemType.post,
      source: InteractionSource.feed,
      position: position,
      authorId: post.authorId,
    );
  }

  void _openPosts(String title, List<PublicationModel> posts, int position) {
    final tracked = _tracked(posts.first, position);
    if (tracked == null) return;
    _tracker?.recordTap(tracked, InteractionType.tapDetail);
    Navigator.pushNamed(
      context,
      AppRoutes.placePublications,
      arguments: PlacePublicationsArgs(
        title: title,
        postIds: [for (final post in posts) ?post.id],
      ),
    );
  }

  Widget _buildBlock(
    FeedBlock block,
    int index,
    FeedRecommender recommender,
  ) {
    if (index > _lastBuilt) _lastBuilt = index;
    final post = block.lead;
    final here = recommender.userPosition;
    final tracked = _tracked(post, block.position);

    Widget card = PublicationCard(
      publication: post,
      // Vídeo costuma vir em pé: cortar para deitado perderia quase tudo.
      aspectRatio: post.media.any((m) => m.isVideo)
          ? 4 / 5
          : _ratios[index % _ratios.length],
      placeMeters: metersBetween(
        here,
        recommender.placeById(post.establishmentId),
      ),
      onAuthorTap: tracked == null
          ? null
          : () => _tracker?.recordTap(tracked, InteractionType.profileOpen),
      onPhotoTap: tracked == null
          ? null
          : () => _openPosts('Post', [post], block.position),
    );
    if (tracked != null) card = TrackedFeedItem(item: tracked, child: card);

    final extra = _composer.after(block);
    final extraView = switch (extra) {
      null => null,
      NearbyTip() => NearbyTipLine(tip: extra),
      // Pode ter acabado com o app aberto.
      EventTip(:final event) =>
        event.isUpcoming ? EventLine(event: event) : null,
      InterestChoice() => InterestChoiceView(choice: extra, userPosition: here),
      PlaceSpotlight() => PlaceSpotlightView(
        spotlight: extra,
        userPosition: here,
      ),
    };

    return Padding(
      key: ValueKey(post.id ?? post),
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          if (block.others.isNotEmpty)
            SamePlaceStrip(
              lead: post,
              others: block.others,
              tileBuilder: (i, tile) {
                final item = _tracked(
                  block.others[i],
                  block.positionOfOther(i),
                );
                return item == null
                    ? tile
                    : TrackedFeedItem(item: item, child: tile);
              },
              onOpen: (i) => _openPosts(
                post.location ?? 'Posts',
                [
                  block.others[i],
                  for (final other in block.others)
                    if (other != block.others[i]) other,
                ],
                block.positionOfOther(i),
              ),
            ),
          if (extraView != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            extraView,
          ],
        ],
      ),
    );
  }

  /// Volta ao topo, onde fica o post recém-publicado.
  void scrollToTop() {
    _setHeaderVisible(true);
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: AppMotion.slow,
      curve: AppMotion.standard,
    );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      context.read<PublicationListProvider>().loadMore();
    }
  }

  /// Esconde o cabeçalho ao descer e devolve ao subir, com o mesmo limiar de
  /// 3px que a Home usa para o dock — os dois se movem juntos. No topo da
  /// lista ele fica sempre à vista, senão sobraria um buraco no lugar dele.
  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification) return false;
    if (notification.metrics.axis != Axis.vertical) return false;
    // Só o scroll do próprio feed; carrossel de mídia dentro do card não conta.
    if (notification.depth != 0) return false;

    // BARRAS FLUTUANTES: desligado nos Ajustes, o cabeçalho não some nem
    // volta com a rolagem — fica fixo (ver o `visible` no `build`). O `false`
    // mantém a notificação subindo até a Home, que decide o dock pela mesma
    // preferência.
    if (!context.read<PreferencesProvider>().floatingBars) return false;

    if (notification.metrics.pixels <= _headerHeight) {
      _setHeaderVisible(true);
      return false;
    }

    final delta = notification.scrollDelta ?? 0;
    if (delta > 3) {
      _setHeaderVisible(false);
    } else if (delta < -3) {
      _setHeaderVisible(true);
    }
    // false: a notificação continua subindo até a Home, que controla o dock.
    return false;
  }

  void _setHeaderVisible(bool visible) {
    if (_headerVisible == visible || !mounted) return;
    setState(() => _headerVisible = visible);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _tracker = maybeInteractionTracker(context);

    final route = ModalRoute.of(context);

    if (route != null) {
      appRouteObserver.subscribe(this, route);
    }
  }

  /// CORREÇÃO: chamado pelo `RouteObserver` no momento da inscrição (feita no
  /// `didChangeDependencies` acima), ou seja, quando este feed passa a existir.
  ///
  /// Garante que um feed recém-montado nasça "sem nada por cima". O tracker
  /// vive acima desta tela e sobrevive a ela: sair da conta pelos Ajustes —
  /// uma rota empilhada sobre a Home — deixava a flag de "coberto" ligada,
  /// porque a Home era removida da pilha sem nunca receber o `didPopNext`, e
  /// o feed da próxima sessão nascia sem medir.
  @override
  void didPush() => _tracker?.setCoveredByRoute(false);

  /// Uma rota foi empilhada por cima — perfil do autor, detalhe do post.
  ///
  /// A partir daqui o `Overlay` para de pintar esta tela e o detector de
  /// visibilidade dos cards congela no último valor. Sem este aviso, o post
  /// que estava na tela acumularia atenção durante a visita à outra tela.
  ///
  /// CORREÇÃO: esta tela agora só informa se há algo por cima dela — não se
  /// ela está visível. O feed vive dentro da casca da Home, e as rotas abertas
  /// a partir de HOJE, BUSCA ou VOCÊ também caem aqui, porque a rota por baixo
  /// é a mesma. Antes, fechar um evento aberto em HOJE chamava o antigo
  /// `resumeSurface` e religava a medição do feed, que nem estava na tela.
  /// Se o feed é a aba atual é o outro interruptor, e ele é da Home.
  @override
  void didPushNext() => _tracker?.setCoveredByRoute(true);

  @override
  void didPopNext() {
    _tracker?.setCoveredByRoute(false);
    // Os interesses podem ter mudado nos Ajustes.
    setState(() {});
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final provider = context.watch<PublicationListProvider>();
    // Bloqueio some na hora; o feed-service tira os posts do feed em seguida.
    final blocked = context.watch<BlockProvider>();
    // BARRAS FLUTUANTES: `select` para reconstruir só quando esta preferência
    // muda.
    final floatingBars = context.select<PreferencesProvider, bool>(
      (p) => p.floatingBars,
    );
    final publications = provider.publications
        .where((p) => !blocked.isBlocked(p.authorId))
        .toList();
    final blocks = groupByPlace(publications, pageOf: provider.pageOf);

    final places = context.watch<PlaceListProvider>();
    final events = context.watch<EventsListProvider>();
    final nearby = context.watch<NearbyProvider>();
    final recommender = FeedRecommender(
      interests: InterestsStorage.selected,
      places: places.places,
      events: events.events,
      postsByPlace: _postsByPlace,
      userPosition: _userPosition(nearby),
      city: context.select<UserProvider, String>((p) => p.user?.cidade ?? ''),
    );
    _checkInterests(recommender);
    // A localização não segura nada: o GPS pode levar dez segundos, e ela só
    // melhora a ordem e mostra a distância.
    final ready = places.places.isNotEmpty && !events.isLoading;
    final from = _scrollController.hasClients && _scrollController.offset > 0
        ? _lastBuilt + 1
        : 0;
    if (ready && blocks.isNotEmpty) _findSpotlight(blocks, recommender);

    return Scaffold(
      backgroundColor: colors.noturno,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: RefreshIndicator(
                color: colors.ambar,
                backgroundColor: colors.surface,
                // O indicador de refresh nasce abaixo do cabeçalho, não
                // escondido atrás dele.
                edgeOffset: _headerHeight,
                onRefresh: _refresh,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Espaço do cabeçalho: ele flutua por cima do scroll,
                    // então o primeiro post começa logo abaixo dele e, quando
                    // o cabeçalho sobe, o conteúdo ocupa o lugar.
                    const SliverToBoxAdapter(
                      child: SizedBox(height: _headerHeight),
                    ),

                    if (provider.isLoading && publications.isEmpty)
                      const SliverToBoxAdapter(child: _FeedSkeleton())
                    else if (provider.erro != null && publications.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: VibesterState.error(
                          message: provider.erro!,
                          onAction: () => _load(force: true),
                        ),
                      )
                    else if (publications.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: VibesterState(
                          headline: 'Feed vazio',
                          message:
                              'Siga gente que sai e o rolê aparece aqui. '
                              'Ou seja você a começar: publique o seu.',
                          icon: Icons.photo_camera_outlined,
                          actionLabel: 'Publicar agora',
                          onAction: () => Navigator.pushNamed(
                            context,
                            AppRoutes.newPublication,
                          ),
                        ),
                      )
                    else
                      SliverList.builder(
                        itemCount: blocks.length,
                        itemBuilder: (_, index) {
                          if (ready) {
                            _composer.fill(
                              blocks,
                              recommender,
                              from: from,
                              until: index,
                            );
                          }
                          final item = _buildBlock(
                            blocks[index],
                            index,
                            recommender,
                          );
                          // Só a abertura tem entrada animada. Mais abaixo, o
                          // atraso deixaria buracos para quem rola rápido.
                          return index < 2
                              ? StaggeredEntrance(
                                  key: item.key,
                                  index: index,
                                  child: item,
                                )
                              : item;
                        },
                      ),

                    if (provider.isLoadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.screen,
                            vertical: AppSpacing.lg,
                          ),
                          child: VibesterSkeleton(height: 220),
                        ),
                      )
                    else if (provider.erroAoCarregarMais != null &&
                        publications.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _FeedMoreError(
                          message: provider.erroAoCarregarMais!,
                          onRetry: () => context
                              .read<PublicationListProvider>()
                              .loadMore(),
                        ),
                      )
                    else if (publications.isNotEmpty && !provider.hasMore)
                      SliverToBoxAdapter(
                        child: _FeedEnd(onSeeToday: widget.onSeeToday),
                      ),

                    const SliverPadding(
                      padding: EdgeInsets.only(bottom: AppSpacing.dockGap),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _FeedHeader(
                // BARRAS FLUTUANTES: desligado, sempre à vista.
                visible: _headerVisible || !floatingBars,
                height: _headerHeight,
                logo: Theme.of(context).brightness == Brightness.light
                    ? _logoLight
                    : _logo,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cabeçalho do feed: a logo pequena à esquerda, sobre o mesmo fundo da tela.
///
/// Espelha a `VibesterNavbar`, no mesmo tempo dela: desliza para cima e apaga
/// ao descer, volta ao subir. O `ClipRect` corta o que passa da borda da área
/// segura, para ele sumir por trás da barra de status em vez de desenhar por
/// cima dela.
class _FeedHeader extends StatelessWidget {
  final bool visible;
  final double height;
  final String logo;

  const _FeedHeader({
    required this.visible,
    required this.height,
    required this.logo,
  });

  @override
  Widget build(BuildContext context) {
    final duration = context.adaptiveMotion(NavbarTokens.hide);

    return ClipRect(
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -1),
        duration: duration,
        curve: AppMotion.standard,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          curve: AppMotion.standard,
          child: IgnorePointer(
            ignoring: !visible,
            child: Container(
              height: height,
              color: context.colors.noturno,
              padding: const EdgeInsets.symmetric(horizontal: feedTextInset),
              alignment: Alignment.centerLeft,
              child: Semantics(
                label: 'Vibester',
                image: true,
                child: Image.asset(logo, height: 18, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: feedPhotoInset,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          _PostSkeleton(),
          SizedBox(height: AppSpacing.xxl),
          _PostSkeleton(),
        ],
      ),
    );
  }
}

class _PostSkeleton extends StatelessWidget {
  const _PostSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const VibesterSkeleton(
              width: 36,
              height: 36,
              borderRadius: BorderRadius.all(Radius.circular(18)),
            ),
            const SizedBox(width: AppSpacing.md),
            const VibesterSkeleton(width: 120, height: 12),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        const AspectRatio(aspectRatio: 1 / 1.08, child: VibesterSkeleton()),
        const SizedBox(height: AppSpacing.md),
        const VibesterSkeletonLines(lines: 2),
      ],
    );
  }
}

/// Falha ao paginar. Não é a mesma coisa que o feed não carregar: aqui já tem
/// conteúdo na tela, então o erro fica no rodapé do scroll com o caminho de
/// volta, sem derrubar a lista que o usuário já estava lendo.
class _FeedMoreError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FeedMoreError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.typography.bodyMedium.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          VibesterButton(
            label: 'Tentar de novo',
            onPressed: onRetry,
            variant: VibesterButtonVariant.ghost,
            expand: false,
            compact: true,
            icon: Icons.refresh_rounded,
          ),
        ],
      ),
    );
  }
}

/// Fim da lista: diz que acabou e aponta para o que tem hoje.
class _FeedEnd extends StatelessWidget {
  final VoidCallback? onSeeToday;

  const _FeedEnd({this.onSeeToday});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: feedTextInset,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Text(
            'É isso por agora',
            textAlign: TextAlign.center,
            style: context.typography.titleLarge.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
          if (onSeeToday != null) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: onSeeToday,
              child: Text(
                'Ver o que tem hoje',
                style: context.typography.labelLarge.copyWith(
                  color: context.colors.accentText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
