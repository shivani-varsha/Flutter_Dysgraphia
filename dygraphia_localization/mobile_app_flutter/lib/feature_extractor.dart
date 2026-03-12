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
  final double letterSizeVariation;
  final double strokeSmoothness;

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
    required this.letterSizeVariation,
    required this.downsampled,
    required this.letters,
    required this.letterCenters,
    required this.gapLines,
    required this.spacings,
    required this.violations,
    required this.strokeSmoothness,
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
// LETTER SIZE VARIATION
// ------------------------

  List<double> letterHeights = [];

  for (var letter in letters) {

    List<StrokePoint> letterPoints = sampled.where((p) =>
        p.x >= letter.minX && p.x <= letter.maxX).toList();

    if (letterPoints.isEmpty) continue;

    double minY = letterPoints.map((p) => p.y).reduce(min);
    double maxY = letterPoints.map((p) => p.y).reduce(max);

    double height = maxY - minY;

    letterHeights.add(height);
  }

  double letterSizeVariation = 0;

  if (letterHeights.length > 1) {

    double mean =
        letterHeights.reduce((a, b) => a + b) / letterHeights.length;

    double variance = letterHeights
        .map((h) => pow(h - mean, 2))
        .reduce((a, b) => a + b) / letterHeights.length;

    letterSizeVariation = sqrt(variance) / mean;
  }

  // ------------------------
// STROKE SMOOTHNESS
// ------------------------

 List<double> angleChanges = [];

for (int i = 0; i < sampled.length - 2; i++) {

  var p1 = sampled[i];
  var p2 = sampled[i + 1];
  var p3 = sampled[i + 2];

  double angle1 = atan2(p2.y - p1.y, p2.x - p1.x);
  double angle2 = atan2(p3.y - p2.y, p3.x - p2.x);

  double diff = (angle2 - angle1).abs();

  if (diff > pi) {
    diff = 2 * pi - diff;
  }

  angleChanges.add(diff);
}

double strokeSmoothness = 0;

if (angleChanges.length > 2) {

  double mean =
      angleChanges.reduce((a, b) => a + b) / angleChanges.length;

  double variance = angleChanges
      .map((a) => pow(a - mean, 2))
      .reduce((a, b) => a + b) / angleChanges.length;

  strokeSmoothness = sqrt(variance) / pi; // normalize
}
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
      letterSizeVariation: letterSizeVariation,
      strokeSmoothness: strokeSmoothness,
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