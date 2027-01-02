import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/safety/blocked_profile.dart';
import 'package:mobile/models/safety/report_reason.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/screens/highlights/property_highlights_screen.dart';
import 'package:mobile/service/safety/safety_service.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/users/profile_counters.dart';
import 'package:mobile/widgets/cards/place/favorite_places_rail.dart';
import 'package:mobile/widgets/cards/users/vibe_card.dart';
import 'package:mobile/widgets/cards/users/vibe_glow.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/media/profile_photo_viewer.dart';
import 'package:mobile/widgets/motion/presence_pop.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/motion/vibester_shake.dart';
import 'package:mobile/widgets/safety/report_sheet.dart';
import 'package:mobile/widgets/safety/safety_actions.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Perfil de outra pessoa.
///
/// Mesma composição do perfil próprio (retrato colado, nome grande, números em
/// destaque, grade de fotos), com a ação trocada: onde o seu perfil tem "Seus
/// rolês", aqui fica **Seguir** — a única decisão que essa tela pede.
///
/// O menu ⋯ oferece denunciar e bloquear (App Store Guideline 1.2). Perfil
/// bloqueado esconde as publicações e troca Seguir por Desbloquear; perfil que
/// bloqueou quem está vendo aparece como indisponível.
///
/// A vibe e os lugares favoritos são os gravados no perfil **dela**, nunca os
/// dos providers da sessão atual.
///
/// As abas de "favoritos" e "check-in" saíram: elas mostravam,
/// para qualquer visitante, os favoritos e os check-ins do **usuário logado**,
/// não os da pessoa sendo visitada (`FavoritePlacesScreen` e
/// `FavoritesEventsScreen` leem os providers da sessão atual). Além de não ser
/// o conteúdo prometido pela aba, é informação de outra pessoa aparecendo no
/// perfil errado.
class OtherUsersProfileScreen extends StatefulWidget {
  final String accountId;

  const OtherUsersProfileScreen({super.key, required this.accountId});

  @override
  State<OtherUsersProfileScreen> createState() =>
      _OtherUsersProfileScreenState();
}

class _OtherUsersProfileScreenState extends State<OtherUsersProfileScreen> {
  final UserService _userService = UserService();
  final SafetyService _safetyService = SafetyService();
  final GlobalKey<PropertyHighlightsScreenState> _highlightsKey = GlobalKey();

  late Future<UserModel> _userFuture = _loadUser();

  /// Favoritos da pessoa. Chegam depois do perfil, sem segurá-lo.
  List<PlaceModel> _favorites = const [];

  /// O trilho mostra os mais recentes; o resto não vale a busca.
  static const _maxFavorites = 12;

  bool _isFollowing = false;
  bool _loadingFollow = false;

  /// Quantidade de posts que a grade de fato carregou. Enquanto a grade não
  /// responde (ou está oculta por bloqueio) fica `null` e a tela usa o
  /// `totalPosts` que veio do perfil.
  int? _gridCount;

  /// Situação de bloqueio lida do backend ao abrir. O lado "eu bloqueei" também
  /// é refletido pelo [BlockProvider], que muda na hora ao bloquear.
  BlockStatus _blockStatus = BlockStatus.none;
  bool _loadingUnblock = false;

  // Gatilhos de animação do botão, só por ação do usuário: seguir celebra
  // como confirmar presença; deixar de seguir (ou voltar atrás por erro) treme.
  int _followPops = 0;
  int _followShakes = 0;

  Future<UserModel> _loadUser() async {
    final currentUserId = context.read<UserProvider>().user?.accountId;
    final logado = currentUserId != null;

    final results = await Future.wait<Object>([
      _userService.getProfile(widget.accountId),
      logado
          ? _userService.isFollowing(
              followerId: currentUserId,
              followingId: widget.accountId,
            )
          : Future.value(false),
      // Falha aqui não pode esconder o perfil: sem a resposta, trata como sem
      // bloqueio (o backend continua impedindo seguir quem bloqueou).
      logado
          ? _safetyService
                .status(widget.accountId)
                .catchError((Object _) => BlockStatus.none)
          : Future.value(BlockStatus.none),
    ]);

    final profileData = results[0] as Map<String, dynamic>;
    final isFollowing = results[1] as bool;
    final blockStatus = results[2] as BlockStatus;

    if (mounted) {
      setState(() {
        _isFollowing = isFollowing;
        _blockStatus = blockStatus;
      });
    }

    final user = UserModel.fromProfileJson(
      profileData,
      accountId: widget.accountId,
    );
    unawaited(_loadFavorites(user.favoritePlaceIds ?? const []));
    return user;
  }

  Future<void> _loadFavorites(List<String> ids) async {
    if (!mounted) return;
    try {
      final places = await context.read<PlaceListProvider>().byIds(
        ids.sublist(max(0, ids.length - _maxFavorites)),
      );
      if (mounted) setState(() => _favorites = places);
    } catch (e) {
      // Sem os lugares o trilho não aparece; o perfil segue inteiro.
      debugPrint('Falha ao carregar os favoritos do perfil: $e');
    }
  }

  bool get _podeModerar {
    final currentUserId = context.read<UserProvider>().user?.accountId;
    return currentUserId != null && currentUserId != widget.accountId;
  }

  bool _bloqueando(BlockProvider blocks) =>
      blocks.isBlocked(widget.accountId) ||
      (_blockStatus.bloqueando && !_desbloqueadoNestaTela);

  /// Desbloquear pelo botão desta tela precisa vencer o `bloqueando` que veio
  /// do backend ao abrir.
  bool _desbloqueadoNestaTela = false;

  Future<void> _onRefresh() async {
    setState(() => _userFuture = _loadUser());
    await Future.wait([
      _userFuture,
      _highlightsKey.currentState?.refresh() ?? Future.value(),
    ]);
  }

  /// Seguir/deixar de seguir com atualização otimista do contador: o número
  /// muda junto com o botão e só volta atrás se a chamada falhar.
  Future<void> _alternarSeguir(UserModel otherUser) async {
    final currentUserId = context.read<UserProvider>().user?.accountId;
    if (currentUserId == null || _loadingFollow) return;

    final seguiaAntes = _isFollowing;
    setState(() {
      _loadingFollow = true;
      if (seguiaAntes) {
        _followShakes++;
      } else {
        _followPops++;
      }
      _isFollowing = !seguiaAntes;
      otherUser.seguidores += seguiaAntes ? -1 : 1;
    });

    try {
      if (seguiaAntes) {
        await _userService.unfollowUser(
          followerId: currentUserId,
          followingId: widget.accountId,
        );
      } else {
        await _userService.followUser(
          followerId: currentUserId,
          followingId: widget.accountId,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        // Voltar atrás por erro treme, nunca celebra.
        _followShakes++;
        _isFollowing = seguiaAntes;
        otherUser.seguidores += seguiaAntes ? 1 : -1;
      });
      debugPrint('Falha ao seguir/desseguir: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            seguiaAntes
                ? 'Não deu pra deixar de seguir. Tenta de novo.'
                : 'Não deu pra seguir. Tenta de novo.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingFollow = false);
    }
  }

  Future<void> _shareProfile() async {
    try {
      final shareUrl = await _userService.generateShareLink(widget.accountId);
      await SharePlus.instance.share(
        ShareParams(text: 'Olha esse perfil no Vibester: $shareUrl'),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint('Falha ao compartilhar perfil: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não deu pra criar o link. Tenta de novo.'),
        ),
      );
    }
  }

  Future<void> _abrirOpcoes(UserModel user) async {
    final bloqueando = _bloqueando(context.read<BlockProvider>());

    final action = await showSafetyActionsSheet(
      context,
      actions: [
        SafetyAction.reportProfile,
        bloqueando ? SafetyAction.unblock : SafetyAction.block,
      ],
    );
    if (!mounted || action == null) return;

    switch (action) {
      case SafetyAction.reportProfile:
        await showReportSheet(
          context,
          targetType: ReportTargetType.user,
          targetId: widget.accountId,
        );
      case SafetyAction.block:
        final bloqueado = await confirmAndBlockUser(
          context,
          accountId: widget.accountId,
          displayName: user.nome,
        );
        if (bloqueado && mounted) {
          setState(() {
            _desbloqueadoNestaTela = false;
            // O backend desfaz o follow; o contador acompanha.
            if (_isFollowing) {
              _isFollowing = false;
              user.seguidores = max(0, user.seguidores - 1);
            }
          });
        }
      case SafetyAction.unblock:
        await _desbloquear();
      // Só existem no ⋯ de uma publicação; aqui o alvo é o perfil.
      case SafetyAction.reportPost:
      case SafetyAction.deletePost:
        break;
    }
  }

  Future<void> _desbloquear() async {
    if (_loadingUnblock) return;
    setState(() => _loadingUnblock = true);
    final ok = await unblockUser(context, accountId: widget.accountId);
    if (!mounted) return;
    setState(() {
      _loadingUnblock = false;
      if (ok) _desbloqueadoNestaTela = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final blocks = context.watch<BlockProvider>();

    return Scaffold(
      backgroundColor: colors.noturno,
      body: FutureBuilder<UserModel>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.screen),
                child: VibesterSkeletonLines(lines: 4, spacing: AppSpacing.lg),
              ),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return SafeArea(
              child: VibesterState.error(
                message: 'Esse perfil não carregou. Tenta de novo.',
                onAction: () => setState(() => _userFuture = _loadUser()),
              ),
            );
          }

          final user = snapshot.data!;
          final bloqueando = _bloqueando(blocks);

          if (_blockStatus.bloqueadoPor && !bloqueando) {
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
                    child: _BackButton(),
                  ),
                  const Expanded(
                    child: VibesterState(
                      headline: 'Perfil indisponível',
                      message: 'Esse perfil não está disponível.',
                      icon: Icons.person_off_outlined,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: colors.ambar,
            backgroundColor: colors.surface,
            onRefresh: _onRefresh,
            child: VibeGlow(
              vibe: bloqueando ? null : Vibe.byId(user.vibe),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _OtherIdentity(
                      user: user,
                      postsCount: _gridCount ?? user.totalPosts,
                      isFollowing: _isFollowing,
                      loading: _loadingFollow,
                      pops: _followPops,
                      shakes: _followShakes,
                      blocked: bloqueando,
                      loadingUnblock: _loadingUnblock,
                      onFollow: () => _alternarSeguir(user),
                      onUnblock: _desbloquear,
                      onShare: _shareProfile,
                      onMore: _podeModerar ? () => _abrirOpcoes(user) : null,
                    ),
                  ),
                  if (bloqueando)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.screen),
                        child: Text(
                          'Você bloqueou esse perfil. Os posts ficam escondidos '
                          'até você desbloquear.',
                          style: context.typography.bodyMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    if (Vibe.byId(user.vibe) case final vibe?)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screen,
                            AppSpacing.lg,
                            AppSpacing.screen,
                            0,
                          ),
                          child: VibeCard(vibe: vibe),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: FavoritePlacesRail(places: _favorites),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.xxl,
                          AppSpacing.screen,
                          AppSpacing.sm,
                        ),
                        child: BlockTitle(
                          'Posts',
                          count: formatCount(_gridCount ?? user.totalPosts),
                        ),
                      ),
                    ),
                    PropertyHighlightsScreen(
                      key: _highlightsKey,
                      accountId: widget.accountId,
                      asSliver: true,
                      onCountChanged: (count) {
                        if (mounted && count != _gridCount) {
                          setState(() => _gridCount = count);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: 'Voltar',
      child: VibesterPressable(
        onTap: () => Navigator.maybePop(context),
        borderRadius: AppRadius.smAll,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: colors.hairline),
          ),
          child: Icon(
            Icons.arrow_back_rounded,
            size: 20,
            color: colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _OtherIdentity extends StatelessWidget {
  final UserModel user;
  final int postsCount;
  final bool isFollowing;
  final bool loading;
  final int pops;
  final int shakes;
  final bool blocked;
  final bool loadingUnblock;
  final VoidCallback onFollow;
  final VoidCallback onUnblock;
  final VoidCallback onShare;

  /// Nulo quando não há sessão (link aberto deslogado): denunciar e bloquear
  /// exigem conta.
  final VoidCallback? onMore;

  const _OtherIdentity({
    required this.user,
    required this.postsCount,
    required this.isFollowing,
    required this.loading,
    required this.pops,
    required this.shakes,
    required this.blocked,
    required this.loadingUnblock,
    required this.onFollow,
    required this.onUnblock,
    required this.onShare,
    this.onMore,
  });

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
                const _BackButton(),
                const Spacer(),
                Semantics(
                  button: true,
                  label: 'Compartilhar perfil',
                  child: VibesterPressable(
                    onTap: onShare,
                    borderRadius: AppRadius.pillAll,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.ios_share_rounded,
                        size: 20,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
                if (onMore != null)
                  Semantics(
                    button: true,
                    label: 'Mais opções do perfil',
                    child: VibesterPressable(
                      onTap: onMore,
                      borderRadius: AppRadius.pillAll,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.more_horiz_rounded,
                          size: 22,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.lg),

            Row(
              children: [
                Transform.rotate(
                  angle: 0.02,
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
                        width: 92,
                        height: 106,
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

            if (user.bio.isNotEmpty && !blocked) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                user.bio,
                style: type.bodyMedium.copyWith(color: colors.textSecondary),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),
            ProfileCounters(
              accountId: user.accountId ?? '',
              nome: user.nome,
              postsCount: postsCount,
              seguidores: user.seguidores,
              seguindo: user.seguindo,
              // Perfil bloqueado esconde as publicações; a gente dele
              // segue a mesma regra.
              enabled: !blocked,
            ),

            const SizedBox(height: AppSpacing.xl),
            if (blocked)
              VibesterButton(
                label: 'Desbloquear',
                icon: Icons.lock_open_rounded,
                variant: VibesterButtonVariant.outline,
                state: loadingUnblock
                    ? VibesterButtonState.loading
                    : VibesterButtonState.idle,
                onPressed: onUnblock,
              )
            else
              // Seguir celebra como confirmar presença; deixar de seguir
              // (ou voltar atrás por erro) mantém a tremida.
              VibesterShake(
                trigger: shakes,
                child: PresencePop(
                  trigger: pops,
                  child: VibesterButton(
                    shakeOnStateChange: false,
                    label: 'Seguir',
                    successLabel: 'Seguindo',
                    icon: Icons.person_add_alt_1_rounded,
                    variant: isFollowing
                        ? VibesterButtonVariant.outline
                        : VibesterButtonVariant.primary,
                    state: loading
                        ? VibesterButtonState.loading
                        : isFollowing
                        ? VibesterButtonState.success
                        : VibesterButtonState.idle,
                    onPressed: onFollow,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
