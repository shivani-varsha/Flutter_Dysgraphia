import os
import cv2
import numpy as np
import joblib
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score

from feature_extraction import extract_features_from_points


def load_samples(data_dir):
    X, y = [], []

    for label_name, label in [("normal", 0), ("dysgraphia", 1)]:
        folder = os.path.join(data_dir, label_name)
        if not os.path.exists(folder):
            continue

        for file in os.listdir(folder):
            if file.endswith(".npy"):
                path = os.path.join(folder, file)
                arr = np.load(path)

                # reconstruct points list in same format
                class P:
                    def __init__(self, x, y, t, sid):
                        self.x = float(x)
                        self.y = float(y)
                        self.time = int(t)
                        self.stroke_id = int(sid)

                pts = [P(r[0], r[1], r[2], r[3]) for r in arr]

                feats = extract_features_from_points(pts)

                X.append([
                    feats["mirror_ratio"],
                    feats["stroke_deviation"],
                    feats["shape_similarity_deviation"],
                    feats["letter_alignment_error"],
                    feats["intra_word_spacing_var"],
                    feats["inter_letter_spacing_var"],
                    feats["writing_rhythm_irregularity"],
                ])
                y.append(label)

    return np.array(X), np.array(y)


def train_model(data_dir="../data", save_path="../rf_dysgraphia.pkl"):
    X, y = load_samples(data_dir)

    if len(X) < 10:
        raise ValueError("Need more images (at least ~10+) to train.")

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42
    )

    model = RandomForestClassifier(
        n_estimators=150,
        max_depth=8,
        random_state=42
    )
    model.fit(X_train, y_train)

    preds = model.predict(X_test)
    acc = accuracy_score(y_test, preds)

    joblib.dump(model, save_path)
    print("✅ Model trained and saved:", save_path)
    print("📌 Test Accuracy:", acc)


if __name__ == "__main__":
    train_model()
