import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// **Título que se ajusta à largura.**
///
/// É a assinatura tipográfica do Vibester: em vez de quebrar no meio, cortar
/// com reticências ou encolher, o nome **estreita ou alarga a própria letra**
/// (eixo `wdth` da Anybody) até caber no espaço, como letra de cartaz.
///
/// Uso — sempre com um token em Anybody de `context.typography`:
///
/// ```dart
/// FitText('Seus rolês', style: type.displayLarge, fill: true)   // título
/// FitText(place.nome, style: type.headlineSmall)                // linha
/// FitText(event.titulo, style: type.headlineLarge, maxLines: 2) // cartaz
/// ```
///
/// O que ele faz, nesta ordem:
///
/// 1. escreve no estilo pedido, se couber;
/// 2. estreita a letra até [comfortWidth];
/// 3. com [maxLines] maior que 1, quebra entre palavras no ponto que deixa as
///    linhas mais parelhas;
/// 4. estreita até [minWidth];
/// 5. diminui o corpo até [minScale] e, só no último caso, corta com "…".
///
/// Com [fill], o caminho inverso também vale: título curto alarga até
/// [maxWidth] para ocupar a linha, e cada linha se ajusta sozinha. Quando a
/// letra chega ao fim do eixo e falta pouco para a margem, o corpo cresce o
/// que falta: o bloco termina reto, como cartaz composto à mão.
///
/// Passe o texto **em caixa normal** (`'Seus rolês'`): a maiúscula é da
/// tipografia, não do conteúdo. O leitor de tela lê o texto original.
///
/// É um `Text` por herança só para continuar sendo achado como texto (testes,
/// ferramentas); o desenho é próprio e responde a medida intrínseca, então
/// funciona dentro de `IntrinsicHeight`, `Row` e lista.
class FitText extends Text {
  /// Alarga a letra para ocupar a linha, além de estreitar. Para título de
  /// tela e nome em destaque; nunca em lista.
  final bool fill;

  /// Limites do eixo de largura da letra (100 é a largura normal). Com [fill],
  /// baixe [maxWidth] quando o texto é um nome e não um título: ele ocupa o
  /// espaço que a letra pede, sem ser esticado até a margem.
  final double minWidth;
  final double maxWidth;

  /// Até onde estreitar antes de preferir quebrar a linha.
  final double comfortWidth;

  /// Menor redução de corpo aceita depois de a letra chegar em [minWidth].
  final double minScale;

  /// Escreve em maiúsculas. Desligue só para texto que diferencia caixa.
  final bool uppercase;

  /// Fim do eixo `wdth` da Anybody.
  static const double _widestLetter = 150;

  /// Quanto o corpo pode crescer para encher a linha depois da letra mais
  /// larga. Passando disso a palavra é curta mesmo ("Aqui") e fica como está.
  static const double _maxGrowth = 1.4;

  const FitText(
    super.data, {
    super.key,
    super.style,
    super.textAlign,
    super.maxLines = 1,
    super.semanticsLabel,
    this.fill = false,
    this.minWidth = 62,
    this.maxWidth = _widestLetter,
    this.comfortWidth = 78,
    this.minScale = 0.62,
    this.uppercase = true,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = DefaultTextStyle.of(context).style.merge(style);

    return _FitTextBox(
      text: uppercase ? data!.toUpperCase() : data!,
      label: semanticsLabel ?? data!,
      style: resolved,
      textAlign: textAlign ?? TextAlign.start,
      textDirection: textDirection ?? Directionality.of(context),
      textScaler: textScaler ?? MediaQuery.textScalerOf(context),
      maxLines: maxLines ?? 1,
      fill: fill,
      minWidth: minWidth,
      maxWidth: maxWidth,
      comfortWidth: comfortWidth,
      minScale: minScale,
    );
  }
}

class _FitTextBox extends LeafRenderObjectWidget {
  final String text;
  final String label;
  final TextStyle style;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final TextScaler textScaler;
  final int maxLines;
  final bool fill;
  final double minWidth;
  final double maxWidth;
  final double comfortWidth;
  final double minScale;

  const _FitTextBox({
    required this.text,
    required this.label,
    required this.style,
    required this.textAlign,
    required this.textDirection,
    required this.textScaler,
    required this.maxLines,
    required this.fill,
    required this.minWidth,
    required this.maxWidth,
    required this.comfortWidth,
    required this.minScale,
  });

  @override
  _RenderFitText createRenderObject(BuildContext context) =>
      _RenderFitText(this);

  @override
  void updateRenderObject(BuildContext context, _RenderFitText renderObject) {
    renderObject.config = this;
  }
}

/// Resultado do ajuste: as linhas, com a largura de letra e o corpo de cada uma.
class _Fit {
  final List<String> lines;
  final List<double> widths;
  final List<double> scales;

  /// Linhas ocupadas na tela. Só difere de [lines] quando [clipped].
  final int lineCount;

  /// Nem no menor corpo coube: a pintura precisa cortar com reticências.
  final bool clipped;

  _Fit(
    this.lines,
    this.widths,
    this.scales, {
    int? lineCount,
    this.clipped = false,
  }) : lineCount = lineCount ?? lines.length;
}

class _RenderFitText extends RenderBox with RelayoutWhenSystemFontsChangeMixin {
  _RenderFitText(this._config);

  _FitTextBox _config;
  set config(_FitTextBox value) {
    final old = _config;
    _config = value;

    if (old.label != value.label || old.textDirection != value.textDirection) {
      markNeedsSemanticsUpdate();
    }

    final sameLayout =
        old.text == value.text &&
        old.textAlign == value.textAlign &&
        old.textDirection == value.textDirection &&
        old.textScaler == value.textScaler &&
        old.maxLines == value.maxLines &&
        old.fill == value.fill &&
        old.minWidth == value.minWidth &&
        old.maxWidth == value.maxWidth &&
        old.comfortWidth == value.comfortWidth &&
        old.minScale == value.minScale;

    if (!sameLayout) {
      markNeedsLayout();
      return;
    }

    switch (old.style.compareTo(value.style)) {
      case RenderComparison.identical || RenderComparison.metadata:
        break;
      case RenderComparison.paint:
        // Só a cor mudou: refaz o texto na mesma caixa, sem novo layout.
        if (hasSize) {
          _painter?.dispose();
          _painter = _compose(_fit(_lastMax), _lastMin, _lastMax);
        }
        markNeedsPaint();
      case RenderComparison.layout:
        markNeedsLayout();
    }
  }

  TextPainter? _painter;
  double _lastMin = 0;
  double _lastMax = double.infinity;

  // ---------------------------------------------------------------------
  // Medida
  // ---------------------------------------------------------------------

  static const _weightAxis = 'wght';
  static const _widthAxis = 'wdth';

  double get _baseWidth {
    for (final v in _config.style.fontVariations ?? const <FontVariation>[]) {
      if (v.axis == _widthAxis) return v.value;
    }
    return 100;
  }

  TextStyle _styleAt(double width, [double scale = 1]) {
    final style = _config.style;
    return style.copyWith(
      fontSize: (style.fontSize ?? 14) * scale,
      fontVariations: [
        for (final v in style.fontVariations ?? const <FontVariation>[])
          if (v.axis != _widthAxis) v,
        FontVariation(_widthAxis, width),
      ],
      // Hífen, parênteses e ponto médio na altura da maiúscula.
      fontFeatures: [...?style.fontFeatures, const FontFeature('case')],
    );
  }

  /// Largura de [line] em `em`, medida em três pontos do eixo. Entre eles a
  /// largura da Anybody cresce em linha reta (erro medido de 0,04%), então
  /// achar a letra certa é uma conta, não uma busca.
  _LineMetrics _metrics(String line) {
    final style = _config.style;
    var weight = 0.0;
    for (final v in style.fontVariations ?? const <FontVariation>[]) {
      if (v.axis == _weightAxis) weight = v.value;
    }
    final key = (line, style.fontFamily, weight, style.letterSpacing ?? 0);

    return _LineMetrics.cache(key, () {
      double measure(double width) {
        final painter = TextPainter(
          text: TextSpan(
            text: line,
            style: _styleAt(width).copyWith(fontSize: 100),
          ),
          textDirection: _config.textDirection,
          maxLines: 1,
        )..layout();
        final result = painter.maxIntrinsicWidth / 100;
        painter.dispose();
        return result;
      }

      return _LineMetrics(measure(50), measure(100), measure(150));
    });
  }

  double get _fontSize =>
      _config.textScaler.scale(_config.style.fontSize ?? 14);

  // ---------------------------------------------------------------------
  // Ajuste
  // ---------------------------------------------------------------------

  _Fit _fit(double available) {
    final config = _config;
    final base = _baseWidth;
    final forced = config.text.split('\n');

    if (!available.isFinite || available <= 0) {
      return _Fit(
        forced,
        List.filled(forced.length, base),
        List.filled(forced.length, 1),
      );
    }

    // Folga mínima contra arredondamento de subpixel.
    final room = math.max(0.0, available - 0.5) / _fontSize;

    // Quebras candidatas: as que vieram no texto mandam; sem elas, uma linha
    // e, se permitido, as divisões mais parelhas em duas, três…
    final candidates = <List<String>>[];
    if (forced.length > 1) {
      candidates.add(forced);
    } else {
      final words = config.text.trim().split(RegExp(r'\s+'));
      final limit = math.min(config.maxLines, words.length);
      for (var n = 1; n <= math.max(1, limit); n++) {
        candidates.add(_balance(words, n));
      }
    }

    _Fit? best;
    var bestWidth = -1.0;

    for (final lines in candidates) {
      final needed = [for (final l in lines) _metrics(l).solve(room)];
      final tightest = needed.reduce(math.min);

      final widths = config.fill
          ? [for (final w in needed) math.min(w, config.maxWidth)]
          : List.filled(lines.length, math.min(tightest, base));
      final scales = [for (final l in lines) _growth(l, room)];

      if (tightest >= math.min(config.comfortWidth, base)) {
        return _Fit(lines, widths, scales);
      }
      // No empate, mais linhas: todas bateram na letra mais estreita, e quem
      // quebra mais diminui menos o corpo.
      if (tightest >= bestWidth) {
        bestWidth = tightest;
        best = _Fit(lines, widths, scales);
      }
    }

    final chosen = best!;
    if (bestWidth >= config.minWidth) return chosen;

    // Nem na letra mais estreita: diminui o corpo, no mesmo passo para todas
    // as linhas.
    var scale = 1.0;
    for (final line in chosen.lines) {
      final width = _metrics(line).at(config.minWidth);
      if (width > 0) scale = math.min(scale, room / width);
    }

    if (scale < config.minScale) {
      // Vai ser cortado, então volta a ser texto corrido: com a quebra fixa o
      // motor descarta as últimas palavras sem pôr as reticências.
      return _Fit(
        [config.text.trim().replaceAll(RegExp(r'\s+'), ' ')],
        [config.minWidth],
        [config.minScale],
        lineCount: chosen.lines.length,
        clipped: true,
      );
    }

    return _Fit(chosen.lines, [
      for (final w in chosen.widths) math.max(w, config.minWidth),
    ], List.filled(chosen.lines.length, scale));
  }

  /// Quanto o corpo de [line] cresce para encher [room] depois de a letra
  /// chegar ao fim do eixo.
  double _growth(String line, double room) {
    if (!_config.fill || _config.maxWidth < FitText._widestLetter) return 1;
    final widest = _metrics(line).at(FitText._widestLetter);
    final growth = widest > 0 ? room / widest : 1.0;
    return growth > 1 && growth <= FitText._maxGrowth ? growth : 1;
  }

  static final _dash = RegExp(r'^[-–—]$');

  /// Divide [words] em [count] linhas deixando a mais larga o menor possível.
  ///
  /// Quando a quebra cai num traço solto ("Domitilla - Café Bar"), ele sai: a
  /// linha nova já separa, e um traço sobrando na ponta parece erro.
  List<String> _balance(List<String> words, int count) {
    if (count <= 1 || words.length <= 1) return [words.join(' ')];

    List<String>? best;
    var bestWidth = double.infinity;

    String cut(int start, int end) {
      while (start > 0 && start < end && _dash.hasMatch(words[start])) {
        start++;
      }
      while (end < words.length &&
          end > start &&
          _dash.hasMatch(words[end - 1])) {
        end--;
      }
      return words.sublist(start, end).join(' ');
    }

    void walk(int start, int left, List<String> lines, double widest) {
      if (widest >= bestWidth) return;
      if (left == 1) {
        final line = cut(start, words.length);
        if (line.isEmpty) return;
        final total = math.max(widest, _metrics(line).at(100));
        if (total < bestWidth) {
          bestWidth = total;
          best = [...lines, line];
        }
        return;
      }
      for (var end = start + 1; end <= words.length - (left - 1); end++) {
        final line = cut(start, end);
        if (line.isEmpty) continue;
        walk(end, left - 1, [
          ...lines,
          line,
        ], math.max(widest, _metrics(line).at(100)));
      }
    }

    walk(0, count, const [], 0);
    return best ?? [words.join(' ')];
  }

  TextPainter _compose(_Fit fit, double minWidth, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(
        style: _styleAt(fit.widths.first, fit.scales.first),
        children: [
          for (var i = 0; i < fit.lines.length; i++)
            TextSpan(
              text: i == fit.lines.length - 1
                  ? fit.lines[i]
                  : '${fit.lines[i]}\n',
              style: _styleAt(fit.widths[i], fit.scales[i]),
            ),
        ],
      ),
      textAlign: _config.textAlign,
      textDirection: _config.textDirection,
      textScaler: _config.textScaler,
      maxLines: fit.lineCount,
      ellipsis: fit.clipped ? '…' : null,
    );

    painter.layout(
      minWidth: minWidth,
      maxWidth: fit.clipped ? maxWidth : double.infinity,
    );
    return painter;
  }

  // ---------------------------------------------------------------------
  // Caixa
  // ---------------------------------------------------------------------

  @override
  void systemFontsDidChange() {
    super.systemFontsDidChange();
    _LineMetrics.clear();
  }

  @override
  void performLayout() {
    _lastMin = constraints.minWidth;
    _lastMax = constraints.maxWidth;
    _painter?.dispose();
    final painter = _painter = _compose(_fit(_lastMax), _lastMin, _lastMax);
    size = constraints.constrain(painter.size);
  }

  T _dry<T>(BoxConstraints constraints, T Function(TextPainter painter) read) {
    final painter = _compose(
      _fit(constraints.maxWidth),
      constraints.minWidth,
      constraints.maxWidth,
    );
    final result = read(painter);
    painter.dispose();
    return result;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _dry(constraints, (p) => constraints.constrain(p.size));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _dry(constraints, (p) => p.computeDistanceToActualBaseline(baseline));

  @override
  double computeMinIntrinsicWidth(double height) {
    // O menor que ele aceita: a palavra mais larga, na letra mais estreita.
    var widest = 0.0;
    for (final word in _config.text.split(RegExp(r'\s+'))) {
      widest = math.max(widest, _metrics(word).at(_config.minWidth));
    }
    return widest * _fontSize * _config.minScale;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    var widest = 0.0;
    for (final line in _config.text.split('\n')) {
      widest = math.max(widest, _metrics(line).at(_baseWidth));
    }
    return widest * _fontSize + 0.5;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _dry(BoxConstraints(maxWidth: width), (p) => p.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      _painter?.computeDistanceToActualBaseline(baseline);

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    _painter?.paint(context.canvas, offset);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..label = _config.label.replaceAll('\n', ' ')
      ..textDirection = _config.textDirection;
  }

  @override
  void dispose() {
    _painter?.dispose();
    _painter = null;
    super.dispose();
  }
}

/// Largura de uma linha, em `em`, nos três pontos do eixo `wdth`.
class _LineMetrics {
  final double at50;
  final double at100;
  final double at150;

  const _LineMetrics(this.at50, this.at100, this.at150);

  /// Teto do cache. Cada entrada são três números; o teto existe para uma
  /// lista infinita de nomes não crescer para sempre.
  static const _capacity = 800;
  static final LinkedHashMap<Object, _LineMetrics> _cache = LinkedHashMap();

  static _LineMetrics cache(Object key, _LineMetrics Function() build) {
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;

    if (_cache.length >= _capacity) _cache.remove(_cache.keys.first);
    return _cache[key] = build();
  }

  static void clear() => _cache.clear();

  double at(double width) => width <= 100
      ? at50 + (at100 - at50) * (width - 50) / 50
      : at100 + (at150 - at100) * (width - 100) / 50;

  /// Largura de letra em que a linha mede [target]. Devolve 50–150; fora
  /// disso não há letra que resolva.
  double solve(double target) {
    // Fonte sem o eixo (a de teste, por exemplo): ou cabe, ou não cabe.
    if (at150 - at50 < 0.0001) return target >= at100 ? 150 : 0;

    if (target >= at150) return 150;
    if (target >= at100) return 100 + 50 * (target - at100) / (at150 - at100);
    if (target >= at50) return 50 + 50 * (target - at50) / (at100 - at50);
    return 0;
  }
}
