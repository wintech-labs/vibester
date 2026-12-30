import 'package:flutter/material.dart';
import 'package:mobile/providers/notification/notification_provider.dart';
import 'package:mobile/providers/preferences/preferences_provider.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:mobile/providers/theme/theme_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/external_links.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/screen_header.dart';
import 'package:mobile/widgets/common/settings_row.dart';
import 'package:mobile/widgets/common/vibester_confirm.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:provider/provider.dart';

/// Configurações.
///
/// A versão anterior desenhava cada grupo como um cartão arredondado de altura
/// fixa (`height: Platform.isIOS ? 190 : 150`) com divisórias internas — o que
/// quebra assim que o texto de um item quebra em duas linhas — e apresentava
/// como iguais tanto os itens que funcionavam quanto os oito que tinham
/// `onTap: () {}`. Aqui os grupos são apenas rótulos apagados sobre linhas
/// separadas por fio, a altura vem do conteúdo, e **o que ainda não existe não
/// aparece**: nada de item "em breve" prometendo um destino que não abre.
///
/// Fora desta versão: "Ghost vibe" (switch só local, sem backend) e "Vibester
/// Club" (assinatura por checkout externo, fora das regras de compra da App
/// Store). O `PaymentService` continua no código para quando voltar.
///
/// PREFERÊNCIAS: grupo entre Aparência e Ajuda e privacidade, com dois
/// interruptores ligados de fábrica — "Deslizar para trocar de aba" e "Barras
/// flutuantes". Quem respeita cada um está listado no `PreferencesProvider`.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _confirmarLogout() async {
    final confirmar = await showVibesterConfirm(
      context,
      title: 'Sair da conta?',
      message: 'Você vai precisar entrar de novo pra usar o app.',
      confirmLabel: 'Sair',
    );

    if (!confirmar || !mounted) return;

    final notificationProvider = context.read<NotificationProvider>();
    final blockProvider = context.read<BlockProvider>();
    await context.read<UserProvider>().logout();
    notificationProvider.clear();
    blockProvider.clear();

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.initialScreen,
      (_) => false,
    );
  }

  Future<void> _setFavoritesShown(bool shown) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await context.read<UserProvider>().setFavoritesHidden(!shown);
    if (saved || !mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Não deu pra salvar. Tenta de novo.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final favoritesHidden = context.select<UserProvider, bool?>(
      (p) => p.user?.favoritesHidden,
    );
    final themeProvider = context.watch<ThemeProvider>();
    final preferences = context.watch<PreferencesProvider>();

    return Scaffold(
      backgroundColor: colors.noturno,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.huge),
          children: [
            const ScreenHeader(title: 'Ajustes'),

            const SettingsGroupLabel('Conta'),
            SettingsRow(
              icon: Icons.person_outline_rounded,
              label: 'Informações pessoais',
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.personalInformationSettings,
              ),
            ),
            SettingsRow(
              icon: Icons.block_rounded,
              label: 'Contas bloqueadas',
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.blockedAccounts),
            ),
            // Só com o valor do servidor em mãos: um palpite aqui diria que os
            // favoritos estão escondidos sem estarem.
            if (favoritesHidden != null)
              _SwitchRow(
                icon: Icons.storefront_outlined,
                label: 'Mostrar meus lugares favoritos no perfil',
                value: !favoritesHidden,
                onChanged: _setFavoritesShown,
              ),

            const SettingsGroupLabel('Aparência'),
            _SwitchRow(
              icon: themeProvider.isDarkMode
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
              label: themeProvider.isDarkMode ? 'Modo escuro' : 'Modo claro',
              value: themeProvider.isDarkMode,
              onChanged: (_) => themeProvider.toggleTheme(),
            ),

            // PREFERÊNCIAS: mesma anatomia da linha do tema, mas o texto é
            // fixo — o interruptor sozinho diz se está ligado ou não.
            const SettingsGroupLabel('Preferências'),
            _SwitchRow(
              icon: Icons.swipe_outlined,
              label: 'Deslizar para trocar de aba',
              value: preferences.swipeBetweenTabs,
              onChanged: preferences.setSwipeBetweenTabs,
            ),
            _SwitchRow(
              icon: Icons.call_to_action_outlined,
              label: 'Barras flutuantes',
              value: preferences.floatingBars,
              onChanged: preferences.setFloatingBars,
            ),

            const SettingsGroupLabel('Ajuda e privacidade'),
            SettingsRow(
              icon: Icons.mail_outline_rounded,
              label: 'Ajuda e contato',
              description: ExternalLinks.contactEmail,
              onTap: () => ExternalLinks.openContact(context),
            ),
            SettingsRow(
              icon: Icons.description_outlined,
              label: 'Termos de Uso',
              onTap: () => ExternalLinks.open(context, ExternalLinks.terms),
            ),
            SettingsRow(
              icon: Icons.privacy_tip_outlined,
              label: 'Política de Privacidade',
              onTap: () => ExternalLinks.open(context, ExternalLinks.privacy),
            ),

            const SizedBox(height: AppSpacing.xxl),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
              ),
              child: VibesterButton(
                label: 'Sair da conta',
                icon: Icons.logout_rounded,
                variant: VibesterButtonVariant.outline,
                onPressed: _confirmarLogout,
              ),
            ),

            const SizedBox(height: AppSpacing.md),
            Center(
              child: VibesterPressable(
                borderRadius: AppRadius.pillAll,
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.deleteAccount),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    'Excluir conta',
                    style: context.typography.titleSmall.copyWith(
                      color: colors.textSecondary,
                      decoration: TextDecoration.underline,
                      decorationColor: colors.textSecondary,
                    ),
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

/// PREFERÊNCIAS: linha de ajuste com interruptor, na mesma altura das demais.
///
/// O `Switch` ocupa 48px de altura por causa do alvo de toque e, dentro do
/// `trailing`, esticaria a linha. Ele fica por cima dela, centralizado, e o
/// `trailing` só reserva a largura para o texto não passar por baixo. Âmbar
/// ligado, superfície desligado.
class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Largura do `Switch` do Material.
  static const double _switchWidth = 60;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      children: [
        SettingsRow(
          icon: icon,
          label: label,
          trailing: const SizedBox(width: _switchWidth),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: AppSpacing.screen,
          child: Center(
            child: Switch(
              value: value,
              activeThumbColor: colors.onAmbar,
              activeTrackColor: colors.ambar,
              inactiveTrackColor: colors.surface,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
