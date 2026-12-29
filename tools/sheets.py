"""PNG icons -> 1024x1024 sprite sheets, a preview image, and raw indexed data for pack.mjs."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "icons"
CELL, GRID = 128, 8
names = json.loads((ROOT / "names.json").read_text())
build = ROOT.parent / "build"
build.mkdir(exist_ok=True)


def load(name, size):
    """Resize with premultiplied alpha so edges stay clean."""
    a = np.asarray(Image.open(ROOT / "png" / f"{name}.png").convert("RGBA"), dtype=np.float32) / 255
    a[..., :3] *= a[..., 3:]
    chans = [np.asarray(Image.fromarray(a[..., i]).resize((size, size), Image.LANCZOS)) for i in range(4)]
    a = np.clip(np.stack(chans, -1), 0, 1)
    rgb = np.where(a[..., 3:] > 0.004, a[..., :3] / np.maximum(a[..., 3:], 0.004), 0.07)
    return Image.fromarray((np.clip(np.dstack([rgb, a[..., 3]]), 0, 1) * 255).round().astype(np.uint8), "RGBA")


per = GRID * GRID
for s in range((len(names) + per - 1) // per):
    sheet = Image.new("RGBA", (CELL * GRID, CELL * GRID), (0, 0, 0, 0))
    for i, name in enumerate(names[s * per:(s + 1) * per]):
        sheet.paste(load(name, CELL), (i % GRID * CELL, i // GRID * CELL))
    sheet.save(ROOT / f"sheet{s + 1}.png", optimize=True)
    q = sheet.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    pal = np.frombuffer(q.palette.tobytes(), np.uint8)
    pal = np.concatenate([pal, np.zeros(1024 - len(pal), np.uint8)])[:1024]
    (build / f"sheet{s + 1}.raw").write_bytes(pal.tobytes() + np.asarray(q, np.uint8).tobytes())

cols = 13
rows = (len(names) + cols - 1) // cols
size, gap = 132, 14
w, h = cols * (size + gap) + 60, rows * (size + gap) + 60
prev = Image.new("RGBA", (w, h), (233, 236, 248, 255))
for i, name in enumerate(names):
    ic = load(name, size)
    prev.alpha_composite(ic, (30 + i % cols * (size + gap), 30 + i // cols * (size + gap)))
prev.convert("RGB").save(ROOT / "preview.png", optimize=True)
print(len(names), "icons,", (len(names) + per - 1) // per, "sheets")
