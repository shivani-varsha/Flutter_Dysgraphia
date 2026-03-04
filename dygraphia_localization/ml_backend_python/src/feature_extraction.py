import numpy as np
import cv2
from skimage.morphology import skeletonize
from skimage.metrics import structural_similarity as ssim


def points_to_binary(points, w=512, h=512):
    img = np.ones((h, w), dtype=np.uint8) * 255

    strokes = {}
    for p in points:
        strokes.setdefault(p.stroke_id, []).append((int(p.x), int(p.y), p.time))

    for sid, pts in strokes.items():
        pts = sorted(pts, key=lambda x: x[2])
        for i in range(len(pts) - 1):
            cv2.line(img, (pts[i][0], pts[i][1]), (pts[i+1][0], pts[i+1][1]), 0, 4)

    _, binary = cv2.threshold(img, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)
    return binary


def mirror_ratio(binary):
    flipped = cv2.flip(binary, 1)
    score = ssim(binary, flipped)
    # high similarity means too symmetric (mirror-like)
    # convert to a ratio-like score
    return float(max(0, min(1, score)))


def stroke_deviation(binary):
    skel = skeletonize(binary.astype(bool))
    pts = np.column_stack(np.where(skel))

    if len(pts) < 10:
        return 0.0

    angles = []
    for i in range(1, len(pts)):
        dy = pts[i][0] - pts[i-1][0]
        dx = pts[i][1] - pts[i-1][1]
        angles.append(np.arctan2(dy, dx))

    return float(np.var(angles))


def shape_similarity_deviation(binary):
    # take contour variability
    contours, _ = cv2.findContours(binary, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if len(contours) < 2:
        return 0.0

    areas = [cv2.contourArea(c) for c in contours]
    return float(np.var(areas) / (np.mean(areas) + 1e-6))


def letter_alignment_error(binary):
    # baseline drift approximation
    ys, xs = np.where(binary > 0)
    if len(ys) < 10:
        return 0.0
    return float(np.std(ys) / (np.mean(ys) + 1e-6))


def spacing_variances(binary):
    # projection profile
    proj = np.sum(binary > 0, axis=0)
    gaps = (proj == 0).astype(np.uint8)

    # measure gap lengths
    gap_lengths = []
    count = 0
    for g in gaps:
        if g == 1:
            count += 1
        else:
            if count > 0:
                gap_lengths.append(count)
            count = 0

    if len(gap_lengths) < 2:
        return 0.0, 0.0

    gap_lengths = np.array(gap_lengths)

    # approximate: intra-word = smaller gaps, inter-letter = medium gaps
    intra = gap_lengths[gap_lengths < np.percentile(gap_lengths, 50)]
    inter = gap_lengths[gap_lengths >= np.percentile(gap_lengths, 50)]

    intra_var = float(np.var(intra)) if len(intra) > 1 else 0.0
    inter_var = float(np.var(inter)) if len(inter) > 1 else 0.0
    return intra_var, inter_var


def writing_rhythm_irregularity(points):
    # based on time gaps between consecutive points
    if len(points) < 10:
        return 0.0

    points_sorted = sorted(points, key=lambda p: p.time)
    times = np.array([p.time for p in points_sorted])

    diffs = np.diff(times)
    diffs = diffs[diffs > 0]

    if len(diffs) < 5:
        return 0.0

    return float(np.var(diffs))


def extract_features_from_points(points):
    binary = points_to_binary(points)

    mirror = mirror_ratio(binary)
    stroke_dev = stroke_deviation(binary)
    shape_dev = shape_similarity_deviation(binary)
    align_err = letter_alignment_error(binary)

    intra_var, inter_var = spacing_variances(binary)
    rhythm_var = writing_rhythm_irregularity(points)

    return {
        "mirror_ratio": round(mirror, 4),
        "stroke_deviation": round(stroke_dev, 4),
        "shape_similarity_deviation": round(shape_dev, 4),
        "letter_alignment_error": round(align_err, 4),
        "intra_word_spacing_var": round(intra_var, 4),
        "inter_letter_spacing_var": round(inter_var, 4),
        "writing_rhythm_irregularity": round(rhythm_var, 4),
    }
