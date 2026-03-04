class StrokePoint {
  final double x;
  final double y;
  final int time;
  final int strokeId;

  StrokePoint({
    required this.x,
    required this.y,
    required this.time,
    required this.strokeId,
  });

  Map<String, dynamic> toJson() => {
        "x": x,
        "y": y,
        "time": time,
        "stroke_id": strokeId,
      };
}
