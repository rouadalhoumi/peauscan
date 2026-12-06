import json
from pathlib import Path

# utf-8 is explicit: the file contains French accents
RULES = json.loads((Path(__file__).parent / "rules.json").read_text(encoding="utf-8"))

# status "normal": also show the light tip of the top problem if its score reaches this
# (first guess; set to 101 to switch the tip off)
LOW_TIP_MIN = 20


def _entry(problem: str, level):
    rule = RULES["problems"][problem][level or "default"]
    return {
        "problem": problem,
        "level": level,
        "ingredients": rule["ingredients"],
        "routine": rule["routine"],
        "advice": rule["advice"],
        "see_professional": rule.get("see_professional", False),
    }


def build_recommendations(status: str, overall: dict):
    """Return (recommendations, safety_notes) for a scan.

    ok        -> one entry per problem at level moderate or high, highest score first
    normal    -> maintenance routine, plus a light tip if the top problem is low but >= LOW_TIP_MIN
    uncertain -> nothing (the app asks for new photos)
    """
    recs = []
    if status == "ok":
        ranked = sorted(overall.items(), key=lambda kv: kv[1]["score"], reverse=True)
        recs = [_entry(p, i["level"]) for p, i in ranked if i["level"] in ("moderate", "high")]
    elif status == "normal":
        recs.append(_entry("normal", None))
        top, info = max(overall.items(), key=lambda kv: kv[1]["score"])
        if info["level"] == "low" and info["score"] >= LOW_TIP_MIN:
            recs.append(_entry(top, "low"))
    return recs, (RULES["safety_notes"] if recs else [])
