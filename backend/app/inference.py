import json
import os
from pathlib import Path

import numpy as np
import onnxruntime as ort
from PIL import Image

MODEL_DIR = Path(os.getenv("MODEL_DIR", Path(__file__).resolve().parents[2] / "ml" / "models"))
MEAN = np.array([0.485, 0.456, 0.406], dtype=np.float32)
STD = np.array([0.229, 0.224, 0.225], dtype=np.float32)

# first guesses, to calibrate later
NORMAL_MIN = 0.50   # "normal" must reach this, otherwise uncertain
PROBLEM_MIN = 0.35  # a problem must reach this, otherwise uncertain


class SkinModel:
    def __init__(self, model_dir: Path = MODEL_DIR):
        self.classes = json.load(open(model_dir / "classes.json"))
        self.sess = ort.InferenceSession(
            str(model_dir / "skin_classifier.onnx"),
            providers=["CPUExecutionProvider"],
        )

    @staticmethod
    def _prep(im: Image.Image) -> np.ndarray:
        a = np.asarray(im, dtype=np.float32) / 255.0
        return ((a - MEAN) / STD).transpose(2, 0, 1)

    def _probs(self, arrs: list) -> np.ndarray:
        x = np.stack(arrs).astype(np.float32)
        logits = self.sess.run(["logits"], {"image": x})[0]
        e = np.exp(logits - logits.max(axis=1, keepdims=True))
        return e / e.sum(axis=1, keepdims=True)

    def whole_probs(self, im: Image.Image) -> np.ndarray:
        im = im.resize((224, 224), Image.BILINEAR)
        return self._probs([self._prep(im)])[0]

    def patch_share(self, im: Image.Image, width=672, patch=224, n=4) -> np.ndarray:
        # keep the crop's aspect ratio (the oval crop is taller than wide)
        w, h = im.size
        height = max(patch, round(width * h / w))
        im = im.resize((width, height), Image.BILINEAR)
        xs = np.linspace(0, width - patch, n).astype(int)
        ys = np.linspace(0, height - patch, n).astype(int)
        corners = {(0, 0), (0, n - 1), (n - 1, 0), (n - 1, n - 1)}  # skip corners (background)
        arrs = [
            self._prep(im.crop((xs[j], ys[i], xs[j] + patch, ys[i] + patch)))
            for i in range(n) for j in range(n) if (i, j) not in corners
        ]
        pred = self._probs(arrs).argmax(axis=1)
        return np.bincount(pred, minlength=len(self.classes)) / len(arrs)

    def decide(self, combined: np.ndarray) -> str:
        top = int(combined.argmax())
        label = self.classes[top]
        if label == "normal":
            return label if combined[top] >= NORMAL_MIN else "uncertain"
        return label if combined[top] >= PROBLEM_MIN else "uncertain"

    def analyze(self, im: Image.Image) -> dict:
        im = im.convert("RGB")
        whole = self.whole_probs(im)
        share = self.patch_share(im)
        combined = (whole + share) / 2
        return {"whole": whole, "patches": share, "combined": combined,
                "decision": self.decide(combined)}