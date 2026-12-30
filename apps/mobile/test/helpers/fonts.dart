import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mobile/theme/app_typography.dart';

/// Carrega as fontes de verdade do app.
///
/// A fonte padrão de teste desenha todo caractere como um quadrado do tamanho
/// do corpo: serve para saber se algo aparece, não para saber se cabe. Use em
/// teste que mede largura — `FitText` depende do eixo `wdth` da Anybody, que a
/// fonte de teste não tem.
Future<void> loadAppFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File('assets/fonts/$path').readAsBytes());

  await (FontLoader(
    AppTypography.displayFamily,
  )..addFont(read('Anybody/Anybody-Variable.ttf'))).load();

  final sans = FontLoader(AppTypography.sansFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    sans.addFont(read('Inter/Inter-$weight.ttf'));
  }
  await sans.load();
}
