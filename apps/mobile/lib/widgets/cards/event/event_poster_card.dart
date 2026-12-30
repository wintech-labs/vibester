import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/hero_tags.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_tag.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/graffiti/sticker_tag.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Contexto em que o card aparece. Um componente, quatro composições — em
/// vez de quatro widgets quase iguais (era o caso antes: `EventCard`,
/// `FeaturedEvents`, `WeeklyEvents` e `IWillGoEventCard` repetiam a mesma
/// imagem com scrim e o mesmo `DateFormat` de quatro maneiras diferentes).
enum EventCardVariant {
  /// Cartaz de trilho horizontal — o card de evento da Home.
  hero,

  /// Cartaz miúdo, para trilho denso onde o evento é sugestão, não manchete.
  compact,

  /// Linha larga de lista vertical, com bloco de data à esquerda.
  wide,
}

/// Card de evento do Vibester.
///
/// O princípio é **imagem primeiro**: o cartaz do evento é o conteúdo, não a
/// ilustração de um formulário. Por isso não existe caixa branca em volta,
/// nem título fora da arte — o texto entra *sobre* a imagem, protegido por um
/// scrim de leitura, como legenda impressa sobre um lambe-lambe.
///
/// **Forma.** As quatro quinas têm o mesmo raio. O card não usa mais o "canto
/// rasgado" (quina inferior esquerda reta) descrito no `DESIGN_SYSTEM.md` §4
/// — foi decisão de produto para este componente. `PlaceTile`, o card de post
/// e a foto de perfil continuam com o canto rasgado; se a decisão valer pro
/// app inteiro, é lá que ela precisa ser repetida.
///
/// **Escala.** O cartaz é um retângulo deitado 16:10 ([posterAspect]) que
/// ocupa 74% da largura da tela no trilho ([railWidth]) — antes era retrato
/// 3:4 a 76%, ou seja ~450pt de altura: um evento por tela, sem comparação
/// possível entre dois rolês e com o cabeçalho da seção já fora de vista.
/// Deitado, o mesmo card ocupa ~180pt: cabe a seção inteira no campo de
/// visão, e a foto do evento (quase sempre um flyer horizontal ou uma foto de
/// pista) entra sem ser cortada nas laterais.
///
/// **Cor e moldura.** O card tem moldura de acento — `brasa` quando o evento
/// está rolando, `ambar` no resto — e um véu da mesma cor subindo da base da
/// foto (`AppColors.photoTint`), por cima do scrim preto: um card com foto
/// escura continua sendo um objeto colorido na tela, não um retângulo cinza.
/// Não há sombra nem halo por baixo: quem separa o card do fundo é a moldura.
///
/// **Legenda.** O nome do rolê enche a largura do cartaz ([FitText]), e a
/// linha acima traz só hora e local. Quem diz o dia é o adesivo colado no
/// topo: "Rolando agora", "Hoje" ou, em papel, "Qua 30".
///
/// **Rasgo.** [torn] termina a foto num rasgo de papel ([TornEdge]) no lugar
/// da moldura. É opcional e desligado por padrão: hoje só o EXPLORAR liga.
class EventPosterCard extends StatelessWidget {
  final EventModel event;
  final EventCardVariant variant;

  /// Largura fixa (trilhos horizontais). Nulo = ocupa a largura disponível.
  final double? width;

  /// Toque. Padrão: abre o detalhe do evento.
  final VoidCallback? onTap;

  /// Participa da transição compartilhada card → detalhe. Desligue quando o
  /// mesmo evento puder aparecer duas vezes na mesma tela (dois `Hero` com a
  /// mesma tag na mesma rota quebram a transição).
  final bool hero;

  /// Termina a foto num rasgo de papel — ver a nota de **Rasgo** na classe.
  final bool torn;

  /// A lista já abre cada dia com um título (a agenda): na variante `wide`, a
  /// coluna da esquerda traz a hora em vez de repetir a data.
  final bool dayShownAbove;

  const EventPosterCard({
    super.key,
    required this.event,
    this.variant = EventCardVariant.hero,
    this.width,
    this.onTap,
    this.hero = true,
    this.torn = false,
    this.dayShownAbove = false,
  });

  /// Raio igual nas quatro quinas — ver a nota de **Forma** na classe.
  static const _cornerRadius = BorderRadius.all(Radius.circular(AppRadius.md));

  /// Proporção do cartaz: retângulo deitado, largura maior que altura.
  ///
  /// Era 3:4 (retrato), o que num aparelho de 390pt dava ~450pt de altura —
  /// **um** evento por tela. Em 16:10 o mesmo card fica em ~180pt: o trilho
  /// inteiro cabe abaixo do cabeçalho da seção, e a proporção deitada é a que
  /// combina com a imagem que a API costuma entregar (flyer horizontal, foto
  /// de pista), que no formato retrato vinha cortada nas laterais.
  static const double posterAspect = 16 / 10;

  /// Largura do cartaz num trilho horizontal, derivada da largura da tela.
  ///
  /// Os 0.74 deixam o card largo — é a dimensão que ele ganhou ao deitar — e
  /// ainda assim reservam a faixa da direita pro próximo cartaz aparecer: é
  /// essa borda visível que comunica que o trilho anda pro lado. O piso e o
  /// teto seguram o tamanho nos extremos (aparelho estreito e tablet).
  static double railWidth(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.74).clamp(240.0, 340.0);

  /// Altura correspondente a [railWidth] — é o que o trilho horizontal
  /// reserva. Como todo o texto do cartaz vive *dentro* da imagem, a altura
  /// depende só da largura: nenhum ajuste de fonte do sistema pode estourar
  /// o trilho.
  static double railHeight(BuildContext context) =>
      railWidth(context) / posterAspect;

  /// Mesma forma do cartaz, em escala menor — miniatura da variante `wide`.
  static const _thumbCornerRadius = BorderRadius.all(
    Radius.circular(AppRadius.sm),
  );

  /// Lado da miniatura da variante `wide`, e o lado em aparelho estreito,
  /// onde quem precisa do espaço é o nome.
  static const _thumbSize = 84.0;
  static const _thumbSizeNarrow = 64.0;

  /// Teto de aumento de fonte **dentro** do cartaz. A altura dele é fixa pela
  /// proporção da foto; sem teto, a legenda ampliada cobriria o adesivo.
  static const _posterTextScale = 1.15;

  /// Semente do rasgo: o mesmo evento rasga sempre igual, e dois vizinhos não.
  int get _tornSeed => (event.id ?? event.titulo).hashCode & 0xFFFF;

  void _open(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    Navigator.pushNamed(context, AppRoutes.eventDetail, arguments: event);
  }

  @override
  Widget build(BuildContext context) {
    return VibesterPressable(
      onTap: () => _open(context),
      pressScale: AppMotion.scalePress,
      borderRadius: _cornerRadius,
      child: switch (variant) {
        EventCardVariant.hero => _buildPoster(context, large: true),
        EventCardVariant.compact => _buildPoster(context, large: false),
        EventCardVariant.wide => _buildWide(context),
      },
    );
  }

  Widget _image(BuildContext context) {
    final image = VibesterImage(
      source: event.imageUrl,
      alignment: Alignment.topCenter,
      placeholderIcon: Icons.local_activity_outlined,
      // Mesma decodificação do detalhe: o cartaz voa pronto no Hero.
      fullResolution: hero,
    );
    return hero ? Hero(tag: eventImageHeroTag(event), child: image) : image;
  }

  // -------------------------------------------------------------------
  // Cartaz (hero / compact)
  // -------------------------------------------------------------------

  Widget _buildPoster(BuildContext context, {required bool large}) {
    final colors = context.colors;
    final type = context.typography;
    final happening = event.isHappeningNow;

    // Acento do card. Um evento rolando agora puxa `brasa` — a cor urgente da
    // paleta — e o resto puxa `ambar`. É essa cor que aparece na moldura e no
    // véu sobre a foto.
    final accent = happening ? colors.live : colors.ambar;

    // A moldura do card que está rolando é sólida; a dos outros é a mesma cor
    // em meia força. A hierarquia continua de pé mesmo com todo card colorido.
    final frame = happening ? accent : accent.withValues(alpha: 0.55);

    // Sem data na legenda: quem diz o dia é o adesivo no topo do cartaz.
    final meta = event.metaLine(includeDay: false, includeLocation: large);

    final padding = large ? AppSpacing.md + 2 : AppSpacing.sm + 2;
    final double cardWidth = width ?? (large ? 300 : 190);

    // Só no card grande: no miúdo ela roubaria a linha do título. E "Rolando
    // agora" num cartaz estreito não deixa espaço para os dois.
    final showCategory =
        large && event.categoria.isNotEmpty && (!happening || cardWidth >= 270);

    final art = Stack(
      fit: StackFit.expand,
      children: [
        _image(context),

        // Grão → scrim preto (legibilidade) → véu de cor (marca). O grão é o
        // que impede a foto de parecer um banner de stock e amarra o card à
        // textura do resto do app.
        const Grain(opacity: 0.06, density: 0.4),
        DecoratedBox(decoration: BoxDecoration(gradient: colors.photoScrim)),
        DecoratedBox(
          decoration: BoxDecoration(gradient: colors.photoTint(accent)),
        ),
      ],
    );

    return SizedBox(
      width: cardWidth,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _posterTextScale,
        child: AspectRatio(
          aspectRatio: posterAspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (torn)
                TornEdge(seed: _tornSeed, child: art)
              else
                // Moldura em `foreground` porque um `Border` de fundo ficaria
                // coberto na metade de dentro pela foto, que é filha e pinta
                // por cima — aqui ela é a última coisa desenhada e o traço
                // aparece inteiro.
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: _cornerRadius,
                    border: Border.all(color: frame, width: AppStroke.regular),
                  ),
                  child: ClipRRect(borderRadius: _cornerRadius, child: art),
                ),

              // Adesivo urgente e categoria dividem o topo. A linha é uma só
              // para que um nome de categoria comprido encolha, em vez de
              // passar por cima do adesivo.
              Positioned(
                top: padding,
                left: padding,
                right: padding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Só diz "agora" quando o horário sustenta. Âmbar é
                    // hoje; outro dia sai em papel, sem disputar atenção.
                    if (happening)
                      const StickerTag.live()
                    else
                      StickerTag(
                        label: event.dayLabel,
                        color: event.isToday ? null : Colors.white,
                      ),
                    const SizedBox(width: AppSpacing.sm),

                    Expanded(
                      child: showCategory
                          ? Align(
                              alignment: Alignment.topRight,
                              child: VibesterTag(
                                categoryLabel(event.categoria),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),

              // Detalhe **acima** do nome: ele fica numa linha fixa e o nome,
              // que pode ter duas, cresce sem empurrá-lo para fora.
              Positioned(
                left: padding,
                right: padding,
                bottom: torn ? padding + AppSpacing.md : padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.meta.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: large ? AppSpacing.xs + 2 : AppSpacing.xs),
                    FitText(
                      event.titulo,
                      fill: large,
                      maxLines: 2,
                      style: (large ? type.poster : type.headlineSmall)
                          .copyWith(color: Colors.white),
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

  // -------------------------------------------------------------------
  // Linha larga (wide)
  // -------------------------------------------------------------------

  Widget _buildWide(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final happening = event.isHappeningNow;
    final countdown = event.countdownLabel;

    final narrow = MediaQuery.sizeOf(context).width < 360;
    final photo = SizedBox.square(
      dimension: narrow ? _thumbSizeNarrow : _thumbSize,
      child: _image(context),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateBlock(event: event, showHour: dayShownAbove),
          SizedBox(width: dayShownAbove ? AppSpacing.md : AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FitText(
                  event.titulo,
                  maxLines: 2,
                  style: type.headlineSmall.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dayShownAbove
                      ? event.placeLabel
                      : event.metaLine(includeDay: false),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type.meta.copyWith(color: colors.textSecondary),
                ),
                if (happening) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const VibesterTag('Rolando', tone: TagTone.live),
                ] else if (countdown != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  // Em tela estreita com fonte grande ela encolhe: cortada,
                  // "Começa em…" não diz nada.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: VibesterTag(countdown, tone: TagTone.brand),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          if (torn)
            TornEdge(
              seed: _tornSeed,
              amplitude: 2.6,
              feather: 16,
              topRadius: AppRadius.sm,
              child: photo,
            )
          else
            // Miniatura com a mesma moldura de acento do cartaz — é o que
            // liga a linha de lista ao card do trilho como sendo o mesmo
            // objeto, visto de outro jeito.
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: _thumbCornerRadius,
                border: Border.all(
                  color: (happening ? colors.live : colors.ambar).withValues(
                    alpha: happening ? 1 : 0.55,
                  ),
                  width: AppStroke.hairline,
                ),
              ),
              child: ClipRRect(borderRadius: _thumbCornerRadius, child: photo),
            ),
        ],
      ),
    );
  }
}

/// Dia do rolê: o número grande e, embaixo, como as pessoas chamam esse dia
/// ("hoje", "amanhã", "quinta"). O olho desce a lista pelos números. O que é
/// hoje fica em `brasa`.
///
/// Com [showHour], a coluna traz a hora de início; em `brasa`, o que já
/// começou.
class _DateBlock extends StatelessWidget {
  final EventModel event;
  final bool showHour;

  const _DateBlock({required this.event, required this.showHour});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    // Largura da legenda mais longa ("amanhã", "segunda"). O número já é
    // grande: o aumento de fonte do sistema para antes de a coluna espremer o
    // nome do rolê.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Builder(
        builder: (context) => SizedBox(
          width: MediaQuery.textScalerOf(context).scale(56),
          child: showHour
              ? FitText(
                  event.timeLabel,
                  uppercase: false,
                  style: type.number.copyWith(
                    fontSize: 21,
                    color: event.isHappeningNow
                        ? colors.liveText
                        : colors.textPrimary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FitText(
                      event.dataDoEvento.day.toString().padLeft(2, '0'),
                      style: type.number.copyWith(
                        fontSize: 34,
                        height: 0.86,
                        color: event.isToday
                            ? colors.liveText
                            : colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      event.dayCaption,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: type.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
