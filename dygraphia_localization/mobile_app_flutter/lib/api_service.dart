import 'dart:convert';
import 'package:http/http.dart' as http;
import 'stroke_model.dart';
import 'feature_extractor.dart';

class ApiService {
  static const String baseUrl = "http://10.220.109.15:8000";

  // -----------------------------
  // Save Training Sample
  // -----------------------------
  static Future<Map<String, dynamic>> saveSample({
    required List<StrokePoint> points,
    required String label,
    required double canvasHeight,
    required double canvasWidth,
  }) async {
    final url = Uri.parse("$baseUrl/save_sample");

    // Extract features locally
    final features = FeatureExtractor.extract(
      points,
      canvasHeight,
      canvasWidth,
    );

    final body = jsonEncode({
      "label": label,
      "points": points.map((p) => p.toJson()).toList(),
      "features": {
        "baseline_deviation": features.baselineDeviation,
        "boundary_violation_ratio": features.boundaryViolationRatio,
        "letter_spacing_variation": features.letterSpacingVariation,
      }
    });

    final res = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: body,
    );

    if (res.statusCode != 200) {
      throw Exception("Save failed: ${res.body}");
    }

    return jsonDecode(res.body);
  }

  // -----------------------------
  // Analyze Handwriting
  // -----------------------------
  static Future<Map<String, dynamic>> analyze({
    required List<StrokePoint> points,
    required double canvasHeight,
    required double canvasWidth,
  }) async {
    final url = Uri.parse("$baseUrl/analyze");

    final features = FeatureExtractor.extract(
      points,
      canvasHeight,
      canvasWidth,
    );

    final body = jsonEncode({
      "points": points.map((p) => p.toJson()).toList(),
      "features": {
        "baseline_deviation": features.baselineDeviation,
        "boundary_violation_ratio": features.boundaryViolationRatio,
        "letter_spacing_variation": features.letterSpacingVariation,
      }
    });

    final res = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: body,
    );

    if (res.statusCode != 200) {
      throw Exception("Analyze failed: ${res.body}");
    }

    return jsonDecode(res.body);
  }
}