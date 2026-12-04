import sys
from PIL import Image
from app.inference import SkinModel

m = SkinModel()
print("classes:", m.classes, "\n")
print(f"{'file':<28}{'decision':<11}" + "".join(f"{c[:7]:>9}" for c in m.classes) + "   (whole | patches | combined)")
for path in sys.argv[1:]:
    r = m.analyze(Image.open(path))
    name = path.replace("\\", "/").split("/")[-1][:26]
    for key in ["whole", "patches", "combined"]:
        tag = r["decision"] if key == "combined" else ""
        print(f"{name if key=='whole' else '':<28}{tag:<11}" + "".join(f"{v:>9.2f}" for v in r[key]) + f"   {key}")
    print()