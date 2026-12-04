import sys
from PIL import Image
from app.inference import SkinModel

m = SkinModel()
print("classes:", m.classes)
for path in sys.argv[1:]:
    name = path.replace("\\", "/").split("/")[-1]
    im = Image.open(path).convert("RGB")
    w, h = im.size
    print(f"\n{name}  ({w}x{h})")
    print(f"{'zoom':<8}{'view':<9}" + "".join(f"{c[:7]:>9}" for c in m.classes))
    for s in (1.0, 0.85, 0.7, 0.55):
        cw, ch = int(w * s), int(h * s)
        l, t = (w - cw) // 2, (h - ch) // 2
        crop = im.crop((l, t, l + cw, t + ch))
        for view, v in (("whole", m.whole_probs(crop)), ("patches", m.patch_share(crop))):
            print(f"{s:<8}{view:<9}" + "".join(f"{x:>9.2f}" for x in v))