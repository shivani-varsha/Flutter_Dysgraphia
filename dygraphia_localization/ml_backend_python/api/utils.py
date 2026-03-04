import numpy as np
import cv2
import base64


def strokes_to_image(strokes, width=900, height=700):
    """
    Convert stroke JSON points into an image.
    strokes: list of dicts [{x,y,time,stroke_id}, ...]
    """

    canvas = np.ones((height, width), dtype=np.uint8) * 255

    # group points by stroke_id
    stroke_map = {}
    for p in strokes:
        sid = p["stroke_id"]
        stroke_map.setdefault(sid, []).append(p)

    for sid, pts in stroke_map.items():
        pts = sorted(pts, key=lambda x: x["time"])
        for i in range(1, len(pts)):
            x1, y1 = int(pts[i - 1]["x"]), int(pts[i - 1]["y"])
            x2, y2 = int(pts[i]["x"]), int(pts[i]["y"])
            cv2.line(canvas, (x1, y1), (x2, y2), 0, 5)

    return canvas


def img_to_base64(img_bgr):
    """
    Convert BGR image → base64 string
    """
    _, buffer = cv2.imencode(".png", img_bgr)
    b64 = base64.b64encode(buffer).decode("utf-8")
    return b64
