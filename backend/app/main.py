import io
import os
import uuid
from datetime import datetime, timezone

import numpy as np
from fastapi import FastAPI, File, Form, UploadFile
from fastapi.responses import JSONResponse
from PIL import Image, ImageOps, UnidentifiedImageError

from app.inference import SkinModel
from app.recommendations import build_recommendations

MAX_BYTES = 10 * 1024 * 1024
MIN_SIDE = int(os.getenv("MIN_SIDE", "224"))   # the app sends >= 720 px; lower it only for tiny test photos
ALLOWED_TYPES = {"image/jpeg", "image/jpg", "image/png"}
ANGLES = ["front", "left", "right"]
PROBLEMS = ["acne", "spots", "wrinkles"]
DISCLAIMER = ("PeauScan n'est pas un dispositif médical et ne remplace pas l'avis "
              "d'un professionnel de santé.")

app = FastAPI(title="PeauScan API")
model = SkinModel()          # loaded once at startup


def error(status: int, code: str, message: str) -> JSONResponse:
    return JSONResponse(status_code=status, content={"error": {"code": code, "message": message}})


def level_of(score: int) -> str:
    return "low" if score < 34 else "moderate" if score < 67 else "high"


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/v1/scans")
async def create_scan(images: list[UploadFile] = File(...), angles: list[str] = Form(...)):
    if len(images) != 3 or sorted(angles) != sorted(ANGLES):
        return error(400, "invalid_request",
                     "Send exactly 3 images with angles front, left and right.")

    analyses = []
    for upload, angle in zip(images, angles):
        if upload.content_type not in ALLOWED_TYPES:
            return error(415, "unsupported_media", f"{angle}: only JPEG or PNG are accepted.")
        data = await upload.read()
        if len(data) > MAX_BYTES:
            return error(413, "image_too_large", f"{angle}: image is larger than 10 MB.")
        try:
            im = ImageOps.exif_transpose(Image.open(io.BytesIO(data))).convert("RGB")
        except (UnidentifiedImageError, OSError):
            return error(415, "unsupported_media", f"{angle}: file is not a readable image.")
        if min(im.size) < MIN_SIDE:
            return error(422, "image_too_small",
                         f"{angle}: shorter side is {min(im.size)} px, minimum is {MIN_SIDE}.")
        analyses.append((angle, model.analyze(im)))

    merged = np.mean([a["combined"] for _, a in analyses], axis=0)
    decision = model.decide(merged)
    status = "ok" if decision in PROBLEMS else decision      # "normal" or "uncertain"

    overall = {}
    for name in PROBLEMS:
        score = int(round(100 * float(merged[model.classes.index(name)])))
        overall[name] = {"level": level_of(score), "score": score, "count": None, "area_pct": None}

    recommendations, safety_notes = build_recommendations(status, overall)

    round3 = lambda v: [round(float(x), 3) for x in v]
    return {
        "scan_id": str(uuid.uuid4()),
        "created_at": datetime.now(timezone.utc).isoformat(),
        "status": status,
        "overall": overall,
        "images": [
            {"angle": angle, "overlay_url": None, "acne_boxes": [],
             "debug": {"classes": model.classes, "decision": a["decision"],
                       "whole": round3(a["whole"]), "patches": round3(a["patches"]),
                       "combined": round3(a["combined"])}}
            for angle, a in analyses
        ],
        "recommendations": recommendations,
        "safety_notes": safety_notes,
        "disclaimer": DISCLAIMER,
    }
