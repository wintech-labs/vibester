import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/service/event/event_service.dart';
import 'package:mobile/service/share_links.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/hero_tags.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/users/map_event.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/status_bar_sliver.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_tag.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/graffiti/sticker_tag.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';
import 'package:mobile/widgets/indicators/lineup_indicator.dart';
import 'package:mobile/widgets/motion/presence_pop.dart';
import 'package:mobile/widgets/motion/staggered_entrance.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/motion/vibester_shake.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Detalhe do evento.
///
/// Reescrita a partir de uma tela que empilhava caixa dentro de caixa (um
/// `Container` com gradiente dentro de um `Stack` dentro de um `SizedBox`
/// com altura proporcional, e as informações básicas dentro de um card
/// arredondado com divisórias internas). A versão nova segue a regra do
/// briefing — a interface respira, e a informação vive sobre o fundo, não
/// dentro de molduras:
///
/// * **Cartaz em tela cheia** com paralaxe no scroll, a base rasgada como
///   papel e o nome do rolê enchendo a largura sobre a foto. A imagem é a
///   mesma do card de origem, então a transição `Hero` continua a arte de
///   onde o usuário tocou.
/// * **Ficha técnica** em linhas separadas por fio de 1px — sem card, sem
///   fundo, sem borda arredondada.
/// * **CTA fixo no rodapé**, na zona do polegar, sempre visível: a decisão de
///   ir não pode depender de rolar até o fim da página.
///
/// Nada aqui inventa dado: "quem vai" mostra `totalConfirmed` como veio da
/// API, o botão de ingresso só existe quando há `ticketLink`, e o line-up só
/// aparece quando a API mandou artistas.
class EventDetailScreen extends StatefulWidget {
  final EventModel eventModel;

  const EventDetailScreen({super.key, required this.eventModel});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final EventService _eventService = EventService();
  late EventModel _event = widget.eventModel;
  bool _isTogglingPresence = false;

  /// Gatilhos da reação do botão de presença. Contadores (e não o
  /// `isFavorite`) para que só a ação do usuário anime — o status carregado
  /// da API ao abrir a tela troca o estado sem celebrar.
  int _presencePops = 0;
  int _presenceShakes = 0;

  @override
  void initState() {
    super.initState();
    _carregarStatusDePresenca();
  }

  Future<void> _carregarStatusDePresenca() async {
    final userId = context.read<UserProvider>().user?.accountId;
    final eventId = _event.id;
    if (userId == null || eventId == null) return;

    final checkedIn = await _eventService.getCheckInStatus(
      eventId: eventId,
      userId: userId,
    );

    if (mounted) {
      setState(() => _event = _event.copyWith(isFavorite: checkedIn));
    }
  }

  /// Confirmação otimista: o estado e o contador mudam antes da resposta da
  /// API e só voltam atrás em erro real — 409 significa que o servidor já
  /// está no estado pretendido (corrida com outra tela), então não é erro.
  Future<void> _alternarPresenca() async {
    final userId = context.read<UserProvider>().user?.accountId;
    final eventId = _event.id;
    if (userId == null || eventId == null || _isTogglingPresence) return;

    final confirmadoAntes = _event.isFavorite;
    final eventsProvider = context.read<EventsListProvider>();
    setState(() {
      _isTogglingPresence = true;
      if (confirmadoAntes) {
        _presenceShakes++;
      } else {
        _presencePops++;
      }
      _event = _event.copyWith(
        isFavorite: !confirmadoAntes,
        totalConfirmed: confirmadoAntes
            ? _event.totalConfirmed - 1
            : _event.totalConfirmed + 1,
      );
    });

    try {
      if (confirmadoAntes) {
        await _eventService.checkOut(eventId: eventId, userId: userId);
      } else {
        await _eventService.checkIn(eventId: eventId, userId: userId);
      }
      eventsProvider.setCheckIn(_event, confirmed: !confirmadoAntes);
    } catch (e) {
      final is409 = e.toString().contains('409');
      if (is409) eventsProvider.setCheckIn(_event, confirmed: !confirmadoAntes);
      if (!is409 && mounted) {
        setState(() {
          // Voltar atrás por erro treme, nunca celebra.
          _presenceShakes++;
          _event = _event.copyWith(
            isFavorite: confirmadoAntes,
            totalConfirmed: _event.totalConfirmed + (confirmadoAntes ? 1 : -1),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não deu pra salvar agora. Tenta de novo.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isTogglingPresence = false);
    }
  }

  Future<void> _compartilhar() async {
    final eventId = _event.id;
    final texto = [
      _event.titulo,
      '${_event.fullDateLabel} · ${_event.timeLabel}',
      if (_event.localizacao.isNotEmpty) _event.localizacao,
      if (eventId != null)
        'Olha esse rolê no Vibester: ${ShareLinks.event(eventId)}'
      else
        'Visto no Vibester',
    ].join('\n');

    await SharePlus.instance.share(
      ShareParams(text: texto, subject: _event.titulo),
    );
  }

  Future<void> _abrirIngresso() async {
    final uri = Uri.tryParse(_event.ticketLink);
    if (uri == null) return;

    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não deu pra abrir esse link. Tenta de novo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final hasTicket = _event.ticketLink.isNotEmpty;

    return Scaffold(
      backgroundColor: colors.noturno,
      body: Stack(
        children: [
          StatusBarCover(
            after: _EventHero.heightOf(context),
            child: CustomScrollView(
              slivers: [
                _EventHero(event: _event, onShare: _compartilhar),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.xl,
                      AppSpacing.screen,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StaggeredEntrance(
                          index: 0,
                          child: _FactSheet(event: _event),
                        ),

                        if (_event.totalConfirmed > 0)
                          StaggeredEntrance(
                            index: 1,
                            child: _Confirmed(count: _event.totalConfirmed),
                          ),

                        if (_event.artistas.isNotEmpty ||
                            (_event.lineUp?.isNotEmpty ?? false))
                          StaggeredEntrance(
                            index: 2,
                            child: _Block(
                              label: 'Line-up',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_event.artistas.isNotEmpty)
                                    Text(
                                      _event.artistas,
                                      style: type.titleMedium.copyWith(
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                  if (_event.lineUp?.isNotEmpty ?? false) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    LineupIndicator(lineup: _event.lineUp),
                                  ],
                                ],
                              ),
                            ),
                          ),

                        if (_event.informacoes.isNotEmpty)
                          StaggeredEntrance(
                            index: 3,
                            child: _Block(
                              label: 'O que rola',
                              child: Text(
                                _event.informacoes,
                                style: type.bodyMedium.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ),

                        if (_event.localizacao.isNotEmpty)
                          StaggeredEntrance(
                            index: 4,
                            child: _Block(
                              label: 'Onde é',
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _event.placeLabel,
                                    style: type.titleSmall.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  MapEvent(endereco: _event.localizacao),
                                  if (_event.placeId != null) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    VibesterButton(
                                      label: 'Ver o lugar',
                                      icon: Icons.storefront_outlined,
                                      variant: VibesterButtonVariant.outline,
                                      compact: true,
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        AppRoutes.placeDetail,
                                        arguments: _event.placeId,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),

                        if (_event.organizador.isNotEmpty)
                          _Block(
                            label: 'Quem faz',
                            child: Text(
                              _event.organizador,
                              style: type.bodyMedium.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Espaço para a barra de ação fixa não cobrir o último bloco.
                const SliverPadding(padding: EdgeInsets.only(bottom: 140)),
              ],
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: _ActionBar(
              event: _event,
              busy: _isTogglingPresence,
              pops: _presencePops,
              shakes: _presenceShakes,
              onPresence: _alternarPresenca,
              onTicket: hasTicket ? _abrirIngresso : null,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Cartaz
// -----------------------------------------------------------------------

/// Cabeçalho em cartaz com paralaxe: a imagem sobe a metade da velocidade do
/// scroll, então a página parece deslizar *sobre* o cartaz — o mesmo efeito
/// de virar uma folha colada por cima de outra.
///
/// A base é um rasgo de papel ([TornEdge]) por fora da paralaxe: a foto se
/// move por trás e o rasgo acompanha a borda de baixo do cabeçalho, sem ser
/// cortado pela rolagem.
class _EventHero extends StatelessWidget {
  final EventModel event;
  final VoidCallback onShare;

  const _EventHero({required this.event, required this.onShare});

  static double heightOf(BuildContext context) =>
      MediaQuery.sizeOf(context).height * 0.52;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return SliverAppBar(
      pinned: false,
      floating: false,
      expandedHeight: heightOf(context),
      backgroundColor: colors.noturno,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      stretch: true,
      flexibleSpace: TornEdge(
        seed: (event.id ?? event.titulo).hashCode & 0xFFFF,
        amplitude: 6,
        feather: 26,
        topRadius: 0,
        child: FlexibleSpaceBar(
          stretchModes: const [StretchMode.zoomBackground],
          background: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: eventImageHeroTag(event),
                child: VibesterImage(
                  source: event.imageUrl,
                  alignment: Alignment.topCenter,
                  placeholderIcon: Icons.local_activity_outlined,
                  fullResolution: true,
                ),
              ),
              const Grain(opacity: 0.07, density: 0.45),
              DecoratedBox(
                decoration: BoxDecoration(gradient: colors.photoScrim),
              ),

              Positioned(
                left: AppSpacing.screen,
                right: AppSpacing.screen,
                bottom: AppSpacing.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (event.isHappeningNow)
                          const StickerTag.live()
                        else if (event.categoria.isNotEmpty)
                          StickerTag(label: categoryLabel(event.categoria)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // O nome já é letra de cartaz e a altura da foto é fixa:
                    // sem o aumento de fonte do sistema, ele não perde
                    // palavras em tela estreita.
                    MediaQuery.withNoTextScaling(
                      child: FitText(
                        event.titulo,
                        fill: true,
                        maxLines: 2,
                        // Corpo de cartaz: o nome curto enche a foto e o
                        // comprido diminui até caber em duas linhas.
                        minScale: 0.4,
                        style: type.displayHuge.copyWith(
                          fontSize: 84,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Ações flutuantes com o padding do topo respeitado.
              Positioned(
                top: MediaQuery.of(context).padding.top + AppSpacing.sm,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                child: Row(
                  children: [
                    _GlassAction(
                      icon: Icons.arrow_back_rounded,
                      label: 'Voltar',
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    _GlassAction(
                      icon: Icons.ios_share_rounded,
                      label: 'Compartilhar',
                      onTap: onShare,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão sobre foto. Fundo escuro sólido em vez de `BackdropFilter`: blur em
/// cima de imagem grande custa uma passada de GPU por frame durante o scroll,
/// e o ganho visual aqui seria zero.
class _GlassAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GlassAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.colors.scrim.withValues(alpha: 0.55),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------
// Conteúdo
// -----------------------------------------------------------------------

/// Ficha técnica: linhas de rótulo/valor separadas por fio. O rótulo é texto
/// de apoio e o valor é o que se lê primeiro.
class _FactSheet extends StatelessWidget {
  final EventModel event;

  const _FactSheet({required this.event});

  @override
  Widget build(BuildContext context) {
    final countdown = event.countdownLabel;

    return Column(
      children: [
        _FactRow(
          label: 'Quando',
          value: event.fullDateLabel,
          trailing: countdown,
        ),
        _FactRow(label: 'Hora', value: event.timeLabel),
        if (event.localizacao.isNotEmpty)
          _FactRow(label: 'Onde', value: event.placeLabel),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  final String label;
  final String value;
  final String? trailing;

  const _FactRow({required this.label, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            // A coluna acompanha o aumento de fonte do sistema.
            width: MediaQuery.textScalerOf(context).scale(68),
            child: Text(
              label,
              style: type.meta.copyWith(color: colors.textSecondary),
            ),
          ),
          Expanded(
            // A etiqueta fica ao lado do valor quando cabe e desce quando não:
            // a data nunca é espremida por ela.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  value,
                  style: type.titleMedium.copyWith(color: colors.textPrimary),
                ),
                if (trailing != null)
                  VibesterTag(trailing!, tone: TagTone.brand),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Prova social real: o número vem de `totalConfirmed`, da API. Sem avatares
/// inventados e sem "muita gente vai" — se o backend não sabe quem são, a
/// tela não finge saber.
class _Confirmed extends StatelessWidget {
  final int count;

  const _Confirmed({required this.count});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            formatCount(count),
            style: type.number.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              count == 1 ? 'pessoa marcou que vai' : 'pessoas marcaram que vão',
              style: type.bodyMedium.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bloco de conteúdo com título. Sem card: só o título, o respiro e o texto.
class _Block extends StatelessWidget {
  final String label;
  final Widget child;

  const _Block({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BlockTitle(label),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Barra de ação fixa no rodapé. Uma ação principal (confirmar presença) e,
/// quando existe link, uma secundária ao lado, neutra — nunca dois botões do
/// mesmo peso disputando o polegar.
class _ActionBar extends StatelessWidget {
  final EventModel event;
  final bool busy;
  final int pops;
  final int shakes;
  final VoidCallback onPresence;
  final VoidCallback? onTicket;

  const _ActionBar({
    required this.event,
    required this.busy,
    required this.pops,
    required this.shakes,
    required this.onPresence,
    this.onTicket,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final confirmed = event.isFavorite;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        MediaQuery.of(context).padding.bottom + AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.noturno,
        border: Border(top: BorderSide(color: colors.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            // Confirmar celebra como a curtida; desconfirmar (ou voltar atrás
            // por erro) mantém a tremida.
            child: VibesterShake(
              trigger: shakes,
              child: PresencePop(
                trigger: pops,
                child: VibesterButton(
                  shakeOnStateChange: false,
                  label: 'Vou nessa',
                  successLabel: 'Tô dentro',
                  icon: Icons.bolt_rounded,
                  variant: confirmed
                      ? VibesterButtonVariant.outline
                      : VibesterButtonVariant.primary,
                  state: busy
                      ? VibesterButtonState.loading
                      : confirmed
                      ? VibesterButtonState.success
                      : VibesterButtonState.idle,
                  onPressed: onPresence,
                ),
              ),
            ),
          ),
          if (onTicket != null) ...[
            const SizedBox(width: AppSpacing.md),
            Semantics(
              button: true,
              label: 'Garantir ingresso',
              child: VibesterPressable(
                onTap: onTicket,
                borderRadius: AppRadius.pillAll,
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.outline,
                      width: AppStroke.regular,
                    ),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
