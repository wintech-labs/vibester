import 'package:flutter/material.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/screens/highlights/property_highlights_screen.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/utils/profile_sync.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/place/favorite_places_rail.dart';
import 'package:mobile/widgets/cards/users/profile_counters.dart';
import 'package:mobile/widgets/cards/users/vibe_card.dart';
import 'package:mobile/widgets/cards/users/vibe_glow.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/media/profile_photo_viewer.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// VOCÊ — o perfil do próprio usuário.
///
/// A versão anterior era, na prática, uma tela administrativa: avatar
/// centralizado, três contadores, dois botões de contorno idênticos
/// ("Configurações" e "Compartilhar perfil", mesmo peso, mesma largura) e três
/// abas, duas delas repetindo listas que já existiam em outra parte do app
/// (favoritos e check-ins agora vivem em "Seus rolês").
///
/// A daqui responde outra pergunta: *quem é essa pessoa?* Nome grande, foto
/// tratada como retrato colado, a vibe que saiu dos lugares e rolês dela, e a
/// grade de fotos ocupando o resto — porque é o que a pessoa fez, e é isso
/// que dá vibe a um perfil. Ajustes e sessão ficam num canto discreto: são
/// manutenção, não identidade.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => UserProfileScreenState();
}

class UserProfileScreenState extends State<UserProfileScreen> {
  final UserService _userService = UserService();
  final GlobalKey<PropertyHighlightsScreenState> _highlightsKey = GlobalKey();
  final _scrollController = ScrollController();
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  /// Impede dois resets empilhados por toques seguidos no botão.
  bool _resetting = false;

  /// Quantidade de posts que a grade de fato carregou. Enquanto a grade não
  /// responde fica `null` e a tela usa o `totalPosts` que veio do perfil.
  int? _gridCount;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchVibe());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Chamado pela casca da Home quando o usuário toca em VOCÊ estando nela:
  /// sobe até o topo e recarrega perfil e registros, com o giro do refresh
  /// à vista.
  Future<void> resetTab() async {
    if (_resetting) return;
    _resetting = true;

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

  /// Chamado pela casca da Home ao entrar neste destino: as telas do
  /// `IndexedStack` são montadas uma vez só e não se atualizariam sozinhas.
  Future<void> refreshProfileData() => _refreshData();

  Future<void> _refreshData({bool force = false}) async {
    final sync = ProfileSync.of(context);
    await Future.wait([sync.pull(), _fetchVibe(force: force)]);
    await sync.push();
  }

  /// O que a vibe usa: a listagem de lugares e as presenças em eventos. Os
  /// favoritos já estão no aparelho.
  Future<void> _fetchVibe({bool force = false}) async {
    final accountId = context.read<UserProvider>().user?.accountId;
    if (accountId == null) return;
    await Future.wait([
      context.read<PlaceListProvider>().fetchPlaces(force: force),
      context.read<EventsListProvider>().fetchCheckIns(
        userId: accountId,
        force: force,
      ),
    ]);
  }

  Future<void> _onRefresh() async {
    await _refreshData(force: true);
    await _highlightsKey.currentState?.refresh();
  }

  Future<void> _shareProfile() async {
    final accountId = context.read<UserProvider>().user?.accountId;
    if (accountId == null) return;

    try {
      final shareUrl = await _userService.generateShareLink(accountId);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Meu perfil no Vibester: $shareUrl',
          subject: 'Meu perfil no Vibester',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Mensagem tratada: nunca a exceção crua na tela.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não deu pra criar o link. Tenta de novo.'),
        ),
      );
      debugPrint('Falha ao compartilhar perfil: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final user = context.watch<UserProvider>().user;

    if (user == null) {
      return Scaffold(
        backgroundColor: colors.noturno,
        body: const Padding(
          padding: EdgeInsets.all(AppSpacing.screen),
          child: VibesterSkeletonLines(lines: 4, spacing: AppSpacing.lg),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.noturno,
      body: RefreshIndicator(
        key: _refreshKey,
        color: colors.ambar,
        backgroundColor: colors.surface,
        onRefresh: _onRefresh,
        child: VibeGlow(
          vibe: myVibe(
            context.watch<UserProvider>(),
            context.watch<PlaceListProvider>(),
            context.watch<EventsListProvider>(),
          ),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _ProfileIdentity(
                  user: user,
                  postsCount: _gridCount ?? user.totalPosts,
                ),
              ),
              SliverToBoxAdapter(
                child: _ProfileActions(onShare: _shareProfile),
              ),
              const SliverToBoxAdapter(child: _ProfileVibe()),
              SliverToBoxAdapter(
                child: FavoritePlacesRail(
                  places: context.select<PlaceListProvider, List<PlaceModel>>(
                    (p) => p.favorites,
                  ),
                  onSeeAll: () => Navigator.pushNamed(context, AppRoutes.saved),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.lg,
                    AppSpacing.screen,
                    0,
                  ),
                  child: BlockTitle(
                    'Seus posts',
                    count: formatCount(_gridCount ?? user.totalPosts),
                  ),
                ),
              ),
              PropertyHighlightsScreen(
                key: _highlightsKey,
                accountId: user.accountId ?? '',
                asSliver: true,
                empty: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.sm,
                    AppSpacing.screen,
                    AppSpacing.dockGap,
                  ),
                  child: Text(
                    'Nenhum post ainda. Aquela foto boa tá parada na '
                    'galeria?',
                    style: context.typography.bodyMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                onCountChanged: (count) {
                  if (mounted && count != _gridCount) {
                    setState(() => _gridCount = count);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------

class _ProfileIdentity extends StatelessWidget {
  final UserModel user;
  final int postsCount;

  const _ProfileIdentity({required this.user, required this.postsCount});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Retrato colado: quadrado com canto rasgado e leve
                // inclinação, no lugar do avatar circular centralizado.
                Transform.rotate(
                  angle: -0.022,
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: colors.scrim.withValues(alpha: 0.5),
                          offset: const Offset(4, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(AppRadius.sm),
                        topRight: Radius.circular(AppRadius.sm),
                        bottomRight: Radius.circular(AppRadius.sm),
                      ),
                      child: SizedBox(
                        width: 84,
                        height: 96,
                        child: ProfilePortraitPhoto(
                          source: user.fotoPerfil,
                          accountId: user.accountId ?? '',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FitText(
                        user.nome.isEmpty ? 'Sem nome' : user.nome,
                        fill: true,
                        // Teto de largura: nome curto ocupa a coluna sem
                        // virar manchete.
                        maxWidth: 108,
                        maxLines: 2,
                        // Sobrenome comprido em tela estreita ou com fonte
                        // aumentada diminui o corpo em vez de ser cortado.
                        minScale: 0.4,
                        style: type.displayLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      if (formatHandle(user.nomeUsuario).isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          formatHandle(user.nomeUsuario),
                          style: type.titleSmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            if (user.bio.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                user.bio,
                style: type.bodyMedium.copyWith(color: colors.textSecondary),
              ),
            ],

            // Os contadores já trazem folga de toque em cima e embaixo.
            const SizedBox(height: AppSpacing.xs),
            ProfileCounters(
              accountId: user.accountId ?? '',
              nome: user.nome,
              postsCount: postsCount,
              seguidores: user.seguidores,
              seguindo: user.seguindo,
            ),
          ],
        ),
      ),
    );
  }
}

/// Ações do perfil: editar por extenso, compartilhar e ajustes em ícones. Sem
/// âmbar: a tela é da pessoa, e nenhuma destas é a ação que o app recomenda.
class _ProfileActions extends StatelessWidget {
  final VoidCallback onShare;

  const _ProfileActions({required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: VibesterButton(
              label: 'Editar perfil',
              variant: VibesterButtonVariant.outline,
              compact: true,
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.personalInformationSettings,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _IconAction(
            icon: Icons.ios_share_rounded,
            label: 'Compartilhar perfil',
            onTap: onShare,
          ),
          const SizedBox(width: AppSpacing.sm),
          _IconAction(
            icon: Icons.tune_rounded,
            label: 'Ajustes',
            onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _IconAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: label,
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Container(
          // Mesma altura do botão ao lado.
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.outline),
          ),
          child: Icon(icon, size: 20, color: colors.textPrimary),
        ),
      ),
    );
  }
}

/// A vibe da pessoa. O toque leva ao que a formou ("Seus rolês") ou, para quem
/// ainda não tem nenhuma, aos lugares para favoritar.
class _ProfileVibe extends StatelessWidget {
  const _ProfileVibe();

  @override
  Widget build(BuildContext context) {
    final places = context.watch<PlaceListProvider>();
    final events = context.watch<EventsListProvider>();
    final vibe = myVibe(context.watch<UserProvider>(), places, events);
    final hasOutings =
        places.favorites.isNotEmpty || events.checkIns.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        0,
      ),
      child: VibeCard(
        vibe: vibe,
        onTap: () => Navigator.pushNamed(
          context,
          hasOutings ? AppRoutes.saved : AppRoutes.hotPlaces,
        ),
      ),
    );
  }
}
