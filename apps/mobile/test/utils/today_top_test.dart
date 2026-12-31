import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:shared_preferences/shared_preferences.dart';

EventModel _event(String id, DateTime start) => EventModel(
  id: id,
  dataDoEvento: start,
  titulo: id,
  categoria: 'Bar',
  localizacao: '',
  informacoes: '',
  artistas: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('sorteio', () {
    late DateTime now;
    TodayDraw draw(int seed) => TodayDraw(random: Random(seed), now: () => now);

    setUp(() => now = DateTime(2026, 1, 8, 21));

    test('os dois topos saem, perto de metade cada', () {
      final banners = [
        for (var seed = 0; seed < 1000; seed++) draw(seed).variant,
      ].where((v) => v == TodayTopVariant.banner).length;
      expect(banners, inInclusiveRange(420, 580));
    });

    test('a pose não muda enquanto o app está aberto', () {
      final d = draw(1);
      final pose = d.poseFor(MascotMood.now);
      d.poseFor(MascotMood.quiet);
      for (var i = 0; i < 20; i++) {
        expect(d.poseFor(MascotMood.now), same(pose));
      }
    });

    test('a pose não repete a da abertura anterior', () async {
      for (final mood in [MascotMood.now, MascotMood.later, MascotMood.quiet]) {
        String? last;
        for (var seed = 0; seed < 40; seed++) {
          // Processo novo: só o que ficou no aparelho liga um ao outro.
          final d = draw(seed);
          await d.load();
          final pose = d.poseFor(mood).asset;
          await pumpEventQueue();
          expect(pose, isNot(last));
          last = pose;
        }
      }
    });

    test('volta antes de 30 minutos mantém tudo; depois, sorteia', () {
      final d = draw(3);
      final pose = d.poseFor(MascotMood.now);
      final variant = d.variant;
      final opening = d.opening;

      d.appPaused();
      now = now.add(const Duration(minutes: 29, seconds: 59));
      expect(d.appResumed(), isFalse);
      expect(d.opening, opening);
      expect(d.variant, variant);
      expect(d.poseFor(MascotMood.now), same(pose));

      d.appPaused();
      now = now.add(const Duration(minutes: 30));
      expect(d.appResumed(), isTrue);
      expect(d.opening, opening + 1);
      expect(d.poseFor(MascotMood.now), isNot(same(pose)));
    });

    testWidgets('acompanha o app sozinho, sem tela montada', (tester) async {
      final d = draw(3)
        ..watchApp()
        ..watchApp();
      addTearDown(d.dispose);
      var draws = 0;
      d.addListener(() => draws++);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 40));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(draws, 1);
    });

    test('ver as poses para carregar não conta como vista', () {
      final d = draw(3);
      final seen = d.peek(MascotMood.now);
      expect(d.poseFor(MascotMood.now), same(seen));
    });

    test('voltar sem ter saído não sorteia', () {
      expect(draw(1).appResumed(), isFalse);
    });

    test('"Só vou me arrumar" só depois das 17h', () {
      bool dressing(int hour) {
        now = DateTime(2026, 1, 8, hour);
        return [
          for (var seed = 0; seed < 100; seed++)
            draw(seed).poseFor(MascotMood.later).speech,
        ].contains('Só vou me arrumar');
      }

      expect(dressing(16), isFalse);
      expect(dressing(17), isTrue);
    });
  });

  group('situação', () {
    TodaySituation of({
      bool loading = false,
      bool failed = false,
      bool now = false,
      bool later = false,
      bool week = false,
    }) => todaySituation(
      loading: loading,
      failed: failed,
      hasNow: now,
      hasLater: later,
      hasWeek: week,
    );

    test('o que está rolando vence, depois o que vem hoje', () {
      expect(of(now: true, later: true, week: true), TodaySituation.now);
      expect(of(later: true, week: true), TodaySituation.later);
      expect(of(week: true), TodaySituation.nothing);
      expect(of(), TodaySituation.emptyWeek);
    });

    test('falha sem dados não é dia vazio', () {
      expect(of(failed: true), TodaySituation.failed);
      expect(of(failed: true, week: true), TodaySituation.failed);
      expect(of(loading: true), TodaySituation.loading);
    });

    test('falha com rolê em memória não muda o topo', () {
      expect(of(failed: true, now: true), TodaySituation.now);
      expect(of(loading: true, later: true), TodaySituation.later);
    });
  });

  test('o indicado é o que começa antes; empate é do sorteio, sem depender '
      'da ordem da lista', () {
    final at = DateTime(2026, 1, 8, 22);
    final a = _event('a', at), b = _event('b', at);
    final late = _event('c', at.add(const Duration(hours: 1)));

    expect(firstToStart([], 0), isNull);
    expect(firstToStart([late, a], 5), a);
    expect(firstToStart([late, b, a], 0), a);
    expect(firstToStart([a, late, b], 1), b);
    expect(firstToStart([b, a, late], 1), b);
  });

  test('o elenco tem cinco poses por situação e uma para a falha', () {
    for (final MapEntry(:key, :value) in mascotCast.entries) {
      expect(value, hasLength(key == MascotMood.offline ? 1 : 5));
    }
  });

  test('toda pose existe e está empacotada', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    for (final pose in mascotCast.values.expand((p) => p)) {
      for (final asset in [pose.asset, ?pose.bannerAsset]) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
        expect(pubspec, contains('    - $asset'));
      }
    }
  });
}
