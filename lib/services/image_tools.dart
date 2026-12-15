import 'dart:typed_data';
import 'dart:ui' as ui;

/// Center-crops any image into a formal 1:1 profile photo.
Future<Uint8List?> makeSquareProfilePng(Uint8List bytes) =>
    _cropPng(bytes, targetRatio: 1, outWidth: 512, outHeight: 512);

/// Generates a 3:4 portrait photo from the square 1:1 profile photo.
Future<Uint8List?> makePhoto3x4Png(Uint8List squareBytes) =>
    _cropPng(squareBytes, targetRatio: 3 / 4, outWidth: 600, outHeight: 800);

Future<Uint8List?> _cropPng(
  Uint8List bytes, {
  required double targetRatio,
  required int outWidth,
  required int outHeight,
}) async {
  ui.Codec? codec;
  ui.Image? decoded;
  ui.Image? generated;
  try {
    codec = await ui.instantiateImageCodec(bytes, targetWidth: 1400);
    final frame = await codec.getNextFrame();
    decoded = frame.image;
    final source = frame.image;
    final sourceRatio = source.width / source.height;
    late ui.Rect sourceRect;
    if (sourceRatio > targetRatio) {
      final width = source.height * targetRatio;
      sourceRect = ui.Rect.fromLTWH(
        (source.width - width) / 2,
        0,
        width,
        source.height.toDouble(),
      );
    } else {
      final height = source.width / targetRatio;
      // Bias to the top slightly so faces stay centered in 3:4 portraits.
      final top = (source.height - height) * (targetRatio < 1 ? 0.25 : 0.5);
      sourceRect = ui.Rect.fromLTWH(
        0,
        top.clamp(0, source.height - height).toDouble(),
        source.width.toDouble(),
        height,
      );
    }
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      source,
      sourceRect,
      ui.Rect.fromLTWH(0, 0, outWidth.toDouble(), outHeight.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final image = await recorder.endRecording().toImage(outWidth, outHeight);
    generated = image;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } catch (_) {
    return null;
  } finally {
    codec?.dispose();
    decoded?.dispose();
    generated?.dispose();
  }
}
