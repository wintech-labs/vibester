import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/providers/preferences/preferences_provider.dart';
import 'package:mobile/screens/settings/settings_screen.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/service/preferences/preferences_service.dart';

import '../helpers/pump_app.dart';

/// PREFERÊNCIAS: a seção nova dos Ajustes.
void main() {
  setUpAll(setUpTestEnvironment);

  /// O interruptor da linha com este rótulo.
  Finder interruptorDe(String rotulo) => find.descendant(
    // O interruptor é irmão da linha, por cima dela.
    of: find
        .ancestor(of: find.text(rotulo), matching: find.byType(Stack))
        .first,
    matching: find.byType(Switch),
  );

  bool ligado(WidgetTester tester, String rotulo) =>
      tester.widget<Switch>(interruptorDe(rotulo)).value;

  Future<void> abrirAjustes(
    WidgetTester tester, {
    PreferencesProvider? preferences,
  }) => pumpScreen(
    tester,
    const SettingsScreen(),
    size: const Size(390, 1600),
    user: fakeUser(),
    preferences: preferences,
  );

  testWidgets('fica entre Aparência e Ajuda e privacidade', (tester) async {
    await abrirAjustes(tester);

    final aparencia = tester.getTopLeft(find.text('Aparência')).dy;
    final preferencias = tester.getTopLeft(find.text('Preferências')).dy;
    final ajuda = tester.getTopLeft(find.text('Ajuda e privacidade')).dy;

    expect(preferencias, greaterThan(aparencia));
    expect(preferencias, lessThan(ajuda));
  });

  testWidgets('os dois interruptores vêm ligados de fábrica', (tester) async {
    await abrirAjustes(tester);

    expect(ligado(tester, 'Deslizar para trocar de aba'), isTrue);
    expect(ligado(tester, 'Esconder barras ao rolar'), isTrue);
  });

  testWidgets('tocar desliga, e o texto da linha não muda com o estado', (
    tester,
  ) async {
    final preferences = PreferencesProvider();
    await abrirAjustes(tester, preferences: preferences);

    await tester.tap(interruptorDe('Deslizar para trocar de aba'));
    await tester.pumpAndSettle();

    expect(ligado(tester, 'Deslizar para trocar de aba'), isFalse);
    expect(preferences.swipeBetweenTabs, isFalse);
    expect(ligado(tester, 'Esconder barras ao rolar'), isTrue);

    // Diferente da linha do tema, o rótulo é fixo.
    expect(find.text('Deslizar para trocar de aba'), findsOneWidget);

    // E a escolha foi gravada para o próximo boot.
    final reloaded = await PreferencesService.load();
    expect(reloaded.swipeBetweenTabs, isFalse);
  });

  testWidgets('favoritos no perfil: some sem saber, e volta atrás sem rede', (
    tester,
  ) async {
    const rotulo = 'Mostrar meus lugares salvos no perfil';
    await abrirAjustes(tester);
    expect(find.text(rotulo), findsNothing);

    final api = InterceptorsWrapper(
      onRequest: (options, handler) =>
          handler.reject(DioException(requestOptions: options)),
    );
    ApiClient.dio.interceptors.insert(0, api);
    addTearDown(() => ApiClient.dio.interceptors.remove(api));

    await pumpScreen(
      tester,
      SettingsScreen(key: UniqueKey()),
      size: const Size(390, 1600),
      user: fakeUser()..favoritesHidden = false,
    );
    expect(ligado(tester, rotulo), isTrue);

    await tester.tap(interruptorDe(rotulo));
    await tester.pumpAndSettle();
    expect(ligado(tester, rotulo), isTrue);
    expect(find.text('Não deu pra salvar. Tenta de novo.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('abre mostrando o que estava salvo', (tester) async {
    await abrirAjustes(
      tester,
      preferences: PreferencesProvider(
        const AppPreferences(swipeBetweenTabs: true, floatingBars: false),
      ),
    );

    expect(ligado(tester, 'Deslizar para trocar de aba'), isTrue);
    expect(ligado(tester, 'Esconder barras ao rolar'), isFalse);
  });
}
