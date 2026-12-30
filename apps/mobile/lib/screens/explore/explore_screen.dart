import 'dart:async';

import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_category_covers.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/search_state.dart';
import 'package:mobile/widgets/cards/event/event_poster_card.dart';
import 'package:mobile/widgets/cards/place/place_tile.dart';
import 'package:mobile/widgets/cards/users/user_row.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_search_field.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/common/vibester_tabs.dart';
import 'package:mobile/widgets/common/vibester_tag.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';
import 'package:mobile/widgets/motion/staggered_entrance.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:provider/provider.dart';

/// EXPLORAR — busca e descoberta ativa.
///
/// A tela tem dois modos, e a diferença entre eles é o que o usuário já sabe:
///
/// * **Sem termo digitado** ele não sabe o que procura, então a tela oferece
///   caminhos: um mosaico de categorias com foto (blocos de tamanhos
///   diferentes, porque nem toda categoria tem o mesmo peso), o que ele
///   buscou antes, e o que está bombando agora.
/// * **Com termo digitado** ele sabe, então a tela some com tudo isso e vira
///   resultado puro, separado por tipo (lugares, rolês, pessoas) com a
///   contagem real de cada aba — sem "0 resultados" escondido atrás de uma
///   aba que o usuário precisaria adivinhar.
///
/// Lugares e eventos são filtrados sobre o que os providers já têm em
/// memória (ida à rede a cada tecla deixaria a busca lenta no exato momento
/// em que ela precisa parecer instantânea); pessoas vão à API com debounce de
/// 300ms, porque não há lista de usuários carregada localmente.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

class ExploreScreenState extends State<ExploreScreen> {
  final _controller = TextEditingController();

  /// Rolagem do modo descoberta, para o reset voltar ao topo.
  final _discoveryScroll = ScrollController();
  final _userService = UserService();

  Timer? _debounce;
  String _query = '';
  _ResultTab _tab = _ResultTab.places;

  List<UserSearchResult> _users = [];
  bool _loadingUsers = false;
  String? _usersError;

  /// Categorias com imagem de capa — ver `placeCategoryCovers`.
  static const _categories = placeCategoryCovers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PlaceListProvider>().fetchPlaces();
      context.read<EventsListProvider>().fetchEvents();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _discoveryScroll.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final query = value.trim();
    setState(() => _query = query);

    _debounce?.cancel();
    if (query.isEmpty) {
      setState(() {
        _users = [];
        _loadingUsers = false;
        _usersError = null;
      });
      return;
    }

    setState(() => _loadingUsers = true);
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _findUsers(query),
    );
  }

  Future<void> _findUsers(String query) async {
    try {
      final results = await _userService.searchUsers(query);
      // Resposta de um termo que já não está na tela (a pessoa apagou,
      // trocou ou resetou a busca no meio do caminho): descarta.
      if (!mounted || query != _query) return;
      setState(() {
        _users = results;
        _loadingUsers = false;
        _usersError = null;
      });
    } catch (_) {
      if (!mounted || query != _query) return;
      setState(() {
        _loadingUsers = false;
        _usersError = 'Não foi possível buscar pessoas agora';
      });
    }
  }

  /// Chamado pela casca da Home quando o usuário toca em BUSCA estando nela:
  /// limpa o termo, fecha o teclado e devolve a tela à descoberta, no topo.
  void resetTab() {
    _debounce?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();

    final hadQuery = _query.isNotEmpty;
    _controller.clear();
    setState(() {
      _query = '';
      _tab = _ResultTab.places;
      _users = [];
      _loadingUsers = false;
      _usersError = null;
    });

    // Com termo digitado a descoberta nem está montada: ela volta já no
    // topo. Sem termo, a lista está na tela e sobe animada.
    if (!hadQuery && _discoveryScroll.hasClients) {
      _discoveryScroll.animateTo(
        0,
        duration: AppMotion.slow,
        curve: AppMotion.standard,
      );
    }
  }

  void _remember(String term) {
    if (term.isEmpty) return;
    ultimasPesquisas
      ..remove(term)
      ..insert(0, term);
    if (ultimasPesquisas.length > 6) ultimasPesquisas.removeLast();
  }

  void _searchFor(String term) {
    _controller.text = term;
    _controller.selection = TextSelection.collapsed(offset: term.length);
    _onQueryChanged(term);
    _remember(term);
  }

  static bool _matches(String haystack, String needle) => removeDiacritics(
    haystack.toLowerCase(),
  ).contains(removeDiacritics(needle.toLowerCase()));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placesProvider = context.watch<PlaceListProvider>();
    final eventsProvider = context.watch<EventsListProvider>();

    final places = _query.isEmpty
        ? const <PlaceModel>[]
        : placesProvider.places
              .where(
                (p) =>
                    _matches(p.nome, _query) ||
                    categoryMatches(p.categoria, _query) ||
                    _matches(p.endereco, _query),
              )
              .toList();

    // O `..sort` precisa ficar dentro do ramo que produz a lista nova: numa
    // cascata depois do ternário ele cairia sobre a lista `const` do ramo
    // vazio, que é imutável — `Cannot modify an unmodifiable list` na
    // primeira montagem da tela.
    final events = _query.isEmpty
        ? const <EventModel>[]
        : (eventsProvider.events
              .where(
                (e) =>
                    e.isUpcoming &&
                    (_matches(e.titulo, _query) ||
                        categoryMatches(e.categoria, _query) ||
                        _matches(e.artistas, _query) ||
                        _matches(e.localizacao, _query)),
              )
              .toList()
            ..sort((a, b) => a.dataDoEvento.compareTo(b.dataDoEvento)));

    return Scaffold(
      backgroundColor: colors.noturno,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    'Explorar',
                    fill: true,
                    style: context.typography.displayHuge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  VibesterSearchField(
                    controller: _controller,
                    onChanged: _onQueryChanged,
                    onSubmitted: _remember,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? _buildDiscovery(context, placesProvider)
                  : _buildResults(context, places, events),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------
  // Modo descoberta
  // -------------------------------------------------------------------

  /// Margem de um título de bloco: a lateral é a da tela, e o respiro de cima
  /// é maior que o de baixo, para o título ficar junto do que ele abre.
  static EdgeInsets _blockTitlePadding({
    required double top,
    double bottom = AppSpacing.md,
  }) => EdgeInsets.fromLTRB(
    AppSpacing.screen,
    top,
    AppSpacing.screen,
    bottom,
  );

  Widget _category(int index, {required bool wide}) {
    final (label, image) = _categories[index];
    return _CategoryBlock(
      label: label,
      image: image,
      height: index == 0 ? 150 : 118,
      wide: wide,
      seed: index + 1,
      onTap: () => _searchFor(label),
    );
  }

  Widget _buildDiscovery(BuildContext context, PlaceListProvider provider) {
    final trending =
        provider.places.where((p) => p.nivelMovimento >= 4).toList()
          ..sort((a, b) => b.nivelMovimento.compareTo(a.nivelMovimento));

    return ListView(
      controller: _discoveryScroll,
      padding: const EdgeInsets.only(bottom: AppSpacing.dockGap),
      children: [
        if (ultimasPesquisas.isNotEmpty) ...[
          Padding(
            padding: _blockTitlePadding(
              top: AppSpacing.md,
              bottom: AppSpacing.xs,
            ),
            child: const BlockTitle('Você buscou'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final term in ultimasPesquisas)
                  VibesterPressable(
                    onTap: () => _searchFor(term),
                    borderRadius: AppRadius.stickerAll,
                    // A etiqueta é baixa: a folga em volta dela completa os
                    // 44px de toque.
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: VibesterTag(
                          term,
                          tone: TagTone.outline,
                          icon: Icons.history_rounded,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],

        Padding(
          padding: _blockTitlePadding(
            top: ultimasPesquisas.isEmpty ? AppSpacing.md : AppSpacing.lg,
          ),
          child: const BlockTitle('Tipo de rolê'),
        ),
        // Mosaico assimétrico: a primeira categoria ocupa a largura toda e as
        // demais vão em pares. Não é decoração — é hierarquia: quem chega sem
        // saber o que quer olha primeiro pro bloco maior. Uma que sobre
        // sozinha no fim também ocupa a linha inteira.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            children: [
              _category(0, wide: true),
              const SizedBox(height: AppSpacing.md),
              for (var i = 1; i < _categories.length; i += 2)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: _category(
                          i,
                          wide: i + 1 >= _categories.length,
                        ),
                      ),
                      if (i + 1 < _categories.length) ...[
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _category(i + 1, wide: false)),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),

        if (trending.isNotEmpty) ...[
          Padding(
            padding: _blockTitlePadding(
              top: AppSpacing.xl,
              bottom: AppSpacing.xs,
            ),
            child: const BlockTitle('Cheio agora'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: Column(
              children: [
                for (final (i, place) in trending.take(4).indexed)
                  StaggeredEntrance(
                    index: i,
                    child: PlaceTile(place: place, hero: false),
                  ),
              ],
            ),
          ),
        ] else if (provider.isLoading) ...[
          const SizedBox(height: AppSpacing.xl),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: VibesterSkeletonLines(lines: 3),
          ),
        ],
      ],
    );
  }

  // -------------------------------------------------------------------
  // Modo resultado
  // -------------------------------------------------------------------

  Widget _buildResults(
    BuildContext context,
    List<PlaceModel> places,
    List<EventModel> events,
  ) {
    final counts = {
      _ResultTab.places: places.length,
      _ResultTab.events: events.length,
      _ResultTab.people: _users.length,
    };

    final total = counts.values.fold(0, (a, b) => a + b);
    if (total == 0 && !_loadingUsers) {
      // Rola: em tela baixa, com o teclado aberto ou a fonte aumentada, o
      // aviso é mais alto que o espaço.
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.dockGap),
        child: VibesterState(
          headline: 'Nada com esse nome',
          message:
              'Não achamos “$_query” em lugares, rolês ou pessoas. Tenta um '
              'termo mais curto, ou busca pela categoria.',
          icon: Icons.search_off_rounded,
          illustration: 'assets/img/mascote/lupa.png',
        ),
      );
    }

    return Column(
      children: [
        VibesterTabs(
          tabs: [
            for (final tab in _ResultTab.values)
              VibesterTab(tab.label, count: counts[tab]),
          ],
          selected: _tab.index,
          onSelected: (i) => setState(() => _tab = _ResultTab.values[i]),
        ),
        Expanded(
          child: switch (_tab) {
            _ResultTab.places => _placeResults(places),
            _ResultTab.events => _eventResults(events),
            _ResultTab.people => _peopleResults(context),
          },
        ),
      ],
    );
  }

  Widget _placeResults(List<PlaceModel> places) {
    if (places.isEmpty) return const _EmptyTab('Nenhum lugar encontrado.');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.dockGap,
      ),
      itemCount: places.length,
      itemBuilder: (context, i) => StaggeredEntrance(
        index: i,
        child: PlaceTile(place: places[i], hero: false),
      ),
    );
  }

  Widget _eventResults(List<EventModel> events) {
    if (events.isEmpty) return const _EmptyTab('Nenhum rolê encontrado.');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.dockGap,
      ),
      itemCount: events.length,
      itemBuilder: (context, i) => StaggeredEntrance(
        index: i,
        child: EventPosterCard(
          event: events[i],
          variant: EventCardVariant.wide,
          hero: false,
          torn: true,
        ),
      ),
    );
  }

  Widget _peopleResults(BuildContext context) {
    if (_loadingUsers) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.screen),
        child: VibesterSkeletonLines(lines: 4, spacing: AppSpacing.lg),
      );
    }
    if (_usersError != null) {
      return Center(
        child: SingleChildScrollView(
          child: VibesterState.error(
            message: _usersError!,
            onAction: () => _findUsers(_query),
          ),
        ),
      );
    }
    final blocks = context.watch<BlockProvider>();
    final users = _users.where((u) => !blocks.isBlocked(u.accountId)).toList();
    if (users.isEmpty) return const _EmptyTab('Nenhuma pessoa encontrada.');

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.dockGap,
      ),
      itemCount: users.length,
      itemBuilder: (context, i) => StaggeredEntrance(
        index: i,
        child: UserRow(
          accountId: users[i].accountId,
          nome: users[i].name,
          nomeUsuario: users[i].username,
          fotoPerfil: users[i].avatarUrl,
          seguidores: users[i].followers,
        ),
      ),
    );
  }
}

enum _ResultTab {
  places('Lugares'),
  events('Rolês'),
  people('Pessoas');

  const _ResultTab(this.label);
  final String label;
}

class _EmptyTab extends StatelessWidget {
  final String message;

  const _EmptyTab(this.message);

  @override
  Widget build(BuildContext context) {
    // Rola como os resultados que substitui: é a lista na tela que devolve a
    // navbar escondida (ver `HomeScreen._onListMetrics`).
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: context.typography.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Bloco de categoria: foto tratada (escurecida e com grão), o nome grande por
/// cima e a base rasgada como cartaz. Sem card, sem borda — a foto é o botão.
class _CategoryBlock extends StatelessWidget {
  final String label;
  final String image;
  final double height;

  /// Ocupa a linha inteira: o nome vai no corpo de cartaz.
  final bool wide;

  /// Semente do rasgo, uma por bloco.
  final int seed;

  final VoidCallback onTap;

  const _CategoryBlock({
    required this.label,
    required this.image,
    required this.height,
    required this.wide,
    required this.seed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return VibesterPressable(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: TornEdge(
        seed: seed,
        feather: 16,
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              VibesterImage(source: image),
              const Grain(opacity: 0.08, density: 0.6),
              DecoratedBox(
                decoration: BoxDecoration(gradient: colors.photoScrim),
              ),
              // O respiro de baixo deixa o nome inteiro acima do papel.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: FitText(
                    label,
                    style: (wide ? type.poster : type.headlineLarge).copyWith(
                      color: Colors.white,
                    ),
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
