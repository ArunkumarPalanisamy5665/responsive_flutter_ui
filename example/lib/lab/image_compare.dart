import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// A real, computed comparison between two images.
///
/// Everything here is measured from pixels. Nothing is estimated and nothing
/// is hard-coded: if the lab shows a number, this file produced it from the
/// two images on screen.
class ImageComparison {
  const ImageComparison({
    required this.ssim,
    required this.meanAbsoluteError,
    required this.width,
    required this.height,
  });

  /// Windowed structural similarity, 0..1. Higher is more alike.
  final double ssim;

  /// Mean absolute luminance difference, 0..1. Lower is more alike.
  final double meanAbsoluteError;

  /// The common size both images were resampled to before comparing.
  final int width;
  final int height;
}

/// Compares two images after resampling both to a common grid.
///
/// The reference and the render almost never share a pixel size, and
/// comparing them at different sizes is meaningless, so both are reduced to
/// the same small grayscale grid first. 8x8 windows over that grid give the
/// same windowed SSIM the offline benchmark computes, which is why the two
/// numbers are comparable.
Future<ImageComparison> compareImages(
  ui.Image a,
  ui.Image b, {
  int gridWidth = 128,
}) async {
  final ratio = a.height / math.max(a.width, 1);
  final gw = gridWidth;
  final gh = math.max(8, (gridWidth * ratio).round());

  final ga = await _grayscale(a, gw, gh);
  final gb = await _grayscale(b, gw, gh);

  var absError = 0.0;
  for (var i = 0; i < ga.length; i++) {
    absError += (ga[i] - gb[i]).abs();
  }

  return ImageComparison(
    ssim: _windowedSsim(ga, gb, gw, gh),
    meanAbsoluteError: absError / ga.length,
    width: gw,
    height: gh,
  );
}

/// Resamples to [w]x[h] and reduces to luminance in 0..1.
Future<Float64List> _grayscale(ui.Image src, int w, int h) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    src,
    ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final scaled = await recorder.endRecording().toImage(w, h);
  try {
    final data = await scaled.toByteData(format: ui.ImageByteFormat.rawRgba);
    final bytes = data!.buffer.asUint8List();
    final out = Float64List(w * h);
    for (var i = 0, p = 0; i < out.length; i++, p += 4) {
      // Rec. 601 luma, the same weighting the offline comparison uses.
      out[i] =
          (0.299 * bytes[p] + 0.587 * bytes[p + 1] + 0.114 * bytes[p + 2]) /
              255.0;
    }
    return out;
  } finally {
    scaled.dispose();
  }
}

double _windowedSsim(Float64List a, Float64List b, int w, int h) {
  const window = 8;
  const c1 = 0.01 * 0.01;
  const c2 = 0.03 * 0.03;

  var total = 0.0;
  var windows = 0;

  for (var y = 0; y + window <= h; y += window) {
    for (var x = 0; x + window <= w; x += window) {
      var sumA = 0.0, sumB = 0.0;
      for (var dy = 0; dy < window; dy++) {
        final row = (y + dy) * w + x;
        for (var dx = 0; dx < window; dx++) {
          sumA += a[row + dx];
          sumB += b[row + dx];
        }
      }
      const n = window * window;
      final meanA = sumA / n;
      final meanB = sumB / n;

      var varA = 0.0, varB = 0.0, cov = 0.0;
      for (var dy = 0; dy < window; dy++) {
        final row = (y + dy) * w + x;
        for (var dx = 0; dx < window; dx++) {
          final da = a[row + dx] - meanA;
          final db = b[row + dx] - meanB;
          varA += da * da;
          varB += db * db;
          cov += da * db;
        }
      }
      varA /= n - 1;
      varB /= n - 1;
      cov /= n - 1;

      total += ((2 * meanA * meanB + c1) * (2 * cov + c2)) /
          ((meanA * meanA + meanB * meanB + c1) * (varA + varB + c2));
      windows++;
    }
  }
  return windows == 0 ? 0.0 : total / windows;
}

/// Decodes PNG bytes.
Future<ui.Image> decodePng(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}
