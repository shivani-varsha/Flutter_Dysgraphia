from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional
import os
import time
import base64
import joblib
import numpy as np
import cv2

from src.feature_extraction import extract_features_from_points
from src.heatmap_localization import generate_deviation_heatmap
from src.predict import predict_from_features

MODEL_PATH = "rf_dysgraphia.pkl"

app = FastAPI(title="Dysgraphia Localization Backend")

# allow flutter access
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # for testing
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# -------------------------
# DATA SCHEMAS
# -------------------------
class StrokePoint(BaseModel):
    x: float
    y: float
    time: int
    stroke_id: int


class SaveRequest(BaseModel):
    label: str  # "normal" or "dysgraphia"
    points: List[StrokePoint]


class AnalyzeRequest(BaseModel):
    points: List[StrokePoint]


# -------------------------
# MODEL LOADING (SAFE)
# -------------------------
model = None
if os.path.exists(MODEL_PATH):
    try:
        model = joblib.load(MODEL_PATH)
        print("✅ Model loaded:", MODEL_PATH)
    except Exception as e:
        print("⚠️ Model exists but could not load:", e)
        model = None
else:
    print("⚠️ Model not found. Prediction will use rule-based fallback.")


# -------------------------
# HELPERS
# -------------------------
def ensure_dirs():
    os.makedirs("data/normal", exist_ok=True)
    os.makedirs("data/dysgraphia", exist_ok=True)


def points_to_image(points, w=512, h=512):
    """Convert stroke points into a white image with black ink."""
    img = np.ones((h, w), dtype=np.uint8) * 255

    # group by stroke_id
    strokes = {}
    for p in points:
        strokes.setdefault(p.stroke_id, []).append((int(p.x), int(p.y)))

    for sid, pts in strokes.items():
        for i in range(len(pts) - 1):
            cv2.line(img, pts[i], pts[i + 1], 0, 4)

    return img


# -------------------------
# ENDPOINT: SAVE TRAINING SAMPLE
# -------------------------
@app.post("/save_sample")
def save_sample(req: SaveRequest):
    ensure_dirs()

    label = req.label.lower().strip()
    if label not in ["normal", "dysgraphia"]:
        return {"error": "label must be normal or dysgraphia"}

    ts = int(time.time() * 1000)
    filename = f"{label}_{ts}.png"
    filepath = os.path.join("data", label, filename)

    img = points_to_image(req.points)
    cv2.imwrite(filepath, img)

    # also save raw JSON
    json_path = filepath.replace(".png", ".npy")
    np.save(json_path, np.array([[p.x, p.y, p.time, p.stroke_id] for p in req.points]))

    return {"status": "saved", "filename": filename}


# -------------------------
# ENDPOINT: ANALYZE
# -------------------------
@app.post("/analyze")
def analyze(req: AnalyzeRequest):
    pts = req.points

    # features
    feats = extract_features_from_points(pts)

    # prediction
    pred_label = predict_from_features(feats, model=model)

    # heatmap
    heatmap_img = generate_deviation_heatmap(pts)

    # encode heatmap
    _, buf = cv2.imencode(".png", heatmap_img)
    heatmap_b64 = base64.b64encode(buf).decode("utf-8")

    return {
        "prediction": pred_label,
        "features": feats,
        "heatmap_base64": heatmap_b64
    }
