import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/providers/place/nearby_provider.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/service/auth_storage_service.dart';
import 'package:mobile/service/places/place_service.dart';
import 'package:mobile/service/user/interests_storage.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/interest_match.dart';
import 'package:mobile/utils/profile_sync.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/graffiti/poster_rip.dart';
import 'package:mobile/widgets/onboarding/onboarding_posters.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';
import 'package:mobile/widgets/onboarding/places_poster.dart';
import 'package:mobile/widgets/onboarding/poster_parts.dart';
import 'package:mobile/widgets/onboarding/vibe_box_poster.dart';
import 'package:provider/provider.dart';

// ===========================================================================
// ONBOARDING — última etapa do cadastro (`EtapaCadastro.apresentacao`).
//
// Seis cartazes colados um em cima do outro. Avançar rasga o de cima; voltar
// cola de novo. `_rip` vai de 0 (cartaz inteiro) a 1 (arrancado), e só o botão,
// o "Pular" e o voltar do sistema o movem: arrastar a tela não faz nada.
//
// Só duas folhas existem ao mesmo tempo, e só durante a troca: a de cima
// (`_top`) e a de baixo (`_under`). Por isso "pular" vai direto ao último
// cartaz com um rasgo só, sem varrer os do meio.
//
// Os três lugares escolhidos viram os favoritos da conta, e deles sai a vibe
// (`vibeOf`, a mesma conta do perfil). Quem pula os lugares não passa pela
// caixa: ela não teria o que mostrar.
//
// É no último que a localização é pedida, com o motivo escrito, então nem quem
// pula deixa de ver por que o app quer o GPS.
// ===========================================================================
class OnboardingScreen extends StatefulWidget {
  /// De onde vêm os lugares para favoritar. Só os testes trocam.
  final Future<List<PlaceModel>> Function()? loadPlaces;

  const OnboardingScreen({super.key, this.loadPlaces});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  static const _total = 6;
  static const _taste = 2;
  static const _wall = 3;
  static const _box = 4;

  late final AnimationController _rip;
  late final List<AnimationController> _intros;

  /// Mantém o cartaz montado quando ele passa de baixo para cima.
  final _posterKeys = [for (var i = 0; i < _total; i++) GlobalKey()];

  int _page = 0;
  int _top = 0;
  int? _under;
  PosterRip _shape = const PosterRip();

  bool _precached = false;

  /// Depois da primeira entrada, os outros cartazes ficam montados fora da
  /// cena: as fotos dos eventos já chegam impressas quando o rasgo começa.
  bool _backstage = false;
  bool _asking = false;

  /// Cópia local: `defaultInterests` é global e alimenta a Home. Só muda ao
  /// sair do cartaz dos interesses.
  late final Set<String> _selected = {
    for (final interest in defaultInterests)
      if (interest.selected) interest.id,
  };

  /// Todos os lugares, ou nulo enquanto carregam.
  List<PlaceModel>? _places;
  ({List<PlaceModel> matches, List<PlaceModel> others}) _byTaste = (
    matches: const [],
    others: const [],
  );

  /// Os escolhidos, na ordem do toque: é ela que desempata a vibe.
  final List<PlaceModel> _picks = [];

  /// Tentou marcar um quarto lugar.
  bool _tooMany = false;

  /// Nula até a pessoa mandar descobrir.
  Vibe? _vibe;

  @override
  void initState() {
    super.initState();
    _rip = AnimationController(vsync: this, duration: AppMotion.rip);
    _intros = [
      for (var i = 0; i < _total; i++)
        AnimationController(vsync: this, duration: PosterScope.introDuration),
    ];

    // A sessão já existe aqui, então o muro mostra eventos reais. As buscas
    // respeitam a validade dos providers e deixam a Home com cache quente.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<EventsListProvider>().fetchEvents();
      context.read<PlaceListProvider>().fetchPlaces();
      _loadPlaces();
      _open(0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    OnboardingPrints.precache(context);
  }

  @override
  void dispose() {
    _rip.dispose();
    for (final intro in _intros) {
      intro.dispose();
    }
    super.dispose();
  }

  /// Primeira entrada.
  void _open(int page) {
    if (context.reduceMotion) {
      _intros[page].value = 1;
      setState(() => _backstage = true);
      return;
    }
    _intros[page].forward().then((_) {
      if (!mounted) return;
      setState(() => _backstage = true);
    });
  }

  // -------------------------------------------------------------------------
  // Troca de cartaz
  // -------------------------------------------------------------------------

  bool get _moving => _under != null;

  /// Põe [target] e o cartaz atual um sobre o outro e rasga (ou cola) até
  /// sobrar só [target].
  void _turnTo(int target) {
    final forward = target > _page;
    HapticFeedback.mediumImpact();
    setState(() {
      if (_page == _taste) _leaveTaste();
      _top = math.min(_page, target);
      _under = math.max(_page, target);
      _shape = PosterRip(seed: 5 + _top * 31);
      _page = target;
    });
    _rip.value = forward ? 0 : 1;
    if (forward) {
      if (!_intros[target].isCompleted) _intros[target].forward();
    } else {
      // Quem volta reencontra o cartaz como deixou, já montado.
      _intros[target].value = 1;
    }

    _rip.animateTo(forward ? 1 : 0, curve: AppMotion.standard).then((_) {
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(_clear);
    });
  }

  void _clear() {
    _top = _page;
    _under = null;
    _rip.value = 0;
  }

  void _goTo(int target) {
    if (_moving || target == _page || target < 0 || target >= _total) return;

    if (context.reduceMotion) {
      setState(() {
        if (_page == _taste) _leaveTaste();
        _page = target;
        _clear();
      });
      _intros[target].value = 1;
      return;
    }
    _turnTo(target);
  }

  // -------------------------------------------------------------------------
  // Dados
  // -------------------------------------------------------------------------

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  void _leaveTaste() {
    unawaited(_saveInterests());
    _sortPlaces();
  }

  Future<void> _loadPlaces() async {
    if (_places != null) setState(() => _places = null);
    final provider = context.read<PlaceListProvider>();
    List<PlaceModel> places;
    try {
      // A listagem do provider é a primeira página; aqui entram todos.
      places =
          await (widget.loadPlaces?.call() ??
              PlaceService().getPlaces(limit: 100));
    } catch (e) {
      debugPrint('Não foi possível carregar os lugares: $e');
      places = provider.places;
    }
    if (!mounted) return;
    setState(() {
      _places = places;
      _sortPlaces();
    });
  }

  void _sortPlaces() {
    _byTaste = placesByTaste(_places ?? const [], [
      for (final interest in defaultInterests)
        if (_selected.contains(interest.id)) interest,
    ]);
    // Trocou de gosto e o lugar saiu da lista: não pode seguir marcado sem
    // aparecer.
    final shown = PlacesPoster.shown(_byTaste.matches, _byTaste.others);
    _picks.removeWhere((place) => !shown.contains(place));
    _tooMany = false;
  }

  void _pick(PlaceModel place) {
    if (_picks.contains(place)) {
      HapticFeedback.selectionClick();
      setState(() {
        _picks.remove(place);
        _tooMany = false;
      });
    } else if (_picks.length < PlacesPoster.goal) {
      HapticFeedback.selectionClick();
      setState(() => _picks.add(place));
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _tooMany = true);
    }
  }

  /// Grava os favoritos e leva à caixa. Favorito que não está entre os
  /// escolhidos é de uma passada anterior por este cartaz: sai.
  void _discover() {
    if (_moving) return;
    final provider = context.read<PlaceListProvider>();
    for (final place in provider.favorites) {
      provider.toggleFavorite(place);
    }
    _picks.forEach(provider.toggleFavorite);

    final vibe = vibeOf(
      favorites: provider.favorites,
      events: context.read<EventsListProvider>().checkIns,
      places: provider.places,
    );
    // Nenhum dos três diz a que veio: melhor seguir do que abrir caixa vazia.
    _vibe = vibe == Vibe.nenhuma ? null : vibe;
    unawaited(ProfileSync.of(context).push());
    _goTo(_vibe == null ? _total - 1 : _box);
  }

  /// Voltar do convite pula a caixa de quem não a abriu.
  void _back() => _goTo(_page - 1 == _box && _vibe == null ? _wall : _page - 1);

  Future<void> _saveInterests() async {
    for (final interest in defaultInterests) {
      interest.selected = _selected.contains(interest.id);
    }
    await InterestsStorage.save(defaultInterests);
  }

  // Fim: pede a localização (o provider trata negada e GPS desligado como "sem
  // localização", nada aqui bloqueia a entrada), fecha o cadastro e rasga o
  // último cartaz para mostrar a Home, que fica sozinha na pilha.
  Future<void> _finish() async {
    if (_asking || _moving) return;
    setState(() => _asking = true);

    await context.read<NearbyProvider>().load(force: true);
    await AuthStorageService.concluirCadastro();
    if (!mounted) return;

    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (route) => false,
        arguments: AppRoutes.homeFromOnboarding,
      ),
    );
  }

  // -------------------------------------------------------------------------

  Widget _sheet(int i) =>
      RepaintBoundary(key: _posterKeys[i], child: _poster(i));

  Widget _poster(int i) {
    final last = i == _total - 1;
    final scope = PosterScope(
      index: i,
      total: _total,
      intro: _intros[i],
      onNext: switch (i) {
        _wall when !PlacesPoster.enough(_places) => () => _goTo(_total - 1),
        _wall => _picks.length == PlacesPoster.goal ? _discover : null,
        _ => last ? _finish : () => _goTo(i + 1),
      },
      onSkip: last ? null : () => _goTo(_total - 1),
    );
    return switch (i) {
      0 => HookPoster(scope: scope),
      1 => CityPoster(scope: scope),
      _taste => TastePoster(
        scope: scope,
        selected: _selected,
        onToggle: _toggle,
      ),
      _wall => PlacesPoster(
        scope: scope,
        loading: _places == null,
        matches: _byTaste.matches,
        others: _byTaste.others,
        picks: _picks,
        tooMany: _tooMany,
        onPick: _pick,
        onRetry: _loadPlaces,
      ),
      _box => VibeBoxPoster(scope: scope, vibe: _vibe),
      _ => InvitePoster(scope: scope, busy: _asking),
    };
  }

  @override
  Widget build(BuildContext context) {
    final under = _under;

    return PopScope(
      // É a única rota da pilha aqui: deixar o voltar passar fecharia o app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_asking) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        // O alto do cartaz da cidade é papel claro; o dos outros, escuro.
        value: _page == 1
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: PrintInks.night,
          body: IgnorePointer(
            ignoring: _moving || _asking,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_backstage)
                  for (var i = 0; i < _total; i++)
                    if (i != _top && i != under)
                      Offstage(
                        key: ValueKey('backstage-$i'),
                        child: TickerMode(enabled: false, child: _sheet(i)),
                      ),
                if (under != null)
                  ExcludeSemantics(
                    key: ValueKey(under),
                    excluding: _page != under,
                    child: _sheet(under),
                  ),
                _TopSheet(
                  key: ValueKey('top-$_top'),
                  rip: _shape,
                  animation: _rip,
                  child: _sheet(_top),
                ),
                if (under != null)
                  IgnorePointer(
                    key: const ValueKey('scraps'),
                    child: CustomPaint(painter: RipScrapsPainter(_shape, _rip)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O cartaz de cima: a borda de papel, a impressão recortada nela, e o jogo de
/// quem está sendo puxado do muro.
class _TopSheet extends StatelessWidget {
  final PosterRip rip;
  final Animation<double> animation;
  final Widget child;

  const _TopSheet({
    super.key,
    required this.rip,
    required this.animation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform(
        alignment: Alignment.bottomLeft,
        transform: Matrix4.identity()
          ..translateByDouble(-animation.value * 40, 0, 0, 1)
          ..rotateZ(-0.03 * animation.value * rip.slant),
        child: child,
      ),
      child: CustomPaint(
        painter: RipEdgePainter(rip, animation),
        child: ClipPath(clipper: RipSheetClipper(rip, animation), child: child),
      ),
    );
  }
}
