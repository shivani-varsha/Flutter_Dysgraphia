import cv2
import numpy as np
from skimage.morphology import skeletonize, remove_small_objects


def preprocess_handwriting(img_path):
    """
    Input: handwriting image
    Output:
        gray: grayscale image
        binary: binarized ink mask (ink=1)
        clean: cleaned binary (ink=1)
        skeleton: skeleton (ink=1)
    """

    gray = cv2.imread(img_path, cv2.IMREAD_GRAYSCALE)
    if gray is None:
        raise ValueError("Image not found. Check path.")

    # resize for consistency
    gray = cv2.resize(gray, (900, 700))

    # denoise
    blur = cv2.GaussianBlur(gray, (5, 5), 0)

    # binarize: ink = white in output (1)
    _, binary = cv2.threshold(
        blur, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU
    )

    # convert to boolean mask
    mask = binary > 0

    # remove tiny noise blobs
    clean = remove_small_objects(mask, min_size=50)

    # skeletonize
    skeleton = skeletonize(clean)

    return gray, mask.astype(np.uint8), clean.astype(np.uint8), skeleton.astype(np.uint8)
