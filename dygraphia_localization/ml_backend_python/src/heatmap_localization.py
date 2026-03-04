import numpy as np
import cv2


def generate_deviation_heatmap(
    points,
    w=512,
    h=512,
    sensitivity=8.0,
    radius=8,
    blur_ksize=41,
    min_threshold=0.03
):
    # ----------------------------
    # 1) White background
    # ----------------------------
    base = np.ones((h, w, 3), dtype=np.uint8) * 255

    # ----------------------------
    # 2) Notebook-style guidelines
    # ----------------------------
    left_margin = 30
    right_margin = w - 30

    # Baseline (main writing line)
    baseline_y = int(h * 0.75)

    # Middle line (x-height line)
    midline_y = int(h * 0.60)

    # Top line (ascender line)
    topline_y = int(h * 0.45)

    # Draw lines (soft colors)
    cv2.line(base, (left_margin, topline_y), (right_margin, topline_y), (230, 230, 255), 2)
    cv2.line(base, (left_margin, midline_y), (right_margin, midline_y), (220, 220, 220), 2)
    cv2.line(base, (left_margin, baseline_y), (right_margin, baseline_y), (200, 255, 200), 2)

    # Optional labels
    cv2.putText(base, "Top", (left_margin, topline_y - 10),
                cv2.FONT_HERSHEY_SIMPLEX, 0.5, (120, 120, 120), 1)

    cv2.putText(base, "Mid", (left_margin, midline_y - 10),
                cv2.FONT_HERSHEY_SIMPLEX, 0.5, (120, 120, 120), 1)

    cv2.putText(base, "Baseline", (left_margin, baseline_y - 10),
                cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 140, 0), 2)

    # ----------------------------
    # 3) Group strokes by stroke_id
    # ----------------------------
    strokes = {}
    for p in points:
        strokes.setdefault(p.stroke_id, []).append((int(p.x), int(p.y), p.time))

    # ----------------------------
    # 4) Draw handwriting strokes (black)
    # ----------------------------
    for sid, pts in strokes.items():
        pts = sorted(pts, key=lambda x: x[2])
        for i in range(len(pts) - 1):
            cv2.line(
                base,
                (pts[i][0], pts[i][1]),
                (pts[i + 1][0], pts[i + 1][1]),
                (0, 0, 0),
                4
            )

    # ----------------------------
    # 5) Heatmap intensity image
    # ----------------------------
    heat = np.zeros((h, w), dtype=np.float32)

    for sid, pts in strokes.items():
        pts = sorted(pts, key=lambda x: x[2])

        for i in range(1, len(pts) - 1):
            x1, y1 = pts[i - 1][0], pts[i - 1][1]
            x2, y2 = pts[i][0], pts[i][1]
            x3, y3 = pts[i + 1][0], pts[i + 1][1]

            v1 = np.array([x2 - x1, y2 - y1], dtype=np.float32)
            v2 = np.array([x3 - x2, y3 - y2], dtype=np.float32)

            n1 = np.linalg.norm(v1) + 1e-6
            n2 = np.linalg.norm(v2) + 1e-6

            cosang = np.dot(v1, v2) / (n1 * n2)
            cosang = np.clip(cosang, -1, 1)
            angle = np.arccos(cosang)

            # pi = straight, 0 = sharp turn
            intensity = float(abs(np.pi - angle)) * sensitivity

            if 0 <= x2 < w and 0 <= y2 < h:
                cv2.circle(heat, (x2, y2), radius, intensity, -1)

    # ----------------------------
    # 6) Normalize heat
    # ----------------------------
    heat = heat / (np.max(heat) + 1e-6)

    # ----------------------------
    # 7) Threshold low values
    # ----------------------------
    heat[heat < min_threshold] = 0

    # ----------------------------
    # 8) Blur for smooth zones
    # ----------------------------
    if blur_ksize % 2 == 0:
        blur_ksize += 1

    heat = cv2.GaussianBlur(heat, (blur_ksize, blur_ksize), 0)

    # ----------------------------
    # 9) Contrast boost
    # ----------------------------
    heat = np.power(heat, 0.4)

    # ----------------------------
    # 10) Convert to colormap
    # ----------------------------
    heat_img = (heat * 255).astype(np.uint8)
    heat_color = cv2.applyColorMap(heat_img, cv2.COLORMAP_JET)

    # ----------------------------
    # 11) Overlay heatmap on handwriting
    # ----------------------------
    overlay = cv2.addWeighted(base, 0.40, heat_color, 0.60, 0)

    return overlay
