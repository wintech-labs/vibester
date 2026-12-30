import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/service/media/image_cache.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';

/// Foto impressa em retícula de duas tintas, como cartaz de rua. Usada no muro
/// do onboarding e nas fotos do EXPLORAR.
///
/// O truque é o da gráfica: soma a foto com uma trama de pontos e estoura o
/// contraste. Onde a foto é clara os pontos se juntam, onde é escura somem.
/// A impressão é feita **uma vez** e vira imagem comum: refeita a cada quadro,
/// seriam duas camadas por cartaz enquanto o muro inteiro se mexe.
///
/// Não usa `VibesterImage` porque aqui a espera e a falha têm resposta melhor
/// que esqueleto: o [fallback] já está no lugar.
class HalftonePhoto extends StatefulWidget {
  /// URL remota ou asset (`assets/...`). Qualquer outra coisa fica no
  /// [fallback].
  final String source;

  final Color dark;
  final Color light;
  final Widget fallback;

  /// Pontos menores e contraste mais baixo: a foto continua reconhecível num
  /// bloco pequeno. Sem isso, a impressão é a dos cartazes do onboarding.
  final bool soft;

  /// Alinhamento do recorte da foto na caixa.
  final Alignment alignment;

  const HalftonePhoto({
    super.key,
    required this.source,
    required this.dark,
    required this.light,
    required this.fallback,
    this.soft = false,
    this.alignment = Alignment.center,
  });

  @override
  State<HalftonePhoto> createState() => _HalftonePhotoState();
}

class _HalftonePhotoState extends State<HalftonePhoto> {
  /// Peso da trama na mistura: mais que isto e o rosto vira ponto.
  double get _screen => widget.soft ? 0.24 : 0.36;
  double get _contrast => widget.soft ? 1.7 : 2.5;
  static const _middle = 0.4;

  /// Pixels da trama por ponto lógico.
  double get _screenScale => widget.soft ? 5.2 : 3.2;

  ColorFilter get _threshold {
    final gray = [0.299 * _contrast, 0.587 * _contrast, 0.114 * _contrast];
    final offset = 255 * (0.5 - _contrast * _middle);
    return ColorFilter.matrix([
      ...gray, 0, offset, //
      ...gray, 0, offset, //
      ...gray, 0, offset, //
      0, 0, 0, 1, 0,
    ]);
  }

  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _print;
  bool _requested = false;

  /// Muda a cada troca de foto ou de tinta: a impressão antiga que terminar
  /// depois disso é descartada.
  int _job = 0;

  ColorFilter get _inks {
    List<double> channel(double from, double to) => [
      to - from, 0, 0, 0, from * 255, //
    ];
    return ColorFilter.matrix([
      ...channel(widget.dark.r, widget.light.r),
      ...channel(widget.dark.g, widget.light.g),
      ...channel(widget.dark.b, widget.light.b),
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  void didUpdateWidget(HalftonePhoto old) {
    super.didUpdateWidget(old);
    if (old.source == widget.source &&
        old.dark == widget.dark &&
        old.light == widget.light &&
        old.soft == widget.soft &&
        old.alignment == widget.alignment) {
      return;
    }
    _job++;
    _stopListening();
    _print?.dispose();
    _print = null;
    _requested = false;
  }

  @override
  void dispose() {
    _stopListening();
    _print?.dispose();
    super.dispose();
  }

  void _stopListening() {
    if (_listener case final listener?) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  /// Pede a foto uma vez, quando o tamanho do cartaz já é conhecido.
  void _request(Size box, double pixelRatio) {
    if (_requested || box.isEmpty) return;

    final source = widget.source;
    final ImageProvider provider;
    if (source.startsWith('http')) {
      provider = CachedNetworkImageProvider(
        source,
        cacheManager: VibesterImageCache.manager,
      );
    } else if (source.startsWith('assets/')) {
      provider = AssetImage(source);
    } else {
      return;
    }
    _requested = true;
    final job = _job;

    _listener = ImageStreamListener((info, _) {
      _stopListening();
      unawaited(_develop(info, box, pixelRatio, job));
    }, onError: (_, _) => _stopListening());
    // O stream é guardado antes de ouvir: foto já em memória responde na hora,
    // e o ouvinte precisa conseguir se remover.
    final stream = _stream = ResizeImage.resizeIfNeeded(
      VibesterImageCache.decodeWidth(
        boxWidth: box.width,
        boxHeight: box.height,
        devicePixelRatio: pixelRatio,
        fit: BoxFit.cover,
      ),
      null,
      provider,
    ).resolve(createLocalImageConfiguration(context));
    stream.addListener(_listener!);
  }

  Future<void> _develop(
    ImageInfo info,
    Size box,
    double pixelRatio,
    int job,
  ) async {
    ui.Image? screen;
    try {
      final data = await rootBundle.load(OnboardingPrints.screen);
      screen = await decodeImageFromList(data.buffer.asUint8List());
      if (!mounted || _job != job) return;

      final area = Offset.zero & (box * pixelRatio);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..saveLayer(area, Paint()..colorFilter = _inks)
        ..saveLayer(area, Paint()..colorFilter = _threshold);
      paintImage(
        canvas: canvas,
        rect: area,
        image: info.image,
        fit: BoxFit.cover,
        alignment: widget.alignment,
      );
      final tile = pixelRatio / _screenScale;
      canvas
        ..drawRect(
          area,
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, _screen)
            ..shader = ImageShader(
              screen,
              TileMode.repeated,
              TileMode.repeated,
              Matrix4.diagonal3Values(tile, tile, 1).storage,
              filterQuality: FilterQuality.medium,
            ),
        )
        ..restore()
        ..restore();

      final picture = recorder.endRecording();
      final print = await picture.toImage(
        area.width.ceil(),
        area.height.ceil(),
      );
      picture.dispose();
      if (!mounted || _job != job) {
        print.dispose();
        return;
      }
      setState(() => _print = print);
    } catch (e) {
      debugPrint('Não foi possível imprimir a foto: $e');
    } finally {
      screen?.dispose();
      info.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _request(constraints.biggest, MediaQuery.devicePixelRatioOf(context));
        final print = _print;
        return Stack(
          fit: StackFit.expand,
          children: [
            widget.fallback,
            AnimatedOpacity(
              opacity: print == null ? 0 : 1,
              duration: context.adaptiveMotion(AppMotion.imageFade),
              child: print == null
                  ? null
                  : RawImage(image: print, fit: BoxFit.cover),
            ),
          ],
        );
      },
    );
  }
}
