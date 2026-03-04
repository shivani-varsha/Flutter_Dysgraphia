import os
import numpy as np
import time
import random

# Each point = [x, y, time, stroke_id]
# We'll generate random stroke paths

def generate_sample(num_strokes=4, points_per_stroke=60, noise=2.0, chaotic=False):
    all_points = []
    t0 = int(time.time() * 1000)

    x, y = random.randint(50, 300), random.randint(50, 300)

    stroke_id = 0
    for _ in range(num_strokes):
        stroke_id += 1

        # random start shift
        x += random.randint(-30, 30)
        y += random.randint(-30, 30)

        for i in range(points_per_stroke):
            # Normal handwriting: smoother
            if not chaotic:
                dx = random.randint(-5, 5)
                dy = random.randint(-5, 5)

            # Dysgraphia-like: more chaotic
            else:
                dx = random.randint(-15, 15)
                dy = random.randint(-15, 15)

            x += dx
            y += dy

            # keep inside canvas range
            x = max(0, min(400, x))
            y = max(0, min(400, y))

            # time increases
            t = t0 + (stroke_id * 1000) + i * random.randint(5, 25)

            # add noise
            xn = x + np.random.randn() * noise
            yn = y + np.random.randn() * noise

            all_points.append([xn, yn, t, stroke_id])

    return np.array(all_points, dtype=np.float32)


def generate_dataset(
    out_dir="../data",
    normal_count=30,
    dysgraphia_count=30
):
    normal_dir = os.path.join(out_dir, "normal")
    dys_dir = os.path.join(out_dir, "dysgraphia")

    os.makedirs(normal_dir, exist_ok=True)
    os.makedirs(dys_dir, exist_ok=True)

    print("Generating NORMAL samples...")
    for i in range(normal_count):
        arr = generate_sample(
            num_strokes=random.randint(3, 6),
            points_per_stroke=random.randint(40, 80),
            noise=1.0,
            chaotic=False
        )
        np.save(os.path.join(normal_dir, f"normal_{i:03d}.npy"), arr)

    print("Generating DYSGRAPHIA samples...")
    for i in range(dysgraphia_count):
        arr = generate_sample(
            num_strokes=random.randint(4, 8),
            points_per_stroke=random.randint(40, 90),
            noise=3.0,
            chaotic=True
        )
        np.save(os.path.join(dys_dir, f"dys_{i:03d}.npy"), arr)

    print("\n✅ Dataset generated!")
    print("Saved to:", out_dir)
    print("Normal:", len(os.listdir(normal_dir)))
    print("Dysgraphia:", len(os.listdir(dys_dir)))


if __name__ == "__main__":
    generate_dataset()
