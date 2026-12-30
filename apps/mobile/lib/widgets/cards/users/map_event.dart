import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bloco de localização com atalho para o app de mapas.
///
/// A arte é estática (`assets/img/map_fundo.png`) — não há mapa interativo
/// aqui, e fingir que há seria pior do que assumir. A ação fica num botão
/// logo abaixo; tocar na arte faz o mesmo.
class MapEvent extends StatelessWidget {
  final String endereco;

  const MapEvent({super.key, required this.endereco});

  Future<void> _abrirMaps(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query='
      '${Uri.encodeComponent(endereco)}',
    );

    final aberto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aberto && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o mapa')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        // O leitor de tela encontra a ação uma vez só, no botão.
        ExcludeSemantics(
          child: VibesterPressable(
            onTap: () => _abrirMaps(context),
            borderRadius: AppRadius.mdAll,
            child: ClipRRect(
              borderRadius: AppRadius.mdAll,
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/img/map_fundo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          ColoredBox(color: colors.surface),
                    ),
                    const Grain(opacity: 0.08, density: 0.6),
                    // A arte é clara: o véu baixa o brilho dela no escuro.
                    ColoredBox(color: colors.scrim.withValues(alpha: 0.28)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        VibesterButton(
          label: 'Abrir no mapa',
          icon: Icons.near_me_outlined,
          variant: VibesterButtonVariant.outline,
          compact: true,
          onPressed: () => _abrirMaps(context),
        ),
      ],
    );
  }
}
