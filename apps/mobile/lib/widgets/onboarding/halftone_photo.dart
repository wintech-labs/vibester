import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/service/media/image_cache.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';

/// Foto de evento impressa em retícula de duas tintas, para combinar com os
/// cartazes que já vêm prontos.
///
/// O truque é o da gráfica: soma a foto com uma trama de pontos e estoura o
/// contraste. Onde a foto é clara os pontos se juntam, onde é escura somem.
/// A impressão é feita **uma vez** e vira imagem comum: refeita a cada quadro,
/// seriam duas camadas por cartaz enquanto o muro inteiro se mexe.
///
/// Não usa `VibesterImage` porque aqui a espera e a falha têm resposta melhor
/// que esqueleto: o cartaz pronto ([fallback]) já está no lugar.
class HalftonePhoto extends StatefulWidget {
  final String url;
  final Color dark;
  final Color light;
  final Widget fallback;

  const HalftonePhoto({
    super.key,
    required this.url,
    required this.dark,
    required this.light,
    required this.fallback,
  });

  @override
  State<HalftonePhoto> createState() => _HalftonePhotoState();
}

class _HalftonePhotoState extends State<HalftonePhoto> {
  /// Peso da trama na mistura: mais que isto e o rosto vira ponto.
  static const _screen = 0.36;
  static const _contrast = 2.5;
  static const _middle = 0.4;

  /// Pixels da trama por ponto lógico.
  static const _screenScale = 3.2;

  static const _gray = [
    0.299 * _contrast,
    0.587 * _contrast,
    0.114 * _contrast,
  ];
  static const _offset = 255 * (0.5 - _contrast * _middle);
  static const _threshold = ColorFilter.matrix([
    ..._gray, 0, _offset, //
    ..._gray, 0, _offset, //
    ..._gray, 0, _offset, //
    0, 0, 0, 1, 0,
  ]);

  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _print;
  String? _requested;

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
    if (old.url == widget.url) return;
    _stopListening();
    _print?.dispose();
    _print = null;
    _requested = null;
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
    if (_requested == widget.url ||
        box.isEmpty ||
        !widget.url.startsWith('http')) {
      return;
    }
    _requested = widget.url;

    final provider = CachedNetworkImageProvider(
      widget.url,
      cacheManager: VibesterImageCache.manager,
    );
    _listener = ImageStreamListener((info, _) {
      _stopListening();
      unawaited(_develop(info, box, pixelRatio, widget.url));
    }, onError: (_, _) => _stopListening());
    _stream = ResizeImage.resizeIfNeeded(
      VibesterImageCache.decodeWidth(
        boxWidth: box.width,
        boxHeight: box.height,
        devicePixelRatio: pixelRatio,
        fit: BoxFit.cover,
      ),
      null,
      provider,
    ).resolve(createLocalImageConfiguration(context))..addListener(_listener!);
  }

  Future<void> _develop(
    ImageInfo info,
    Size box,
    double pixelRatio,
    String url,
  ) async {
    ui.Image? screen;
    try {
      final data = await rootBundle.load(OnboardingPrints.screen);
      screen = await decodeImageFromList(data.buffer.asUint8List());
      if (!mounted || widget.url != url) return;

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
      );
      final tile = pixelRatio / _screenScale;
      canvas
        ..drawRect(
          area,
          Paint()
            ..color = const Color.fromRGBO(0, 0, 0, _screen)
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
      if (!mounted || widget.url != url) {
        print.dispose();
        return;
      }
      setState(() => _print = print);
    } catch (e) {
      debugPrint('Não foi possível imprimir a foto do evento: $e');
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
