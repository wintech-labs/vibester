import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/theme/app_colors.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/theme/app_typography.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/cards/event/event_poster_card.dart';
import 'package:mobile/widgets/cards/place/place_tile.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_chip.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:mobile/widgets/common/vibester_tag.dart';
import 'package:mobile/widgets/indicators/movement_indicator.dart';
import 'package:mobile/widgets/media/profile_photo_viewer.dart';
import 'package:mobile/widgets/motion/double_tap_like.dart';
import 'package:mobile/widgets/motion/like_heart.dart';
import 'package:mobile/widgets/navigation/navbar_center_action.dart';
import 'package:mobile/widgets/navigation/navbar_icons.dart';
import 'package:mobile/widgets/navigation/navbar_item.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';
import 'package:mobile/widgets/navigation/vibester_navbar.dart';

import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

void main() {
  // Com as fontes reais: na fonte de teste todo peso tem a mesma largura e o
  // `FitText` não tem letra para estreitar.
  setUpAll(() async {
    await setUpTestEnvironment();
    await loadAppFonts();
  });

  EventModel evento({
    DateTime? inicio,
    DateTime? fim,
    String titulo = 'Festival Subsolo',
  }) => EventModel(
    id: 'evt-1',
    dataDoEvento: inicio ?? DateTime.now().add(const Duration(hours: 5)),
    dataFimEvento: fim,
    titulo: titulo,
    categoria: 'Balada',
    localizacao: 'Maringá',
    informacoes: '',
    artistas: 'DJ Fulana',
  );

  final lugar = PlaceModel(
    id: 'place-1',
    nome: 'Bar do Zé',
    nivelMovimento: 5,
    categoria: 'Bar',
    avaliacao: 4.6,
    nivelPrecoMedio: 'medio',
    bio: '',
    endereco: 'Rua das Flores, 100',
    distribuicao: const [],
    qtdAvaliacoes: 73,
    distancia: 850,
  );

  group('EventPosterCard', () {
    for (final variante in EventCardVariant.values) {
      testWidgets('variante ${variante.name} renderiza sem estourar', (
        tester,
      ) async {
        await pumpComponent(
          tester,
          EventPosterCard(event: evento(), variant: variante, hero: false),
          size: TestScreens.small,
        );

        // O texto fica em caixa normal: a maiúscula é da tipografia, e o
        // leitor de tela não soletra o nome.
        expect(find.text('Festival Subsolo'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('variante wide não estoura dentro de coluna com altura livre '
        '(caso real: seção "Essa semana" da Home, dentro de um sliver)', (
      tester,
    ) async {
      // Diferente de `pumpComponent` (que centraliza o card com altura
      // limitada pelo Scaffold), aqui o card fica dentro de um
      // `SingleChildScrollView` > `Column` — o mesmo tipo de altura
      // irrestrita que um `SliverToBoxAdapter` passa adiante. É esse
      // contexto que expunha o `BoxConstraints` infinito em `_DateBlock`.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  EventPosterCard(
                    event: evento(),
                    variant: EventCardVariant.wide,
                    hero: false,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('marca "Rolando agora" só quando o horário sustenta', (
      tester,
    ) async {
      final agora = DateTime.now();

      await pumpComponent(
        tester,
        EventPosterCard(
          event: evento(
            inicio: agora.subtract(const Duration(hours: 1)),
            fim: agora.add(const Duration(hours: 2)),
          ),
          hero: false,
        ),
      );
      expect(find.text('Rolando agora'), findsOneWidget);
    });

    testWidgets('evento futuro não recebe selo de urgência', (tester) async {
      await pumpComponent(
        tester,
        EventPosterCard(
          event: evento(inicio: DateTime.now().add(const Duration(days: 3))),
          hero: false,
        ),
      );
      expect(find.text('Rolando agora'), findsNothing);
      expect(find.text('Hoje'), findsNothing);
    });

    testWidgets(
      'no trilho, o cartaz é um retângulo deitado que cabe junto com o '
      'cabeçalho da seção e deixa o próximo espiar',
      (tester) async {
        await pumpComponent(
          tester,
          Builder(
            builder: (context) => EventPosterCard(
              event: evento(),
              width: EventPosterCard.railWidth(context),
              hero: false,
            ),
          ),
        );

        final card = tester.getSize(find.byType(EventPosterCard));

        expect(card.width, greaterThan(card.height));
        expect(
          card.width / card.height,
          closeTo(EventPosterCard.posterAspect, 0.01),
        );
        // O card antigo (retrato 3:4 a 76% da largura) passava de 450pt de
        // altura numa tela de 844 — sozinho ele já empurrava o cabeçalho da
        // seção pra fora do campo de visão.
        expect(card.height, lessThan(TestScreens.medium.height * 0.3));
        // Sobra faixa à direita: é o próximo cartaz aparecendo que diz que o
        // trilho anda pro lado.
        expect(
          card.width + AppSpacing.screen,
          lessThan(TestScreens.medium.width - 40),
        );
      },
    );

    testWidgets('a moldura acompanha a urgência do evento', (tester) async {
      final agora = DateTime.now();

      Iterable<Color> moldurasDe(WidgetTester tester) => tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.border?.top.color)
          .nonNulls;

      await pumpComponent(
        tester,
        EventPosterCard(
          event: evento(
            inicio: agora.subtract(const Duration(minutes: 30)),
            fim: agora.add(const Duration(hours: 2)),
          ),
          hero: false,
        ),
      );
      expect(moldurasDe(tester), contains(AppColors.dark.brasa));

      await pumpComponent(
        tester,
        EventPosterCard(
          event: evento(inicio: agora.add(const Duration(days: 3))),
          hero: false,
        ),
      );
      // Fora da urgência a moldura continua colorida, em âmbar de meia força.
      expect(
        moldurasDe(tester),
        contains(AppColors.dark.ambar.withValues(alpha: 0.55)),
      );
    });

    testWidgets('com selo de urgência, a legenda fica com hora e local', (
      tester,
    ) async {
      final agora = DateTime.now();
      final rolando = evento(
        inicio: agora.subtract(const Duration(minutes: 30)),
        fim: agora.add(const Duration(hours: 2)),
      );

      await pumpComponent(tester, EventPosterCard(event: rolando, hero: false));

      // Quem diz "é agora" é o selo, não a legenda.
      expect(find.text('Rolando agora'), findsOneWidget);
      expect(find.text('${rolando.timeLabel} · Maringá'), findsOneWidget);
      expect(find.textContaining('Hoje'), findsNothing);
    });

    testWidgets('o dia do cartaz é adesivo e nunca entra na legenda', (
      tester,
    ) async {
      final futuro = evento(
        inicio: DateTime.now().add(const Duration(days: 3)),
      );

      await pumpComponent(tester, EventPosterCard(event: futuro, hero: false));

      expect(find.text('${futuro.timeLabel} · Maringá'), findsOneWidget);
      expect(find.text(futuro.dayLabel), findsOneWidget);
    });

    testWidgets('título longo trunca em vez de estourar', (tester) async {
      await pumpComponent(
        tester,
        EventPosterCard(
          event: evento(
            titulo:
                'Festival de música eletrônica com quatro palcos, feira de '
                'discos e after até o sol raiar na zona norte da cidade',
          ),
          hero: false,
        ),
        size: TestScreens.small,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('PlaceTile', () {
    for (final variante in PlaceTileVariant.values) {
      testWidgets('variante ${variante.name} renderiza', (tester) async {
        await pumpComponent(
          tester,
          PlaceTile(place: lugar, variant: variante, hero: false),
          size: TestScreens.small,
        );

        expect(find.text('Bar do Zé'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('mostra a distância quando a API mandou', (tester) async {
      await pumpComponent(tester, PlaceTile(place: lugar, hero: false));
      expect(find.text('850 m'), findsOneWidget);
    });

    testWidgets('sem distância, não inventa "0 m"', (tester) async {
      final semGps = PlaceModel(
        id: 'p2',
        nome: 'Bar do Zé',
        nivelMovimento: 2,
        categoria: 'Bar',
        avaliacao: 0,
        nivelPrecoMedio: '',
        bio: '',
        endereco: '',
        distribuicao: const [],
        qtdAvaliacoes: 0,
      );

      await pumpComponent(tester, PlaceTile(place: semGps, hero: false));

      expect(find.text('0 m'), findsNothing);
      // Nota 0 também não vira estrela: dado ausente não é dado ruim.
      expect(find.byIcon(Icons.star_rounded), findsNothing);
    });
  });

  group('MovimentoIndicator', () {
    testWidgets('comunica o nível por texto, não só por cor', (tester) async {
      await pumpComponent(tester, const MovimentoIndicator(nivel: 5));
      expect(find.text('Lotado'), findsOneWidget);

      await pumpComponent(tester, const MovimentoIndicator(nivel: 2));
      expect(find.text('Tranquilo'), findsOneWidget);
    });

    test('sem leitura de movimento, diz que não há dado', () {
      expect(MovimentoIndicator.labelFor(0), 'Sem medição agora');
    });
  });

  group('VibesterButton', () {
    testWidgets('dispara o toque quando habilitado', (tester) async {
      var toques = 0;
      await pumpComponent(
        tester,
        VibesterButton(label: 'Vou nessa', onPressed: () => toques++),
        width: 280,
      );

      await tester.tap(find.text('Vou nessa'));
      await tester.pump();

      expect(toques, 1);
    });

    testWidgets('não dispara quando onPressed é nulo', (tester) async {
      await pumpComponent(
        tester,
        const VibesterButton(label: 'Publicar', onPressed: null),
        width: 280,
      );

      await tester.tap(find.text('Publicar'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('em loading mostra indicador e ignora toque', (tester) async {
      var toques = 0;
      await pumpComponent(
        tester,
        VibesterButton(
          label: 'Entrar',
          state: VibesterButtonState.loading,
          onPressed: () => toques++,
        ),
        width: 280,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(VibesterButton));
      await tester.pump();
      expect(toques, 0);
    });

    testWidgets('em sucesso troca o rótulo e mostra o check', (tester) async {
      await pumpComponent(
        tester,
        VibesterButton(
          label: 'Seguir',
          successLabel: 'Seguindo',
          state: VibesterButtonState.success,
          onPressed: () {},
        ),
        width: 280,
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Seguindo'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('tem alvo de toque de pelo menos 44px', (tester) async {
      await pumpComponent(
        tester,
        VibesterButton(label: 'Ok', onPressed: () {}, compact: true),
        width: 280,
      );

      final altura = tester.getSize(find.byType(VibesterButton)).height;
      expect(altura, greaterThanOrEqualTo(44));
    });
  });

  group('VibesterChip', () {
    testWidgets('alterna seleção e mantém alvo de 44px', (tester) async {
      var selecionado = false;

      await pumpComponent(
        tester,
        StatefulBuilder(
          builder: (context, setState) => VibesterChip(
            label: 'Bares',
            emoji: '🍺',
            selected: selecionado,
            onTap: () => setState(() => selecionado = !selecionado),
          ),
        ),
      );

      expect(tester.getSize(find.byType(VibesterChip)).height, 44);

      await tester.tap(find.text('Bares'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(selecionado, isTrue);
    });

    testWidgets('o rótulo é escrito em Anybody, pelo FitText', (tester) async {
      await pumpComponent(
        tester,
        const VibesterChip(label: 'Bares', emoji: '🍺', count: 12),
      );

      final rotulo = tester.widget<Text>(find.text('Bares'));
      expect(rotulo, isA<FitText>());
      expect(rotulo.style?.fontFamily, AppTypography.displayFamily);

      // O contador é detalhe e continua na fonte de leitura.
      final contador = tester.widget<Text>(find.text('12'));
      expect(contador.style?.fontFamily, AppTypography.sansFamily);
    });

    testWidgets('selecionar não muda a largura', (tester) async {
      Future<double> largura({required bool selected}) async {
        await pumpComponent(
          tester,
          VibesterChip(
            label: 'Restaurantes',
            emoji: '🍽️',
            count: 12,
            selected: selected,
          ),
        );
        return tester.getSize(find.byType(VibesterChip)).width;
      }

      final solto = await largura(selected: false);
      expect(await largura(selected: true), solto);
    });

    testWidgets('com a fonte do sistema grande, o rótulo estreita para caber no '
        'Wrap', (
      tester,
    ) async {
      final linha = TestScreens.small.width - AppSpacing.screen * 2;
      await pumpComponent(
        tester,
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Wrap(
            children: [
              VibesterChip(label: 'Restaurantes', emoji: '🍽️', selected: true),
            ],
          ),
        ),
        width: linha,
        size: TestScreens.small,
      );

      expect(tester.takeException(), isNull);

      final chip = tester.getSize(find.byType(VibesterChip)).width;
      final rotulo = tester.renderObject<RenderBox>(find.byType(FitText));
      final natural = rotulo.getMaxIntrinsicWidth(double.infinity);

      // No tamanho natural o chip passaria da linha; então o rótulo cedeu.
      expect(chip - rotulo.size.width + natural, greaterThan(linha));
      expect(rotulo.size.width, lessThan(natural));
      expect(chip, lessThanOrEqualTo(linha));

      // A mínima intrínseca é a palavra na letra mais estreita e no menor
      // corpo: só abaixo dela o `FitText` corta com reticências.
      expect(
        rotulo.size.width,
        greaterThan(rotulo.getMinIntrinsicWidth(double.infinity)),
      );
    });
  });

  group('VibesterTag', () {
    testWidgets('mostra o texto como veio, em caixa normal', (tester) async {
      await pumpComponent(tester, const VibesterTag('Perto de você'));
      expect(find.text('Perto de você'), findsOneWidget);
    });
  });

  group('VibesterState', () {
    testWidgets('vazio diz o que houve e o que fazer', (tester) async {
      var tentou = 0;

      await pumpComponent(
        tester,
        VibesterState(
          headline: 'Hoje tá quieto',
          message: 'Nenhum evento marcado pra hoje ainda.',
          actionLabel: 'Tentar de novo',
          onAction: () => tentou++,
        ),
      );

      // Manchete, mensagem explicando, ação disponível.
      expect(find.text('Hoje tá quieto'), findsOneWidget);
      expect(find.textContaining('Nenhum evento marcado'), findsOneWidget);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pump();
      expect(tentou, 1);
    });

    testWidgets('ilustração substitui o ícone', (tester) async {
      await pumpComponent(
        tester,
        const VibesterState(
          headline: 'Nada com esse nome',
          message: 'Tenta um termo mais curto.',
          icon: Icons.search_off_rounded,
          illustration: 'assets/img/mascote/lupa.png',
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.search_off_rounded), findsNothing);
    });

    testWidgets('erro traz a mensagem tratada, nunca a exceção crua', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const VibesterState.error(
          message: 'Os rolês não carregaram. Tenta de novo.',
        ),
      );

      expect(find.text('Deu erro'), findsOneWidget);
      expect(find.text('Os rolês não carregaram. Tenta de novo.'), findsOneWidget);
      expect(find.textContaining('DioException'), findsNothing);
      expect(find.textContaining('Exception:'), findsNothing);
    });
  });

  group('VibesterNavbar', () {
    const destinos = [
      NavbarDestination(
        icon: NavbarIcons.home,
        activeIcon: NavbarIcons.homeFill,
        label: 'Feed',
      ),
      NavbarDestination(
        icon: NavbarIcons.search,
        activeIcon: NavbarIcons.search,
        label: 'Busca',
      ),
      NavbarDestination(
        icon: NavbarIcons.flame,
        activeIcon: NavbarIcons.flameFill,
        label: 'Rolês',
      ),
      NavbarDestination(
        icon: NavbarIcons.user,
        activeIcon: NavbarIcons.userFill,
        label: 'Você',
      ),
    ];

    Future<void> pumpNavbar(
      WidgetTester tester, {
      int currentIndex = 0,
      List<NavbarDestination> destinations = destinos,
      ValueChanged<int>? onSelected,
      VoidCallback? onCreate,
      bool withCreate = true,
      int? badgeIndex,
      int badgeCount = 0,
      bool visible = true,
      ValueNotifier<double?>? dragPosition,
      Size size = TestScreens.small,
    }) => pumpComponent(
      tester,
      VibesterNavbar(
        destinations: destinations,
        currentIndex: currentIndex,
        onDestinationSelected: onSelected ?? (_) {},
        onCreate: withCreate ? (onCreate ?? () {}) : null,
        badgeIndex: badgeIndex,
        badgeCount: badgeCount,
        visible: visible,
        dragPosition: dragPosition,
      ),
      size: size,
    );

    testWidgets('só o destino atual aparece preenchido, e sem nomes', (
      tester,
    ) async {
      await pumpNavbar(tester);

      expect(find.byIcon(NavbarIcons.homeFill), findsOneWidget);
      expect(find.byIcon(NavbarIcons.home), findsNothing);
      expect(find.byIcon(NavbarIcons.flame), findsOneWidget);
      expect(find.byIcon(NavbarIcons.flameFill), findsNothing);
      expect(find.byType(Text), findsNothing);

      // A troca é animada: no fim, só um preenchido de novo.
      await pumpNavbar(tester, currentIndex: 2);

      expect(find.byIcon(NavbarIcons.home), findsOneWidget);
      expect(find.byIcon(NavbarIcons.homeFill), findsNothing);
      expect(find.byIcon(NavbarIcons.flameFill), findsOneWidget);
      expect(find.byIcon(NavbarIcons.flame), findsNothing);
    });

    testWidgets('arrastar a tela enche um ícone e esvazia o outro', (
      tester,
    ) async {
      final arraste = ValueNotifier<double?>(null);
      addTearDown(arraste.dispose);
      await pumpNavbar(tester, currentIndex: 2, dragPosition: arraste);

      double opacidade(IconData icon) {
        final achado = find.byIcon(icon);
        if (achado.evaluate().isEmpty) return 0;
        return tester.widget<Icon>(achado).color!.a;
      }

      // A três quartos do caminho entre Rolês (2) e Você (3).
      arraste.value = 2.75;
      await tester.pump();
      expect(opacidade(NavbarIcons.userFill), greaterThan(0.5));
      expect(opacidade(NavbarIcons.flameFill), inExclusiveRange(0, 0.3));

      // Desistiu e soltou: assenta de volta no destino atual.
      arraste.value = null;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(opacidade(NavbarIcons.flameFill), 1);
      expect(opacidade(NavbarIcons.userFill), 0);
    });

    testWidgets('com foto, ela entra no lugar do ícone', (tester) async {
      await pumpNavbar(
        tester,
        destinations: [
          ...destinos.take(3),
          const NavbarDestination(
            icon: NavbarIcons.user,
            activeIcon: NavbarIcons.userFill,
            label: 'Você',
            photo: 'assets/img/demo_4.jpg',
          ),
        ],
      );

      expect(find.byType(VibesterImage), findsOneWidget);
      expect(find.byIcon(NavbarIcons.user), findsNothing);
    });

    testWidgets('avisa qual destino foi tocado', (tester) async {
      int? selecionado;
      await pumpNavbar(tester, onSelected: (i) => selecionado = i);

      await tester.tap(find.byIcon(NavbarIcons.user));
      await tester.pump();
      expect(selecionado, 3);
    });

    testWidgets('o botão central chama a ação de publicar', (tester) async {
      var criou = 0;
      await pumpNavbar(tester, onCreate: () => criou++);

      // Busca pelo tipo e não pelo ícone: a ação é "publicar", e o desenho
      // do ícone pode mudar sem que o contrato mude.
      await tester.tap(find.byType(NavbarCenterAction));
      await tester.pump(const Duration(milliseconds: 300));
      expect(criou, 1);
    });

    testWidgets('o ponto de não lidas diz quantas são ao leitor de tela', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      String aviso() =>
          tester.getSemantics(find.bySemanticsLabel('Rolês')).value;

      await pumpNavbar(tester, badgeIndex: 2, badgeCount: 0);
      expect(aviso(), isEmpty);

      await pumpNavbar(tester, badgeIndex: 2, badgeCount: 1);
      expect(aviso(), '1 notificação não lida');

      await pumpNavbar(tester, badgeIndex: 2, badgeCount: 7);
      expect(aviso(), '7 notificações não lidas');

      // Só o destino indicado avisa.
      expect(
        tester.getSemantics(find.bySemanticsLabel('Feed')).value,
        isEmpty,
      );

      semantica.dispose();
    });

    testWidgets('renderiza nos três tamanhos de tela', (tester) async {
      for (final size in TestScreens.all.values) {
        await pumpNavbar(tester, currentIndex: 1, size: size);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('cada vaga tem alvo de toque de pelo menos 44px', (
      tester,
    ) async {
      await pumpNavbar(tester);

      final vagas = [
        for (var i = 0; i < destinos.length; i++)
          tester.getSize(find.byType(NavbarItem).at(i)),
        tester.getSize(find.byType(NavbarCenterAction)),
      ];

      // Vagas iguais: publicar fica exatamente no meio.
      expect(vagas.toSet(), hasLength(1));
      expect(vagas.first.width, greaterThanOrEqualTo(44));
      expect(vagas.first.height, greaterThanOrEqualTo(44));
    });

    testWidgets('publicar responde na vaga inteira, não só no desenho', (
      tester,
    ) async {
      var criou = 0;
      await pumpNavbar(tester, onCreate: () => criou++);

      final vaga = tester.getRect(find.byType(NavbarCenterAction));
      await tester.tapAt(vaga.topLeft + const Offset(2, 2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(criou, 1);
    });

    test('desce sobre a linha de gestos, mas não sobre três botões', () {
      expect(NavbarTokens.bottomSpace(0), 0);
      expect(NavbarTokens.bottomSpace(24), 16); // gestos no Android
      expect(NavbarTokens.bottomSpace(34), 26); // iPhone
      expect(NavbarTokens.bottomSpace(48), 48); // três botões
    });

    testWidgets('escondida, sai da tela e do leitor de tela', (tester) async {
      final semantica = tester.ensureSemantics();
      await pumpNavbar(tester);
      final altura = tester.getSize(find.byType(VibesterNavbar)).height;
      final aVista = tester.getTopLeft(find.byType(NavbarItem).first).dy;

      await pumpNavbar(tester, visible: false);
      expect(
        tester.getTopLeft(find.byType(NavbarItem).first).dy,
        aVista + altura,
      );
      expect(find.semantics.byLabel('Feed'), findsNothing);

      await pumpNavbar(tester);
      expect(tester.getTopLeft(find.byType(NavbarItem).first).dy, aVista);
      expect(find.semantics.byLabel('Feed'), findsOne);

      semantica.dispose();
    });

    testWidgets('sem publicar, a barra é só a fileira de destinos', (
      tester,
    ) async {
      await pumpNavbar(tester, withCreate: false);

      expect(find.byType(NavbarCenterAction), findsNothing);
      expect(find.byType(NavbarItem), findsNWidgets(destinos.length));
      expect(tester.takeException(), isNull);
    });

    testWidgets('expõe cada destino à acessibilidade, com estado', (
      tester,
    ) async {
      // Habilita a árvore de semântica: sem isso os finders semânticos não
      // enxergam nada, e o próprio leitor de tela não teria o que ler.
      final semantica = tester.ensureSemantics();
      await pumpNavbar(tester, currentIndex: 2);

      for (final destino in destinos) {
        expect(
          find.bySemanticsLabel(destino.label),
          findsOneWidget,
          reason: '${destino.label} sem nome acessível',
        );
      }
      expect(find.bySemanticsLabel('Publicar'), findsOneWidget);

      // A barra não mostra nomes, então o leitor de tela é o único lugar em
      // que eles existem: nome, estado e toque precisam estar aqui.
      final atual = tester.getSemantics(find.bySemanticsLabel('Rolês'));
      expect(atual.label, 'Rolês');
      expect(atual.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(atual.hasFlag(SemanticsFlag.isSelected), isTrue);
      expect(atual.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

      final outro = tester.getSemantics(find.bySemanticsLabel('Feed'));
      expect(outro.hasFlag(SemanticsFlag.isSelected), isFalse);

      semantica.dispose();
    });
  });

  group('curtida', () {
    Widget coracao(bool curtido) => MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: LikeHeart(liked: curtido, inactiveColor: Colors.grey),
        ),
      ),
    );

    testWidgets('LikeHeart troca o ícone e anima só quando o estado muda', (
      tester,
    ) async {
      await tester.pumpWidget(coracao(false));
      expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);

      // Rebuild com o mesmo estado não anima.
      await tester.pumpWidget(coracao(false));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(coracao(true));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DoubleTapLike curte no toque duplo e ignora o simples', (
      tester,
    ) async {
      var curtidas = 0;
      await pumpComponent(
        tester,
        SizedBox(
          height: 300,
          child: DoubleTapLike(
            onLike: () => curtidas++,
            child: const ColoredBox(color: Colors.black),
          ),
        ),
        width: 300,
      );

      await tester.tap(find.byType(DoubleTapLike));
      await tester.pump(const Duration(milliseconds: 500));
      expect(curtidas, 0);

      await tester.tap(find.byType(DoubleTapLike));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byType(DoubleTapLike));
      await tester.pump(const Duration(milliseconds: 200));
      expect(curtidas, 1);
      // O coração grande está na tela durante a animação e some ao final.
      expect(find.byIcon(Icons.favorite), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('formatHandle', () {
    test('garante exatamente um @', () {
      expect(formatHandle('anavibes'), '@anavibes');
      expect(formatHandle('@anavibes'), '@anavibes');
      expect(formatHandle('@@anavibes'), '@anavibes');
      expect(formatHandle('  @anavibes '), '@anavibes');
    });

    test('sem nome, devolve vazio para o call-site decidir o fallback', () {
      expect(formatHandle(null), '');
      expect(formatHandle(''), '');
      expect(formatHandle('@'), '');
    });
  });

  group('contraste de texto sobre as superfícies da paleta', () {
    // Acessibilidade (§56): o texto primário precisa de contraste real sobre
    // o fundo do app nos dois temas. 4.5:1 é o mínimo da WCAG para corpo.
    double luminanciaRelativa(Color c) => c.computeLuminance();

    double razao(Color a, Color b) {
      final l1 = luminanciaRelativa(a);
      final l2 = luminanciaRelativa(b);
      final claro = l1 > l2 ? l1 : l2;
      final escuro = l1 > l2 ? l2 : l1;
      return (claro + 0.05) / (escuro + 0.05);
    }

    test('texto primário sobre o fundo passa em 4.5:1 nos dois temas', () {
      expect(
        razao(AppColors.dark.textPrimary, AppColors.dark.noturno),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        razao(AppColors.light.textPrimary, AppColors.light.noturno),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('texto secundário sobre o fundo passa em 4.5:1 nos dois temas', () {
      expect(
        razao(AppColors.dark.textSecondary, AppColors.dark.noturno),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        razao(AppColors.light.textSecondary, AppColors.light.noturno),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('onFill devolve texto legível sobre todo preenchimento sólido', () {
      // Este é o teste que pegou o problema real: branco sobre âmbar dava
      // 2,47:1 e era o rótulo de todo botão principal do app.
      for (final tema in [AppColors.dark, AppColors.light]) {
        for (final fundo in [tema.ambar, tema.brasa, tema.error]) {
          expect(
            razao(tema.onFill(fundo), fundo),
            greaterThanOrEqualTo(4.5),
            reason: 'contraste insuficiente sobre $fundo',
          );
        }
      }
    });

    test('sobre âmbar, a escolha é a tinta escura, não o branco', () {
      expect(AppColors.dark.onAmbar, AppColors.ink);
      expect(AppColors.dark.onBrasa, AppColors.ink);
    });
  });

  group('ProfilePortraitPhoto', () {
    Widget retrato(String source) => SizedBox(
      width: 92,
      height: 106,
      child: ProfilePortraitPhoto(source: source, accountId: 'account-1'),
    );

    testWidgets('toque amplia a foto e o fechar volta ao perfil', (
      tester,
    ) async {
      await pumpComponent(tester, retrato('assets/img/bares.jpg'));

      await tester.tap(find.bySemanticsLabel('Ampliar foto de perfil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePhotoViewer), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Fechar foto'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePhotoViewer), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('arrastar para baixo fecha a foto', (tester) async {
      await pumpComponent(tester, retrato('assets/img/bares.jpg'));

      await tester.tap(find.bySemanticsLabel('Ampliar foto de perfil'));
      await tester.pumpAndSettle();

      // Do meio da tela, sobre a foto (o botão de fechar fica no canto).
      final meio = tester.view.physicalSize.center(Offset.zero);
      await tester.flingFrom(meio, const Offset(0, 300), 1500);
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePhotoViewer), findsNothing);
    });

    testWidgets('sem foto não há o que ampliar', (tester) async {
      await pumpComponent(tester, retrato(''));
      expect(find.bySemanticsLabel('Ampliar foto de perfil'), findsNothing);
    });
  });
}
