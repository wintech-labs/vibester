import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/providers/preferences/preferences_provider.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/service/preferences/preferences_service.dart';
import 'package:mobile/widgets/navigation/navbar_icons.dart';
import 'package:mobile/widgets/navigation/vibester_navbar.dart';

import '../helpers/pump_app.dart';

/// ARRASTE: troca de destino arrastando a tela para os lados.
///
/// A navbar recebe da casca o destino atual, então ela é o jeito mais direto
/// de saber onde a casca está. A página à vista é conferida junto: as duas
/// precisam trocar no mesmo gesto.
void main() {
  setUpAll(setUpTestEnvironment);

  /// Depois de trocar de destino, a tela nova nasce e dispara as buscas dela.
  /// Sem servidor no teste, as chamadas só terminam no timeout do Dio — mesmo
  /// motivo dos pumps longos do `pumpScreen`.
  Future<void> esperarDestinoNovo(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(seconds: 11));
  }

  void esperaEstarEm(WidgetTester tester, String destino) {
    final navbar = tester.widget<VibesterNavbar>(find.byType(VibesterNavbar));
    expect(navbar.destinations[navbar.currentIndex].label, destino);

    final pagina = tester
        .widget<PageView>(find.byType(PageView).first)
        .controller!
        .page;
    expect(pagina, navbar.currentIndex);
  }

  testWidgets('arrastar para a esquerda leva do FEED à BUSCA', (tester) async {
    await pumpScreen(tester, const HomeScreen());

    esperaEstarEm(tester, 'Feed');

    await tester.fling(
      find.byType(PageView).first,
      const Offset(-300, 0),
      1000,
    );
    await esperarDestinoNovo(tester);

    esperaEstarEm(tester, 'Busca');
  });

  testWidgets('arrastar de volta para a direita retorna ao FEED', (
    tester,
  ) async {
    await pumpScreen(tester, const HomeScreen());

    await tester.fling(
      find.byType(PageView).first,
      const Offset(-300, 0),
      1000,
    );
    await esperarDestinoNovo(tester);

    await tester.fling(
      find.byType(PageView).first,
      const Offset(300, 0),
      1000,
    );
    await esperarDestinoNovo(tester);

    esperaEstarEm(tester, 'Feed');
  });

  testWidgets('arraste curto que não passa da metade não troca de destino', (
    tester,
  ) async {
    await pumpScreen(tester, const HomeScreen());

    // Devagar e curto: a página volta para onde estava ao soltar.
    await tester.timedDrag(
      find.byType(PageView).first,
      const Offset(-60, 0),
      const Duration(milliseconds: 600),
    );
    await esperarDestinoNovo(tester);

    esperaEstarEm(tester, 'Feed');
  });

  // PREFERÊNCIA DE ARRASTE: "Deslizar para trocar de aba" nos Ajustes.
  group('com o arraste desligado nos Ajustes', () {
    PreferencesProvider desligado() => PreferencesProvider(
      const AppPreferences(swipeBetweenTabs: false),
    );

    testWidgets('arrastar não troca de destino', (tester) async {
      await pumpScreen(tester, const HomeScreen(), preferences: desligado());

      await tester.fling(
        find.byType(PageView).first,
        const Offset(-300, 0),
        1000,
      );
      await esperarDestinoNovo(tester);

      esperaEstarEm(tester, 'Feed');
    });

    testWidgets('o toque na navbar continua trocando de destino', (
      tester,
    ) async {
      await pumpScreen(tester, const HomeScreen(), preferences: desligado());

      await tester.tap(find.byIcon(NavbarIcons.search));
      await esperarDestinoNovo(tester);

      esperaEstarEm(tester, 'Busca');
    });

    testWidgets('mudar a preferência vale na hora, sem reabrir o app', (
      tester,
    ) async {
      final preferences = PreferencesProvider();
      await pumpScreen(tester, const HomeScreen(), preferences: preferences);

      await preferences.setSwipeBetweenTabs(false);
      await tester.pump();

      await tester.fling(
        find.byType(PageView).first,
        const Offset(-300, 0),
        1000,
      );
      await esperarDestinoNovo(tester);

      esperaEstarEm(tester, 'Feed');
    });
  });
}