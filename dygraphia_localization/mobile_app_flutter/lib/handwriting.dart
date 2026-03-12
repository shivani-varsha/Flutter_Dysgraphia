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

class _HandwritingCanvasState extends State<HandwritingCanvas>
    with SingleTickerProviderStateMixin {

  List<StrokePoint> points = [];
  List<Offset?> drawPoints = [];

  HandwritingFeatures? analysis;

  int strokeId = 0;

  bool showVisualization = false;

  late AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  // -------------------------
  // DRAW EVENTS
  // -------------------------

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

  // -------------------------
  // CLEAR
  // -------------------------

  void _clear() {

    setState(() {

      points.clear();
      drawPoints.clear();
      analysis = null;
      showVisualization = false;
    });
  }

  // -------------------------
  // SUBMIT
  // -------------------------

  Future<void> _submit() async {

    final supabase = Supabase.instance.client;

    final features = FeatureExtractor.extract(
      points,
      context.size!.height,
      context.size!.width,
    );

    setState(() {
      analysis = features;
      showVisualization = true;
    });

    controller.forward(from: 0);

    
    await supabase.from('FinalDysgrahiaresult').upsert({
      'user_id': widget.userId,
      'baseline_deviation': features.baselineDeviation,
      'letter_spacing_variation': features.letterSpacingVariation,
      'boundary_violation_ratio': features.boundaryViolationRatio,
      'letter_size_variation': features.letterSizeVariation,
    }, onConflict: 'user_id');
  }

  // -------------------------
  // RESULT CARDS
  // -------------------------

  Widget _resultCard(String title, int percent, Color color) {

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [

          Text(
            "$percent%",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          )
        ],
      ),
    );
  }

  // -------------------------
  // UI
  // -------------------------

  @override
  Widget build(BuildContext context) {

    return Column(
      children: [

        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 10,
                  color: Colors.black12,
                )
              ],
            ),
            child: GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,

              child: AnimatedBuilder(
                animation: controller,
                builder: (_, __) {

                  return CustomPaint(
                    painter: _Painter(
                      drawPoints,
                      analysis,
                      showVisualization,
                      controller.value,
                    ),
                    size: Size.infinite,
                  );
                },
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        if (analysis != null)

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              _resultCard(
                "Baseline Stability",
                (100 * (1 - analysis!.baselineDeviation)).clamp(0, 100).toInt(),
                Colors.blue,
              ),

              _resultCard(
                "Spacing Consistency",
                (100 * (1 - analysis!.letterSpacingVariation)).clamp(0, 100).toInt(),
                Colors.orange,
              ),

              _resultCard(
                "Boundary Control",
                (100 * (1 - analysis!.boundaryViolationRatio)).clamp(0, 100).toInt(),
                Colors.green,
              ),
               _resultCard(
               "Letter Size Consistency",
                (100 * (1 - analysis!.letterSizeVariation)).clamp(0, 100).toInt(),
                 Colors.purple,
            ),
               _resultCard(
               "Stroke Smoothness",
                (100 * (1 - analysis!.strokeSmoothness)).clamp(0, 100).toInt(),
               Colors.teal,
      ),
            ],
          ),

        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            ElevatedButton(
              onPressed: _clear,
              child: const Text("Clear"),
            ),

            const SizedBox(width: 20),

            ElevatedButton(
              onPressed: _submit,
              child: const Text("Analyze"),
            ),
          ],
        ),

        const SizedBox(height: 20),
      ],
    );
  }
}

class _Painter extends CustomPainter {

  final List<Offset?> points;
  final HandwritingFeatures? analysis;
  final bool showVisualization;
  final double animation;

  _Painter(this.points, this.analysis, this.showVisualization, this.animation);

  @override
  void paint(Canvas canvas, Size size) {

    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final baselineY = size.height * 0.75;

    final baselinePaint = Paint()
      ..color = Colors.blue.withOpacity(0.6)
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      baselinePaint,
    );

    // Draw handwriting

    for (int i = 0; i < points.length - 1; i++) {

      if (points[i] != null && points[i + 1] != null) {

        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }

    if (!showVisualization || analysis == null) return;

    final red = Paint()
      ..color = Colors.red.withOpacity(animation)
      ..strokeWidth = 1.5;

    final green = Paint()
      ..color = Colors.green.withOpacity(animation)
      ..strokeWidth = 2;

    // Letter spacing lines

    for (double x in analysis!.gapLines) {

      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        red,
      );
    }

    // Spacing markers

    for (int i = 0; i < analysis!.letterCenters.length - 1; i++) {

      double x1 = analysis!.letterCenters[i];
      double x2 = analysis!.letterCenters[i + 1];

      canvas.drawLine(
        Offset(x1, baselineY - 120),
        Offset(x2, baselineY - 120),
        green,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}