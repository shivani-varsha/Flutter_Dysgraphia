import numpy as np


def predict_from_features(features: dict, model=None):
    x = np.array([[
        features["mirror_ratio"],
        features["stroke_deviation"],
        features["shape_similarity_deviation"],
        features["letter_alignment_error"],
        features["intra_word_spacing_var"],
        features["inter_letter_spacing_var"],
        features["writing_rhythm_irregularity"],
    ]])

    # If model exists, use it
    if model is not None:
        pred = model.predict(x)[0]
        return "Dysgraphia Detected" if pred == 1 else "No Dysgraphia Detected"

    # fallback rule-based (if no model trained yet)
    mirror = features["mirror_ratio"]
    stroke = features["stroke_deviation"]
    rhythm = features["writing_rhythm_irregularity"]

    if mirror > 0.85 or (stroke > 0.06 and rhythm > 10000):
        return "Dysgraphia Detected"
    return "No Dysgraphia Detected"
