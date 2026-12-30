import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/screens/events/event_list_screen.dart';
import 'package:mobile/screens/highlights/property_highlights_screen.dart';
import 'package:mobile/screens/places/place_ambience_gallery_screen.dart';
import 'package:mobile/service/places/place_service.dart';
import 'package:mobile/service/share_links.dart';
import 'package:mobile/theme/app_colors.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/theme/vibester_page_route.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/hero_tags.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/utils/price_level.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/screen_header.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/common/vibester_tabs.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/indicators/movement_indicator.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Detalhe do estabelecimento.
///
/// Duas coisas saíram da versão anterior por serem dado inventado, e não
/// escolha de layout:
///
/// * O banner era uma **URL fixa de banco de imagens** (uma foto genérica de
///   DJ) usada para todo estabelecimento do app. Agora o fundo do hero é a
///   própria foto de perfil do lugar, dissolvendo em preto até o fundo da
///   tela; na falta dela, o `banner`; sem nenhuma das duas, a superfície com
///   grão do `VibesterImage`.
/// * A barra de estatísticas exibia **"12k seguidores"** literalmente
///   escrito no código, igual para todos. Foi substituída por números que a
///   API realmente devolve: avaliação, quantidade de avaliações e movimento.
///
/// O resto é composição: o movimento — a informação que só o Vibester tem —
/// sobe para o cartaz, junto do nome, em vez de ficar perdido numa linha do
/// meio da página.
class PlaceDetailScreen extends StatefulWidget {
  final String placeId;

  const PlaceDetailScreen({super.key, required this.placeId});

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen>
    with SingleTickerProviderStateMixin {
  // Criado no initState, não com `late final` inicializado na declaração: nos
  // caminhos de carregamento e de erro o build nunca chega a tocar no
  // controller, então a inicialização preguiçosa só aconteceria no dispose —
  // e criar um Ticker a partir de um elemento já desativado dispara "Looking
  // up a deactivated widget's ancestor is unsafe". Na prática: abrir um lugar
  // sem rede e voltar quebrava a tela.
  late final TabController _tabController;
  final PlaceService _placeService = PlaceService();
  late Future<PlaceModel> _placeFuture = _placeService.getPlaceById(
    widget.placeId,
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _reload() {
    setState(() {
      _placeFuture = _placeService.getPlaceById(widget.placeId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _abrirNoMapa(PlaceModel place) async {
    final destino = place.latitude != null && place.longitude != null
        ? '${place.latitude},${place.longitude}'
        : Uri.encodeComponent('${place.nome} ${place.endereco}');

    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$destino',
    );

    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o mapa')),
      );
    }
  }

  /// As fotos já vieram no detalhe (`images` da mesma resposta), então a
  /// galeria abre sem nova chamada de rede.
  void _abrirAmbiente(PlaceModel place) {
    Navigator.of(context).push(
      vibesterDetailRoute(
        PlaceAmbienceGalleryScreen(
          photos: place.imagensAmbiente,
          placeName: place.nome,
        ),
        const RouteSettings(name: 'place-ambience'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.noturno,
      body: FutureBuilder<PlaceModel>(
        future: _placeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _PlaceSkeleton();
          }

          if (snapshot.hasError) {
            // O hero (com o voltar) só existe quando o lugar carrega; sem este
            // botão, o erro vira beco sem saída.
            return SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.sm,
                      AppSpacing.screen,
                      0,
                    ),
                    child: VibesterBackButton(),
                  ),
                  Expanded(
                    child: VibesterState.error(
                      message:
                          'Não foi possível carregar esse lugar. Confere sua '
                          'conexão e tenta de novo.',
                      onAction: _reload,
                    ),
                  ),
                ],
              ),
            );
          }

          return _buildContent(context, snapshot.data!);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, PlaceModel place) {
    final colors = context.colors;
    final provider = context.watch<PlaceListProvider>();
    final saved =
        provider.places
            .where((p) => p.nome == place.nome)
            .map((p) => p.isFavorite)
            .firstOrNull ??
        place.isFavorite;

    return NestedScrollView(
      headerSliverBuilder: (context, _) => [
        SliverPersistentHeader(
          pinned: true,
          delegate: _CollapsingHeroDelegate(
            // Recolhido sobra só a faixa da barra de status, e as abas param
            // embaixo dela em vez de ficarem atrás do relógio.
            minExtent: MediaQuery.paddingOf(context).top,
            color: colors.noturno,
            child: _PlaceHero(
              place: place,
              onAmbiente: place.imagensAmbiente.isNotEmpty
                  ? () => _abrirAmbiente(place)
                  : null,
              onShare: () => SharePlus.instance.share(
                ShareParams(
                  subject: place.nome,
                  text: [
                    place.nome,
                    if (place.endereco.isNotEmpty) place.endereco,
                    'Olha esse lugar no Vibester: '
                        '${ShareLinks.place(widget.placeId)}',
                  ].join('\n'),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (place.categoria.isNotEmpty ||
                        formatDistance(place.distancia).isNotEmpty) ...[
                      _PlaceKind(
                        categoria: categoryLabel(place.categoria),
                        distancia: formatDistance(place.distancia),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    if (place.bio.isNotEmpty)
                      Text(
                        place.bio,
                        style: context.typography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),

                    if (place.endereco.isNotEmpty)
                      _PlaceAddress(
                        endereco: place.endereco,
                        onTap: () => _abrirNoMapa(place),
                      )
                    else
                      const SizedBox(height: AppSpacing.md),
                    const SizedBox(height: AppSpacing.xs),

                    _PlaceNumbers(place: place),
                    const SizedBox(height: AppSpacing.lg),

                    Row(
                      children: [
                        // "Como chegar" é o rótulo mais longo e leva um pouco
                        // mais da linha.
                        Expanded(
                          flex: 5,
                          child: _FollowButton(
                            active: saved,
                            onTap: () => provider.toggleFavorite(place.nome),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 6,
                          child: VibesterButton(
                            variant: VibesterButtonVariant.outline,
                            compact: true,
                            icon: Icons.near_me_outlined,
                            label: 'Como chegar',
                            onPressed: () => _abrirNoMapa(place),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ],
          ),
        ),

        SliverPersistentHeader(
          pinned: true,
          delegate: _StickyTabBarDelegate(
            color: colors.noturno,
            // Acompanha a animação do controller para a linha trocar de aba
            // também no meio do deslize.
            child: AnimatedBuilder(
              animation: _tabController.animation!,
              builder: (context, _) => VibesterTabs(
                padding: EdgeInsets.zero,
                tabs: const [VibesterTab('Rolando'), VibesterTab('Eventos')],
                selected: _tabController.animation!.value.round(),
                onSelected: _tabController.animateTo,
              ),
            ),
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          PropertyHighlightsScreen(placeId: widget.placeId),
          EventListScreen(placeId: widget.placeId),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------

class _PlaceHero extends StatelessWidget {
  static const double height = 340;

  final PlaceModel place;
  final VoidCallback onShare;

  /// Nulo quando o lugar não tem foto de ambiente — aí o botão nem aparece,
  /// em vez de abrir uma galeria vazia.
  final VoidCallback? onAmbiente;

  const _PlaceHero({
    required this.place,
    required this.onShare,
    this.onAmbiente,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    // O fundo é a **foto de perfil** do estabelecimento — é ela que o usuário
    // reconhece do card que o trouxe até aqui. O `banner` só entra quando o
    // lugar não tem foto de perfil.
    final fundo = place.profileImage.isNotEmpty
        ? place.profileImage
        : place.bannerImage;

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          VibesterImage(
            source: fundo,
            alignment: Alignment.topCenter,
            placeholderIcon: Icons.storefront_outlined,
          ),
          const Grain(opacity: 0.07, density: 0.45),
          // Preto descendo até opaco: a foto dissolve no fundo da tela em vez
          // de terminar numa borda reta (ver AppColors.photoFade).
          DecoratedBox(decoration: BoxDecoration(gradient: colors.photoFade)),

          Positioned(
            top: MediaQuery.of(context).padding.top + AppSpacing.sm,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            child: Row(
              children: [
                _HeroAction(
                  icon: Icons.arrow_back_rounded,
                  label: 'Voltar',
                  onTap: () => Navigator.maybePop(context),
                ),
                const Spacer(),
                if (onAmbiente != null) ...[
                  _HeroAction(
                    icon: Icons.photo_library_outlined,
                    label: 'Fotos do ambiente',
                    badge: place.imagensAmbiente.length,
                    onTap: onAmbiente!,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                _HeroAction(
                  icon: Icons.ios_share_rounded,
                  label: 'Compartilhar',
                  onTap: onShare,
                ),
              ],
            ),
          ),

          // O bloco de identidade tem um véu próprio, que cresce com ele: um
          // nome em duas linhas continua legível sobre logotipo claro.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.45],
                  colors: [
                    colors.scrim.withValues(alpha: 0),
                    colors.scrim.withValues(alpha: 0.5),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xxl,
                  AppSpacing.screen,
                  AppSpacing.lg,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Foto de perfil como selo quadrado colado sobre o banner —
                    // não um avatar circular flutuando meio pra dentro, meio
                    // pra fora, que era o que exigia o
                    // `Positioned(bottom: -25)`.
                    Hero(
                      tag: placeImageHeroTag(place),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(AppRadius.sm),
                          topRight: Radius.circular(AppRadius.sm),
                          bottomRight: Radius.circular(AppRadius.sm),
                        ),
                        child: SizedBox(
                          width: 64,
                          height: 64,
                          child: VibesterImage(
                            source: place.profileImage,
                            placeholderIcon: Icons.storefront_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FitText(
                            place.nome,
                            fill: true,
                            // Nome curto não vira manchete: para antes da
                            // letra mais larga.
                            maxWidth: 122,
                            maxLines: 2,
                            // Nome comprido diminui em vez de ser cortado.
                            minScale: 0.4,
                            style: type.displayLarge.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          if (place.nivelMovimento > 0) ...[
                            const SizedBox(height: AppSpacing.sm),
                            // Fica sobre a foto escurecida nos dois temas, por
                            // isso o rótulo usa as cores do escuro.
                            Theme(
                              data: AppTheme.dark,
                              child: MovimentoIndicator(
                                nivel: place.nivelMovimento,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Quantidade exibida num selo colado no canto do botão — usada pelas fotos
  /// do ambiente, pra dizer quantas existem antes de abrir. Nulo esconde o
  /// selo; o botão continua com o mesmo alvo de toque de 44.
  final int? badge;

  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: badge != null ? '$label ($badge)' : label,
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.scrim.withValues(alpha: 0.55),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            if (badge != null)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.ambar,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    '$badge',
                    style: context.typography.labelSmall.copyWith(
                      color: colors.onAmbar,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Categoria e distância, em uma frase: "Balada · a 800 m de você".
class _PlaceKind extends StatelessWidget {
  final String categoria;
  final String distancia;

  const _PlaceKind({required this.categoria, required this.distancia});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Text.rich(
      TextSpan(
        children: [
          if (categoria.isNotEmpty)
            TextSpan(
              text: categoria,
              style: type.titleSmall.copyWith(color: colors.textPrimary),
            ),
          if (distancia.isNotEmpty)
            TextSpan(
              text:
                  '${categoria.isNotEmpty ? '  ·  ' : ''}a $distancia de você',
            ),
        ],
      ),
      style: type.bodyMedium.copyWith(color: colors.textSecondary),
    );
  }
}

/// Endereço do estabelecimento. Toque abre o mesmo destino de "Como chegar".
class _PlaceAddress extends StatelessWidget {
  final String endereco;
  final VoidCallback onTap;

  const _PlaceAddress({required this.endereco, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = context.typography.titleSmall.copyWith(
      color: colors.textPrimary,
    );

    return Semantics(
      button: true,
      label: 'Endereço: $endereco. Abrir no mapa',
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        child: Padding(
          // O respiro faz parte do toque: a linha chega a 44px.
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                // Altura da primeira linha do texto, para o ícone alinhar
                // com ela quando o endereço quebra.
                height:
                    MediaQuery.textScalerOf(context).scale(style.fontSize!) *
                    style.height!,
                child: Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: colors.brasa,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(endereco, style: style)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Números reais do estabelecimento. Cada célula só aparece se a API mandou o
/// dado — uma linha de zeros diria menos que a ausência dela.
class _PlaceNumbers extends StatelessWidget {
  final PlaceModel place;

  const _PlaceNumbers({required this.place});

  @override
  Widget build(BuildContext context) {
    final cells = <(String, String)>[
      if (place.avaliacao > 0)
        (place.avaliacao.toStringAsFixed(1).replaceAll('.', ','), 'nota média'),
      if (place.qtdAvaliacoes > 0)
        (formatCount(place.qtdAvaliacoes), 'avaliações'),
      if (priceGlyph(place.nivelPrecoMedio).isNotEmpty)
        (
          priceGlyph(place.nivelPrecoMedio),
          priceCaption(place.nivelPrecoMedio),
        ),
    ];

    if (cells.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final type = context.typography;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.hairline),
          bottom: BorderSide(color: colors.hairline),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, cell) in cells.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    cell.$1,
                    style: type.number.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // Com fonte aumentada em tela estreita, a legenda encolhe
                  // em vez de quebrar no meio da palavra.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      cell.$2,
                      style: type.meta.copyWith(color: colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Seguir" / "Seguindo". Ao passar a seguir, o ícone pulsa e solta um confete
/// pequeno nas cores da marca.
class _FollowButton extends StatefulWidget {
  final bool active;
  final VoidCallback onTap;

  const _FollowButton({required this.active, required this.onTap});

  @override
  State<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<_FollowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.favorite,
  );

  // Mesma ideia do LikeIndicator (encolhe → cresce com overshoot → assenta),
  // com amplitude discreta: é um ícone de botão, não um coração de tela cheia.
  static final _scaleSequence = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.92,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.92,
        end: 1.12,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.12,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 35,
    ),
  ]);

  static const _burstAngles = [-90.0, -30.0, 30.0, 90.0, 150.0, 210.0];

  List<Widget> _burst(double progress, AppColors colors) {
    final palette = [colors.ambar, colors.brasa, colors.navy];
    final distance = 13.0 * Curves.easeOut.transform(progress);

    return [
      for (final (i, degrees) in _burstAngles.indexed)
        Transform.translate(
          offset: Offset.fromDirection(degrees * math.pi / 180, distance),
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: palette[i % palette.length].withValues(
                alpha: 1 - progress,
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    final wasActive = widget.active;
    widget.onTap();
    // Só celebra ao ativar (seguir), não ao desativar (deixar de seguir).
    if (!wasActive && !context.reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final icon = Icon(
      widget.active ? Icons.check_rounded : Icons.person_add_alt_1_rounded,
      size: 18,
      color: colors.textPrimary,
    );

    return Semantics(
      selected: widget.active,
      child: VibesterButton(
        variant: VibesterButtonVariant.outline,
        compact: true,
        leading: AnimatedBuilder(
          animation: _controller,
          child: icon,
          builder: (context, child) => Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (_controller.isAnimating) ..._burst(_controller.value, colors),
              Transform.scale(
                scale: _scaleSequence.evaluate(_controller),
                child: child,
              ),
            ],
          ),
        ),
        label: widget.active ? 'Seguindo' : 'Seguir',
        // O botão não troca de estado, então não há o que tremer.
        shakeOnStateChange: false,
        onPressed: _handleTap,
      ),
    );
  }
}

class _PlaceSkeleton extends StatelessWidget {
  const _PlaceSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VibesterSkeleton(
          height: _PlaceHero.height,
          borderRadius: BorderRadius.zero,
        ),
        Padding(
          padding: EdgeInsets.all(AppSpacing.screen),
          child: VibesterSkeletonLines(lines: 3),
        ),
      ],
    );
  }
}

/// O topo do lugar rola como uma foto comum e, no fim, deixa uma faixa da cor
/// da tela atrás da barra de status.
class _CollapsingHeroDelegate extends SliverPersistentHeaderDelegate {
  @override
  final double minExtent;
  final Color color;
  final Widget child;

  const _CollapsingHeroDelegate({
    required this.minExtent,
    required this.color,
    required this.child,
  });

  /// Trecho final do recolhimento em que a faixa aparece.
  static const double _fade = 48;

  @override
  double get maxExtent => _PlaceHero.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final left = maxExtent - minExtent - shrinkOffset;
    final cover = (1 - left / _fade).clamp(0.0, 1.0);

    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            top: -shrinkOffset,
            left: 0,
            right: 0,
            height: maxExtent,
            child: child,
          ),
          if (cover > 0)
            Positioned.fill(
              child: ColoredBox(color: color.withValues(alpha: cover)),
            ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_CollapsingHeroDelegate old) =>
      old.child != child || old.color != color || old.minExtent != minExtent;
}

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color color;

  const _StickyTabBarDelegate({required this.child, required this.color});

  @override
  double get minExtent => VibesterTabs.height;

  @override
  double get maxExtent => VibesterTabs.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(color: color, child: child);

  @override
  bool shouldRebuild(_StickyTabBarDelegate old) =>
      old.child != child || old.color != color;
}
