import 'package:flutter/material.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/screen_header.dart';
import 'package:mobile/widgets/common/vibester_chip.dart';
import 'package:mobile/widgets/graffiti/grain.dart';

/// Seus interesses.
///
/// Edição avulsa, aberta pelas configurações: salva em [InterestsStorage] e
/// volta. No cadastro a mesma escolha é feita dentro do onboarding
/// (`TastePoster`).
class UserInterestsScreen extends StatefulWidget {
  const UserInterestsScreen({super.key});

  @override
  State<UserInterestsScreen> createState() => _UserInterestsScreenState();
}

class _UserInterestsScreenState extends State<UserInterestsScreen> {
  /// Seleção em edição, por id.
  ///
  /// Cópia local de propósito: `defaultInterests` é uma lista global e mutável
  /// que alimenta a régua de categorias da Home. Alternando os chips nela
  /// direto, sair sem confirmar já teria mudado a Home de quem não salvou
  /// nada — e só voltaria ao normal no próximo boot, quando o
  /// `InterestsStorage.restore` reaplicasse o disco por cima.
  late final Set<String> _selecionados = {
    for (final interest in defaultInterests)
      if (interest.selected) interest.id,
  };

  Future<void> _continuar() async {
    // Só aqui a escolha sai da tela: aplica na lista global e persiste.
    for (final interest in defaultInterests) {
      interest.selected = _selecionados.contains(interest.id);
    }
    await InterestsStorage.save(defaultInterests);
    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selecionados = _selecionados.length;

    return Scaffold(
      backgroundColor: colors.noturno,
      body: Stack(
        children: [
          const Positioned.fill(child: Grain(opacity: 0.04, density: 0.4)),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ScreenHeader(title: 'O que você\ncurte?'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final interest in defaultInterests)
                          VibesterChip(
                            label: interest.label,
                            emoji: interest.emoji,
                            selected: _selecionados.contains(interest.id),
                            onTap: () => setState(() {
                              if (!_selecionados.remove(interest.id)) {
                                _selecionados.add(interest.id);
                              }
                            }),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (selecionados) {
                          0 => 'Pode escolher depois',
                          1 => '1 selecionado',
                          _ => '$selecionados selecionados',
                        },
                        style: context.typography.meta.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      VibesterButton(label: 'Salvar', onPressed: _continuar),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
