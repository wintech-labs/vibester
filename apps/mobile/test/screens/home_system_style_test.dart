import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/theme/app_colors.dart';

import '../helpers/pump_app.dart';

/// O relógio do celular e a área de navegação do Android são do sistema, mas
/// quem diz a cor é a tela que está aberta. A abertura do app é sempre escura:
/// a Home precisa trocar o estilo ao entrar.
void main() {
  setUpAll(setUpTestEnvironment);

  for (final (mode, colors, icons) in [
    (ThemeMode.light, AppColors.light, Brightness.dark),
    (ThemeMode.dark, AppColors.dark, Brightness.light),
  ]) {
    testWidgets('a Home acerta as barras do sistema (${mode.name})', (
      tester,
    ) async {
      SystemChrome.setSystemUIOverlayStyle(
        mode == ThemeMode.light
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      );
      await pumpScreen(tester, const HomeScreen(), themeMode: mode);

      final style = SystemChrome.latestStyle!;
      expect(style.statusBarIconBrightness, icons);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.systemNavigationBarColor, colors.background);
    });
  }
}
