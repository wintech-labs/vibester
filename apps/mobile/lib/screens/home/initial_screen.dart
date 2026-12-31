import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/external_links.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/legal_link.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/motion/word_reveal_text.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';

/// Capa do produto — a primeira tela de quem ainda não tem conta.
///
/// É um cartaz: a pista impressa em retícula de tinta quente, que some em
/// degradê na noite, a frase por cima do fim da foto e as duas ações no
/// rodapé, na zona do polegar.
///
/// O tema é o do papel, não o do aparelho (mesma regra do onboarding, ver
/// `PosterSheet`): a foto é impressa sobre a noite, então a tela é escura
/// também no tema claro.
///
/// A foto vai até o pé da frase, seja qual for a altura da tela, e o conteúdo
/// rola quando não cabe.
class InitialScreen extends StatelessWidget {
  static const _logo = 'assets/img/logo/tipografia.png';

  /// Corpo da frase. O `FitText` estreita a letra até ela caber na linha.
  static const _titleSize = 88.0;

  const InitialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.dark.appBarTheme.systemOverlayStyle!,
      child: Theme(
        data: AppTheme.dark,
        // O contexto daqui para baixo já lê as cores do papel escuro.
        child: Builder(builder: _buildSheet),
      ),
    );
  }

  Widget _buildSheet(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.noturno,
      body: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                // IntrinsicHeight dá altura definida à Column dentro do
                // scroll, que é o que permite usar Expanded aqui: sem ele, o
                // flex recebe restrição infinita e estoura.
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _buildPoster(context)),
                      _buildActions(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: Grain(opacity: 0.04, density: 0.4)),
          ),
        ],
      ),
    );
  }

  /// Foto, logotipo e frase.
  Widget _buildPoster(BuildContext context) {
    final colors = context.colors;
    final title = context.typography.displayHuge.copyWith(
      fontSize: _titleSize,
      color: colors.textPrimary,
    );
    final top = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: Image.asset(
              OnboardingPrints.entrance,
              fit: BoxFit.cover,
              // O degradê está no pé da imagem: se faltar altura, corta o alto.
              alignment: Alignment.bottomCenter,
            ),
          ),
        ),
        // Véu para o relógio e o logotipo não disputarem com o laser.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top + 96,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.55, 1],
                colors: [
                  colors.scrim.withValues(alpha: 0.65),
                  colors.scrim.withValues(alpha: 0.4),
                  colors.scrim.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screen,
            top + AppSpacing.lg,
            AppSpacing.screen,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Todo em branco: o "VIBE" laranja some em cima da foto laranja.
              Image.asset(
                _logo,
                height: 28,
                color: colors.textPrimary,
                semanticLabel: 'Vibester',
              ),
              const SizedBox(height: AppSpacing.huge),
              const Spacer(),
              Semantics(
                header: true,
                label: 'A noite é logo ali',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitText('A noite é', fill: true, style: title),
                    WordRevealText(
                      text: 'logo ali',
                      style: title.copyWith(color: colors.accentText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Apoio, as duas ações e a nota legal, sempre sobre o fundo liso.
  Widget _buildActions(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Descobre o que tá rolando agora nos bares e baladas perto de você.',
            style: type.bodyLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xl),
          VibesterButton(
            label: 'Começar agora',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
          ),
          const SizedBox(height: AppSpacing.md),
          VibesterButton(
            label: 'Já tenho conta',
            variant: VibesterButtonVariant.outline,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text.rich(
            textAlign: TextAlign.center,
            TextSpan(
              style: type.bodySmall.copyWith(color: colors.textSecondary),
              children: [
                const TextSpan(text: 'Ao continuar você aceita os '),
                LegalLink.span(
                  context,
                  label: 'Termos de Uso',
                  uri: ExternalLinks.terms,
                  style: type.bodySmall,
                ),
                const TextSpan(text: ' e a '),
                LegalLink.span(
                  context,
                  label: 'Política de Privacidade',
                  uri: ExternalLinks.privacy,
                  style: type.bodySmall,
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
