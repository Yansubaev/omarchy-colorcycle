#!/usr/bin/env python3
"""Download Canvas Cycle scenes and convert them into index.png + palette.png + scenes.json.
Usage: convert.py [raw_dir] [out_dir]   (defaults: ~/.local/share/colorcycle/{raw,scenes})"""
import json, re, sys, pathlib, subprocess, urllib.request

BASE_URL = "http://www.effectgames.com/demos/canvascycle/images/"
DATA = pathlib.Path.home() / ".local/share/colorcycle"

TITLES = {"V08AM":"Jungle Waterfall - Morning","V29":"Seascape - Day","V19":"Mountain Stream - Morning","V26SNOW":"Winter Forest - Snow","V08RAIN":"Jungle Waterfall - Rain","V14":"Mountain Storm - Day","V30":"Deep Forest - Day","V04":"Highland Ruins - Rain","V07":"Rough Seas - Day","V20":"Crystal Caves - Day","V05RAIN":"Haunted Castle Ruins - Rain","V08PM":"Jungle Waterfall - Night","V16RAIN":"Mirror Pond - Rain","V19AURA":"Mountain Stream - Night","CORAL":"Aquarius - Day","V15":"Harbor Town - Night","V30RAIN":"Deep Forest - Rain","V02":"Mountain Fortress - Dusk","V28":"Water City Gates - Fog","V29PM":"Seascape - Sunset","V16":"Mirror Pond - Morning","V01":"Island Fires - Dusk","V09":"Forest Edge - Day","V16PM":"Mirror Pond - Afternoon","V08":"Jungle Waterfall - Afternoon","V03":"Swamp Cathedral - Day","V05HAUNT":"Haunted Castle Ruins - Night","V10":"Deep Swamp - Day","V11AM":"Approaching Storm - Day","V13":"Pond Ripples - Dawn","V17":"Ice Wind - Day","V19PM":"Mountain Stream - Afternoon","V25HEAT":"Desert Heat Wave - Day","V27":"Magic Marsh Cave - Night","V29FOG":"Seascape - Fog"}
MAX_CYCLES = 16  # must match the shader

raw = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else DATA / "raw"
out = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else DATA / "scenes"
raw.mkdir(parents=True, exist_ok=True)
out.mkdir(parents=True, exist_ok=True)
for name in TITLES:
    f = raw / f"{name}.LBM.json"
    if not f.exists():
        print("downloading", name)
        with urllib.request.urlopen(BASE_URL + f"{name}.LBM.json", timeout=30) as r:
            f.write_bytes(r.read(8 << 20))
scenes = []
for name in TITLES:
    src = (raw / f"{name}.LBM.json").read_text()
    # The files are JS object literals: bare keys, single-quoted strings.
    d = json.loads(re.sub(r'([{,])\s*(\w+)\s*:', r'\1"\2":', src.replace("'", '"')))
    w, h = int(d["width"]), int(d["height"])
    pixels = bytes(d["pixels"])
    assert len(pixels) == w * h, name
    colors = (d["colors"] + [[0, 0, 0]] * 256)[:256]
    pal = bytes(min(255, max(0, int(c))) for rgb in colors for c in rgb)
    for data, size, fmt, fn in ((pixels, f"{w}x{h}", "gray", "index.png"), (pal, "256x1", "rgb", "palette.png")):
        subprocess.run(["magick", "-size", size, "-depth", "8", f"{fmt}:-", str(out / f"{name}.{fn}")], input=data, check=True)
    cycles = [[int(c["low"]), int(c["high"]), int(c["rate"]), int(c["reverse"])]
              for c in d.get("cycles", []) if c.get("rate") and c["high"] > c["low"]][:MAX_CYCLES]
    scenes.append({"name": name, "title": TITLES[name], "width": w, "height": h, "cycles": cycles})
(out / "scenes.json").write_text(json.dumps(scenes))
print(len(scenes), "scenes; max cycles", max(len(s["cycles"]) for s in scenes),
      "sizes", sorted({(s["width"], s["height"]) for s in scenes}))
