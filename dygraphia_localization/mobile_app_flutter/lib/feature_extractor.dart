import 'dart:math';
import 'stroke_model.dart';

class LetterBox {
  final double minX;
  final double maxX;

  LetterBox(this.minX, this.maxX);

  double get center => (minX + maxX) / 2;
}

class HandwritingFeatures {

  final double baselineDeviation;
  final double boundaryViolationRatio;
  final double letterSpacingVariation;

  final List<StrokePoint> downsampled;
  final List<LetterBox> letters;

  final List<double> letterCenters;
  final List<double> gapLines;
  final List<double> spacings;

  final List<StrokePoint> violations;

  HandwritingFeatures({
    required this.baselineDeviation,
    required this.boundaryViolationRatio,
    required this.letterSpacingVariation,
    required this.downsampled,
    required this.letters,
    required this.letterCenters,
    required this.gapLines,
    required this.spacings,
    required this.violations,
  });
}

class FeatureExtractor {

  static HandwritingFeatures extract(
      List<StrokePoint> points,
      double canvasHeight,
      double canvasWidth) {

    if (points.isEmpty) {
      throw Exception("No handwriting points");
    }

    List<StrokePoint> sampled = _downsample(points, 3);

    double baselineY = canvasHeight * 0.75;

    // ------------------------
    // BASELINE DEVIATION
    // ------------------------

    List<double> deviations =
        sampled.map((p) => (p.y - baselineY).abs()).toList();

    double meanDev =
        deviations.reduce((a, b) => a + b) / deviations.length;

    double variance = deviations
            .map((d) => pow(d - meanDev, 2))
            .reduce((a, b) => a + b) /
        deviations.length;

    double baselineDeviation = sqrt(variance) / canvasHeight;

    // ------------------------
    // BOUNDARY VIOLATIONS
    // ------------------------

    double top = baselineY - 120;
    double bottom = baselineY + 40;

    List<StrokePoint> violations = [];

    for (var p in sampled) {
      if (p.y < top || p.y > bottom) {
        violations.add(p);
      }
    }

    double violationRatio =
        violations.length / sampled.length;

    // ------------------------
    // LETTER SEGMENTATION
    // ------------------------

    sampled.sort((a, b) => a.x.compareTo(b.x));

    List<LetterBox> letters = [];

    double threshold = 25;

    double start = sampled.first.x;

    for (int i = 0; i < sampled.length - 1; i++) {

      double gap = sampled[i + 1].x - sampled[i].x;

      if (gap > threshold) {

        letters.add(LetterBox(start, sampled[i].x));

        start = sampled[i + 1].x;
      }
    }

    letters.add(LetterBox(start, sampled.last.x));

    // ------------------------
    // LETTER CENTERS
    // ------------------------

    List<double> letterCenters =
        letters.map((l) => l.center).toList();

    // ------------------------
    // GAP LINES (visual lines)
    // ------------------------

    List<double> gapLines = [];

    for (int i = 0; i < letters.length - 1; i++) {

      double gapX =
          (letters[i].maxX + letters[i + 1].minX) / 2;

      gapLines.add(gapX);
    }

    // ------------------------
    // SPACING
    // ------------------------

    List<double> spacings = [];

    for (int i = 0; i < letterCenters.length - 1; i++) {

      spacings.add(letterCenters[i + 1] - letterCenters[i]);
    }

    double spacingVariation = 0;

    if (spacings.length > 1) {

      double mean =
          spacings.reduce((a, b) => a + b) / spacings.length;

      double varianceSpacing = spacings
              .map((s) => pow(s - mean, 2))
              .reduce((a, b) => a + b) /
          spacings.length;

      spacingVariation = sqrt(varianceSpacing) / mean;
    }

    return HandwritingFeatures(
      baselineDeviation: baselineDeviation,
      boundaryViolationRatio: violationRatio,
      letterSpacingVariation: spacingVariation,
      downsampled: sampled,
      letters: letters,
      letterCenters: letterCenters,
      gapLines: gapLines,
      spacings: spacings,
      violations: violations,
    );
  }

  static List<StrokePoint> _downsample(
      List<StrokePoint> pts, int step) {

    List<StrokePoint> out = [];

    for (int i = 0; i < pts.length; i += step) {
      out.add(pts[i]);
    }

    return out;
  }
}