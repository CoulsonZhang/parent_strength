"""tools/v11/sheet.py <out.png> <shot names...>: put screenshots/r11 images side by side."""
import sys
from PIL import Image
ims = [Image.open(f"screenshots/r11/{n}.png").convert("RGB") for n in sys.argv[2:]]
ims = [i.resize((400, i.height*400//i.width)) for i in ims]
o = Image.new("RGB", (410*len(ims)-10, max(i.height for i in ims)), "white")
for n, i in enumerate(ims): o.paste(i, (n*410, 0))
o.save(sys.argv[1])
