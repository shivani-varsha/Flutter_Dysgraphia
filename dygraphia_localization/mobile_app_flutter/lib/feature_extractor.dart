import 'dart:math';
import 'stroke_model.dart';

class HandwritingFeatures {
  final double baselineDeviation;
  final double boundaryViolationRatio;
  final double letterSpacingVariation;

  HandwritingFeatures({
    required this.baselineDeviation,
    required this.boundaryViolationRatio,
    required this.letterSpacingVariation,
  });
}

class FeatureExtractor {

  static HandwritingFeatures extract(
    List<StrokePoint> points,
    double canvasHeight,
    double canvasWidth,
  ) {

    if (points.isEmpty) {
      return HandwritingFeatures(
        baselineDeviation: 0,
        boundaryViolationRatio: 0,
        letterSpacingVariation: 0,
      );
    }

    // ---------------------------------
    // 1️⃣ BASELINE DEVIATION
    // ---------------------------------

    double baselineY = canvasHeight * 0.75;

    List<double> deviations = [];

    for (var p in points) {
      deviations.add((p.y - baselineY).abs());
    }

    double meanDev = deviations.reduce((a, b) => a + b) / deviations.length;

    double variance = deviations
        .map((d) => pow(d - meanDev, 2))
        .reduce((a, b) => a + b) /
        deviations.length;

    double baselineDeviation = sqrt(variance) / canvasHeight;

    // ---------------------------------
    // 2️⃣ BOUNDARY VIOLATION
    // ---------------------------------

    double topLine = baselineY - 120;
    double bottomLine = baselineY + 40;

    int outsideCount = 0;

    for (var p in points) {
      if (p.y < topLine || p.y > bottomLine) {
        outsideCount++;
      }
    }

    double boundaryViolationRatio =
        outsideCount / points.length;

    // ---------------------------------
    // 3️⃣ LETTER SEGMENTATION (Simple Gap Method)
    // ---------------------------------

    List<StrokePoint> sortedPoints = [...points];
    sortedPoints.sort((a, b) => a.x.compareTo(b.x));

    List<double> letterCenters = [];

    double gapThreshold = 25; // tune this

    List<StrokePoint> currentLetter = [];

    for (int i = 0; i < sortedPoints.length - 1; i++) {
      currentLetter.add(sortedPoints[i]);

      double gap = sortedPoints[i + 1].x - sortedPoints[i].x;

      if (gap > gapThreshold) {
        letterCenters.add(_centerX(currentLetter));
        currentLetter = [];
      }
    }

    if (currentLetter.isNotEmpty) {
      letterCenters.add(_centerX(currentLetter));
    }

    // ---------------------------------
    // 4️⃣ SPACING VARIATION
    // ---------------------------------

    List<double> spacings = [];

    for (int i = 0; i < letterCenters.length - 1; i++) {
      spacings.add(letterCenters[i + 1] - letterCenters[i]);
    }

    double letterSpacingVariation = 0;

    if (spacings.length > 1) {
      double meanSpacing =
          spacings.reduce((a, b) => a + b) / spacings.length;

      double spacingVar = spacings
          .map((s) => pow(s - meanSpacing, 2))
          .reduce((a, b) => a + b) /
          spacings.length;

      double spacingStd = sqrt(spacingVar);

      letterSpacingVariation =
          spacingStd / (meanSpacing == 0 ? 1 : meanSpacing);
    }

    return HandwritingFeatures(
      baselineDeviation: baselineDeviation,
      boundaryViolationRatio: boundaryViolationRatio,
      letterSpacingVariation: letterSpacingVariation,
    );
  }

  static double _centerX(List<StrokePoint> pts) {
    double minX = pts.first.x;
    double maxX = pts.first.x;

    for (var p in pts) {
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
    }

    return (minX + maxX) / 2;
  }
}