import 'package:flutter/material.dart';

/// Uma imagem de um desenho em camadas.
@immutable
class ImageLayer {
  const ImageLayer(this.asset, this.rect, {this.filter});

  final String asset;

  /// Onde ela fica, na grade do desenho.
  final Rect rect;
  final ColorFilter? filter;

  @override
  bool operator ==(Object other) =>
      other is ImageLayer &&
      other.asset == asset &&
      other.rect == rect &&
      other.filter == filter;

  @override
  int get hashCode => Object.hash(asset, rect, filter);
}

/// Mostra as camadas juntas, só quando todas já abriram: uma peça nova não
/// pisca nem aparece antes das outras.
class ImageLayers extends StatefulWidget {
  const ImageLayers(this.layers, {super.key, required this.grid});

  /// Da de trás para a da frente.
  final List<ImageLayer> layers;

  /// Tamanho da grade em que as camadas foram desenhadas.
  final Size grid;

  /// Abre cada camada no menor tamanho que ainda fica nítido em [width].
  static List<ImageProvider> providers(
    BuildContext context,
    List<ImageLayer> layers,
    Size grid,
    double width,
  ) {
    final need =
        width * MediaQuery.devicePixelRatioOf(context) / grid.width * 0.95;
    final scale = [
      0.125,
      0.25,
      0.5,
    ].firstWhere((s) => s >= need, orElse: () => 1);
    return [
      for (final layer in layers)
        ResizeImage(
          AssetImage(layer.asset),
          width: (layer.rect.width * scale).round(),
        ),
    ];
  }

  @override
  State<ImageLayers> createState() => _ImageLayersState();
}

class _ImageLayersState extends State<ImageLayers> {
  double _width = 0;
  List<ImageProvider> _wanted = const [];
  List<(ImageStream, ImageStreamListener)> _streams = const [];
  List<ImageInfo?> _loading = const [];

  /// Durante a montagem, o que já estava na memória chega na hora.
  bool _opening = false;

  /// O que está na tela.
  List<ImageLayer> _layers = const [];
  List<ImageInfo> _images = const [];

  void _open(double width) {
    _width = width;
    final layers = widget.layers;
    final wanted = ImageLayers.providers(context, layers, widget.grid, width);
    if (_same(wanted, _wanted)) {
      // Só mudaram cores.
      if (_loading.isEmpty) _layers = layers;
      return;
    }
    _wanted = wanted;
    _stop();
    final loading = List<ImageInfo?>.filled(wanted.length, null);
    _loading = loading;
    _streams = [
      for (final (i, provider) in wanted.indexed)
        (
          provider.resolve(createLocalImageConfiguration(context)),
          ImageStreamListener((image, _) => _loaded(loading, i, image)),
        ),
    ];
    _opening = true;
    for (final (stream, listener) in _streams) {
      stream.addListener(listener);
    }
    _opening = false;
  }

  static bool _same(List<Object> a, List<Object> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _loaded(List<ImageInfo?> loading, int i, ImageInfo image) {
    if (loading != _loading) return image.dispose();
    loading[i]?.dispose();
    loading[i] = image;
    if (loading.contains(null)) return;
    for (final old in _images) {
      old.dispose();
    }
    _images = loading.nonNulls.toList();
    _loading = const [];
    _layers = widget.layers;
    if (!_opening) setState(() {});
  }

  void _stop() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final image in _loading) {
      image?.dispose();
    }
    _streams = const [];
    _loading = const [];
  }

  @override
  void dispose() {
    _stop();
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size.width != _width || widget.layers != _layers) _open(size.width);
      return CustomPaint(
        size: size,
        painter: _LayersPainter(_layers, _images, widget.grid),
      );
    },
  );
}

class _LayersPainter extends CustomPainter {
  _LayersPainter(this.layers, this.images, this.grid);

  final List<ImageLayer> layers;
  final List<ImageInfo> images;
  final Size grid;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / grid.width, size.height / grid.height);
    for (final (i, ImageInfo(:image)) in images.indexed) {
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        layers[i].rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = layers[i].filter,
      );
    }
  }

  @override
  bool shouldRepaint(_LayersPainter old) =>
      old.layers != layers || old.images != images || old.grid != grid;
}
