import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'stroke_model.dart';
import 'feature_extractor.dart';

class HandwritingCanvas extends StatefulWidget {
  final String? userId;

  const HandwritingCanvas({super.key, this.userId});

  @override
  State<HandwritingCanvas> createState() => _HandwritingCanvasState();
}

class _HandwritingCanvasState extends State<HandwritingCanvas> {
  List<StrokePoint> points = [];
  List<Offset?> drawPoints = [];
  int strokeId = 0;

  String resultText = "";
  bool loading = false;

  late String? deepLinkUserId;

  @override
  void initState() {
    super.initState();
    deepLinkUserId = widget.userId;
  }

  void _onPanStart(DragStartDetails details) {
    strokeId++;
    final pos = details.localPosition;

    points.add(
      StrokePoint(
        x: pos.dx,
        y: pos.dy,
        time: DateTime.now().millisecondsSinceEpoch,
        strokeId: strokeId,
      ),
    );

    drawPoints.add(pos);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final pos = details.localPosition;

    points.add(
      StrokePoint(
        x: pos.dx,
        y: pos.dy,
        time: DateTime.now().millisecondsSinceEpoch,
        strokeId: strokeId,
      ),
    );

    drawPoints.add(pos);
    setState(() {});
  }

  void _onPanEnd(DragEndDetails details) {
    drawPoints.add(null);
  }

  void _clear() {
    setState(() {
      points.clear();
      drawPoints.clear();
      strokeId = 0;
      resultText = "";
    });
  }

  // ===============================
  // UPSERT FUNCTION
  // ===============================

  Future<void> _submitToDatabase() async {
  final supabase = Supabase.instance.client;

  if (widget.userId == null || widget.userId!.isEmpty) {
    setState(() {
      resultText = "❌ No user_id from deep link.";
    });
    return;
  }

  setState(() => loading = true);

  try {
    final features = FeatureExtractor.extract(
      points,
      context.size!.height,
      context.size!.width,
    );

    await supabase.from('FinalDysgrahiaresult').upsert(
      {
        'user_id': widget.userId,
        'baseline_deviation': features.baselineDeviation,
        'letter_spacing_variation':
            features.letterSpacingVariation,
        'boundary_violation_ratio':
            features.boundaryViolationRatio,
        'letter_size_variation': 0,
        'shape_drawing_accuracy': 0,
        'stroke_smoothness': 0,
        'dysgraphia_type': "Not Determined",
      },
      onConflict: 'user_id',
    );

    setState(() {
      resultText = "✅ Handwriting features saved!";
    });
  } catch (e) {
    setState(() {
      resultText = "❌ Database error: $e";
    });
  } finally {
    setState(() => loading = false);
  }
}

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: Container(
              color: Colors.white,
              child: CustomPaint(
                painter: _HandwritingPainter(drawPoints),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        if (loading) const LinearProgressIndicator(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: _clear,
              child: const Text("Clear"),
            ),
            const SizedBox(width: 20),
            ElevatedButton(
              onPressed: _submitToDatabase,
              child: const Text("Submit"),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(resultText),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _HandwritingPainter extends CustomPainter {
  final List<Offset?> points;

  _HandwritingPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final baselineY = size.height * 0.75;

    final baselinePaint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      baselinePaint,
    );

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}