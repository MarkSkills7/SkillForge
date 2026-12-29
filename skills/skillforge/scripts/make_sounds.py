"""Makes an original sound pack for a game out of a small JSON file. Nothing is sampled or copied:
every sound is calculated, so whoever runs this owns the result.

    python make_sounds.py my_game.json out_folder
    python make_sounds.py my_game.json out_folder --only Buy,Error

It writes one .wav per sound, and preview.html with a play button for each. Needs numpy.

The JSON file describes the voice of the game. Only "mood" is needed, the rest changes it:

    {
      "name": "Coral Kingdom",
      "mood": "crystal",              cute, arcade, crystal, wood, dark, scifi, metal or soft
      "seed": 7,                      another number gives another pack in the same mood
      "root": "D5",                   the note everything is tuned to; lower sounds bigger
      "scale": [0, 2, 4, 7, 9],       five steps in semitones: happy, sad, strange...
      "chord": [0, 2, 3],             which of those steps make the closing chord
      "partials": [[1, 1, 1], [2, 0.3, 2]],   the material: [times the note, loudness, how much faster it fades]
      "decay": 6,                     bigger is shorter and drier
      "bend": -5,                     semitones a note starts away from its pitch (negative glides up)
      "echo": 0.3,                    0 is dry, 0.5 is a cave
      "crush": 0,                     0, or bits (4 to 8) for an old console
      "sounds": {
        "Buy": [ {"notes": [0, 2, 5], "step": 0.06, "dur": 0.4} ],      replaces a sound
        "Splash": [ {"noise": [300, 2500, 500], "dur": 0.5} ]           or adds one
      }
    }

A sound is a list of layers that play together. Each layer is one of:

    {"notes": [0, 2, 4], "step": 0.05, "dur": 0.3}      steps of the scale, 5 is one octave up
    {"chord": true, "dur": 1}                           the closing chord
    {"noise": [500, 3000], "dur": 0.2, "width": 1}      wind, splash or crack, moving between tones in Hz
    {"thump": [200, 60], "dur": 0.15}                   a drum that falls from one tone to the other
    {"sparkle": 12, "dur": 0.8}                         that many tiny random high notes

and can also have "at" (start in seconds), "gain", "octave", "bend", "decay" and "attack".
"notes" can be a list of lists: the seed picks one.
"""
import argparse
import base64
import html
import json
import re
import sys
import wave
from pathlib import Path

try:
    import numpy as np
except ImportError:
    sys.exit("numpy is missing. Install it with:  python -m pip install numpy")

RATE = 44100


def series(kind, n=9):
    if kind == "square":
        return [[k, 1 / k, 1 + k * 0.05] for k in range(1, n * 2, 2)]
    if kind == "saw":
        return [[k, 1 / k, 1 + k * 0.08] for k in range(1, n + 1)]
    return [[k, 1 / k ** 2, 1 + k * 0.1] for k in range(1, n * 2, 2)]  # triangle


MOODS = {
    "cute": dict(root="C5", scale=[0, 2, 4, 7, 9], chord=[0, 2, 3], partials=[[1, 1, 1], [2, 0.22, 1.8], [3, 0.07, 3]], decay=9, bend=-5, echo=0.12, crush=0),
    "arcade": dict(root="C5", scale=[0, 4, 5, 7, 11], chord=[0, 1, 3], partials=series("square"), decay=8, bend=0, echo=0, crush=6),
    "crystal": dict(root="E5", scale=[0, 4, 6, 7, 11], chord=[0, 1, 3], partials=[[1, 1, 1], [2.76, 0.42, 1.7], [5.4, 0.18, 3], [8.93, 0.07, 5]], decay=4.5, bend=0, echo=0.34, crush=0),
    "wood": dict(root="G4", scale=[0, 2, 5, 7, 9], chord=[0, 2, 4], partials=[[1, 1, 1], [3.93, 0.32, 4], [9.5, 0.1, 9]], decay=13, bend=0, echo=0.08, crush=0),
    "dark": dict(root="A3", scale=[0, 3, 5, 7, 10], chord=[0, 1, 3], partials=[[1, 1, 1], [1.5, 0.3, 1.2], [2.01, 0.45, 1.5], [3.02, 0.22, 2]], decay=4, bend=2, echo=0.4, crush=0),
    "scifi": dict(root="D5", scale=[0, 2, 6, 7, 11], chord=[0, 3, 4], partials=[[1, 1, 1], [1.007, 0.7, 1], [2.51, 0.35, 2.2], [4.02, 0.15, 3]], decay=6, bend=12, echo=0.24, crush=0),
    "metal": dict(root="D4", scale=[0, 2, 3, 7, 8], chord=[0, 2, 3], partials=[[1, 1, 1], [1.41, 0.55, 1.2], [2.09, 0.5, 1.4], [2.56, 0.3, 1.8], [4.07, 0.2, 2.6]], decay=5, bend=0, echo=0.2, crush=0),
    "soft": dict(root="F4", scale=[0, 2, 4, 7, 11], chord=[0, 2, 3], partials=series("triangle", 4), decay=5, bend=-1, echo=0.28, crush=0),
}

# name: (loudness 0..1, layers). The names match Settings.Sounds in the kit; the rest is extra.
SOUNDS = {
    "Click": (0.42, [{"notes": [[3], [4], [5]], "dur": 0.09, "decay": 3}, {"noise": [3500, 1800], "dur": 0.02, "gain": 0.5}]),
    "Hover": (0.16, [{"notes": [[5], [7], [8]], "dur": 0.05, "decay": 3}]),
    "Tab": (0.34, [{"notes": [[2, 4], [3, 5], [0, 3]], "step": 0.035, "dur": 0.09, "decay": 2.4}]),
    "Open": (0.5, [{"notes": [[0, 2, 5], [0, 3, 5], [1, 3, 6]], "step": 0.04, "dur": 0.2, "decay": 1.4}, {"noise": [500, 3200], "dur": 0.18, "gain": 0.3, "attack": 0.05}]),
    "Close": (0.42, [{"notes": [[5, 2, 0], [5, 3, 0], [6, 3, 1]], "step": 0.035, "dur": 0.14, "decay": 1.8}, {"noise": [2600, 500], "dur": 0.16, "gain": 0.25}]),
    "Toast": (0.46, [{"notes": [[3, 5], [2, 6], [5, 8]], "step": 0.09, "dur": 0.4}]),
    "Error": (0.5, [{"notes": [[1, 0], [2, 0], [0, 0]], "step": 0.12, "dur": 0.22, "octave": -1, "decay": 1.2}, {"notes": [0], "at": 0.12, "dur": 0.2, "octave": -1, "bend": 1, "gain": 0.6}, {"thump": [170, 70], "dur": 0.12, "gain": 0.6}]),
    "Buy": (0.6, [{"noise": [7000, 5000], "dur": 0.05, "gain": 0.4}, {"notes": [[5, 8], [7, 10], [3, 8]], "step": 0.08, "dur": 0.5}, {"sparkle": 5, "dur": 0.35, "at": 0.1, "gain": 0.35}]),
    "Coins": (0.5, [{"notes": [[8, 10, 7, 9, 10, 12], [7, 8, 10, 8, 11, 12], [10, 9, 10, 8, 10, 13]], "step": 0.055, "dur": 0.2, "decay": 1.6}, {"noise": [6500, 8000], "dur": 0.3, "gain": 0.12}]),
    "Upgrade": (0.6, [{"notes": [[0, 2, 3, 5, 7], [0, 1, 3, 5, 8], [0, 3, 5, 8, 10]], "step": 0.065, "dur": 0.35}, {"noise": [400, 5000], "dur": 0.4, "gain": 0.22, "attack": 0.2}]),
    "Equip": (0.5, [{"thump": [320, 120], "dur": 0.07, "gain": 0.8}, {"noise": [2600, 1500], "dur": 0.04, "gain": 0.6}, {"notes": [[2, 5], [3, 5], [0, 5]], "at": 0.05, "step": 0.05, "dur": 0.2}]),
    "Drink": (0.55, [{"notes": [[0, 2, 1, 3], [2, 0, 3, 5], [1, 0, 2, 4]], "step": 0.1, "dur": 0.12, "bend": -9, "decay": 1.6}, {"sparkle": 7, "dur": 0.4, "at": 0.4, "gain": 0.4}]),
    "BoostEnd": (0.4, [{"notes": [[5, 3, 1], [7, 5, 2], [5, 2, 0]], "step": 0.12, "dur": 0.28, "bend": 1}]),
    "Delete": (0.5, [{"notes": [[5, 3, 1, -1], [6, 4, 2, 0], [5, 2, 0, -2]], "step": 0.055, "dur": 0.16, "bend": 3}, {"noise": [2200, 250], "dur": 0.35, "gain": 0.4}]),
    "EggShake": (0.42, [{"thump": [300, 170], "dur": 0.07}, {"noise": [1500, 900], "dur": 0.03, "gain": 0.6}]),
    "EggCrack": (0.65, [{"noise": [2400, 1500], "dur": 0.05}, {"noise": [3800, 1800], "dur": 0.05, "at": 0.05, "gain": 0.8}, {"noise": [1800, 600], "dur": 0.12, "at": 0.11}, {"thump": [240, 60], "dur": 0.2, "at": 0.1}]),
    "Reveal": (0.6, [{"notes": [[0, 3, 5, 8], [0, 2, 5, 7], [1, 3, 6, 8]], "step": 0.07, "dur": 0.5}, {"sparkle": 8, "dur": 0.5, "at": 0.15, "gain": 0.4}]),
    "RevealRare": (0.72, [{"noise": [300, 6000], "dur": 0.4, "gain": 0.3, "attack": 0.35}, {"notes": [[0, 2, 3, 5, 7, 8, 10], [0, 3, 5, 3, 5, 8, 10], [0, 1, 3, 5, 6, 8, 10]], "step": 0.075, "dur": 0.5}, {"chord": True, "at": 0.55, "dur": 1.5, "octave": 1}, {"thump": [140, 45], "at": 0.55, "dur": 0.35, "gain": 0.7}, {"sparkle": 16, "dur": 1.2, "at": 0.55, "gain": 0.4}]),
    # extra sounds, for your own scripts
    "PopUp": (0.52, [{"notes": [[3], [5], [2]], "dur": 0.16, "bend": -14, "decay": 1.6}, {"noise": [900, 2600], "dur": 0.05, "gain": 0.4}]),
    "LevelUp": (0.7, [{"notes": [[0, 2, 3, 5], [0, 3, 2, 5], [0, 1, 3, 5]], "step": 0.09, "dur": 0.3}, {"chord": True, "at": 0.36, "dur": 1.1, "octave": 1}, {"sparkle": 10, "dur": 0.8, "at": 0.36, "gain": 0.35}]),
    "Reward": (0.6, [{"notes": [[3, 5, 3, 5, 8], [5, 7, 5, 7, 10], [2, 3, 5, 3, 8]], "step": 0.08, "dur": 0.35}, {"sparkle": 9, "dur": 0.6, "at": 0.3, "gain": 0.4}]),
    "Countdown": (0.5, [{"notes": [0], "dur": 0.16, "decay": 1.4, "bend": 0}]),
    "Go": (0.62, [{"notes": [5], "dur": 0.5, "bend": 0}, {"chord": True, "dur": 0.6, "gain": 0.7}, {"thump": [180, 60], "dur": 0.2, "gain": 0.6}]),
    "Win": (0.72, [{"notes": [[0, 0, 0, 3], [3, 3, 3, 5], [0, 3, 0, 5]], "step": 0.12, "dur": 0.22, "decay": 1.3}, {"chord": True, "at": 0.48, "dur": 1.5}, {"notes": [8], "at": 0.48, "dur": 1.2}, {"sparkle": 14, "dur": 1.2, "at": 0.5, "gain": 0.3}]),
    "Lose": (0.55, [{"notes": [[5, 4, 2, 0], [3, 2, 1, 0], [5, 3, 1, -1]], "step": 0.17, "dur": 0.4, "octave": -1, "bend": 1}]),
    "Teleport": (0.6, [{"noise": [300, 5000, 800], "dur": 0.7, "gain": 0.6, "attack": 0.3}, {"notes": [[0, 3, 5, 8, 10, 13]], "step": 0.05, "dur": 0.3, "bend": -7}, {"sparkle": 10, "dur": 0.5, "at": 0.3, "gain": 0.4}]),
    "Whoosh": (0.45, [{"noise": [350, 2600, 500], "dur": 0.34, "attack": 0.12, "width": 1.3}]),
    "Magic": (0.5, [{"sparkle": 22, "dur": 0.9}, {"chord": True, "dur": 0.9, "gain": 0.4}]),
}


def hertz(name):
    m = re.fullmatch(r"([A-Ga-g])([#b]?)(-?\d)", name.strip())
    if not m:
        sys.exit(f'"root" is a note like C5 or F#4, not {name!r}')
    step = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[m[1].upper()] + {"": 0, "#": 1, "b": -1}[m[2]]
    return 440 * 2 ** ((step - 9) / 12 + int(m[3]) - 4)


class Voice:
    def __init__(self, spec):
        mood = spec.get("mood", "cute")
        if mood not in MOODS:
            sys.exit(f'there is no mood "{mood}". Moods: {", ".join(MOODS)}')
        v = {**MOODS[mood], **{k: spec[k] for k in ("root", "scale", "chord", "partials", "decay", "bend", "echo", "crush") if k in spec}}
        if len(v["scale"]) != 5:
            sys.exit('"scale" needs exactly five steps, such as [0, 2, 4, 7, 9]')
        self.rng = np.random.default_rng(int(spec.get("seed", 1)))
        # the seed moves everything a little that the file does not fix, so two games in one mood differ
        shake = lambda key, k: 1 if key in spec else 1 + self.rng.uniform(-k, k)
        self.root = hertz(v["root"]) * (1 if "root" in spec else 2 ** (self.rng.integers(-3, 4) / 12))
        self.partials = [[r, a * (shake("partials", 0.3) if i else 1), d * shake("partials", 0.2)] for i, (r, a, d) in enumerate(v["partials"])]
        self.scale, self.chord = v["scale"], v["chord"]
        self.decay, self.bend, self.echo, self.crush = v["decay"] * shake("decay", 0.2), v["bend"] * shake("bend", 0.3), v["echo"] * shake("echo", 0.3), int(v["crush"])

    def pitch(self, step, octave=0):
        return self.root * 2 ** (self.scale[step % 5] / 12 + step // 5 + octave)

    def tone(self, freq, dur, bend, decay, attack):
        t = np.arange(int(dur * RATE)) / RATE
        phase = 2 * np.pi * np.cumsum(freq * 2 ** (bend * np.exp(-t / 0.028) / 12)) / RATE
        out = np.zeros_like(t)
        for ratio, amp, fade in self.partials:
            if freq * ratio < 15000:  # nothing above what a sample can hold
                out += amp * np.sin(phase * ratio) * np.exp(-t * self.decay * decay * fade)
        return out * np.minimum(1, t / max(attack, 0.002)) * np.minimum(1, (dur - t) / 0.02)

    def noise(self, path, dur, width, attack):
        n = int(dur * RATE)
        t = np.arange(n) / n
        points = np.linspace(0, 1, len(path))
        center = np.exp(np.interp(t, points, np.log(path)))
        k = 2 * np.sin(np.pi * np.minimum(center, 7000) / RATE)
        low = band = 0.0
        damp = width
        source = self.rng.uniform(-1, 1, n)
        out = np.empty(n)
        for i in range(n):  # a filter that follows the path
            low += k[i] * band
            band += k[i] * (source[i] - low - damp * band)
            out[i] = band
        t *= dur
        return out * np.minimum(1, t / max(attack, 0.002)) * np.exp(-t * 3 / dur) * np.minimum(1, (dur - t) / 0.01) * 2

    def thump(self, start, end, dur):
        t = np.arange(int(dur * RATE)) / RATE
        phase = 2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t * 6 / dur)) / RATE
        return np.sin(phase) * np.exp(-t * 4 / dur) * np.minimum(1, t / 0.002) * np.minimum(1, (dur - t) / 0.01) * 1.4

    def layer(self, o, add):
        at, gain, dur, octave = o.get("at", 0), o.get("gain", 1), o.get("dur", 0.3), o.get("octave", 0)
        bend, decay, attack = o.get("bend", self.bend), o.get("decay", 1), o.get("attack", 0.002)
        if "notes" in o:
            notes = o["notes"]
            if isinstance(notes[0], list):
                notes = notes[self.rng.integers(len(notes))]
            for i, step in enumerate(notes):
                add(at + i * o.get("step", 0.08), gain * self.tone(self.pitch(step, octave), dur, bend, decay, attack))
        elif o.get("chord"):
            for i, k in enumerate([*self.chord, self.chord[0] + 5]):
                add(at + i * 0.012, gain * 0.55 * self.tone(self.pitch(k, octave), dur, 0, decay * 0.6, max(attack, 0.006)))
        elif "noise" in o:
            add(at, gain * self.noise(o["noise"], dur, o.get("width", 0.7), attack))
        elif "thump" in o:
            add(at, gain * self.thump(o["thump"][0], o["thump"][-1], dur))
        elif "sparkle" in o:
            for when in np.sort(self.rng.uniform(0, dur, o["sparkle"])):
                step = int(self.rng.integers(8, 16))
                f = self.pitch(step, octave)
                while f > 6500:
                    f /= 2
                add(at + when, gain * self.rng.uniform(0.35, 0.8) * self.tone(f, 0.22, 0, 2, 0.002))
        else:
            sys.exit(f"a layer needs notes, chord, noise, thump or sparkle: {o}")

    def make(self, loud, layers):
        pieces = []
        for o in layers:
            self.layer(o, lambda at, x: pieces.append((int(at * RATE), x)))
        out = np.zeros(max(a + len(x) for a, x in pieces) + int((0.05 + self.echo * 1.4) * RATE))
        for a, x in pieces:
            out[a:a + len(x)] += x
        if self.echo > 0.01:
            n = int((0.1 + self.echo * 1.6) * RATE)
            t = np.arange(n) / RATE
            room = np.random.default_rng(5).normal(0, 1, n) * np.exp(-t * 6 / (n / RATE)) * np.minimum(1, t / 0.012)
            size = 1 << int(np.ceil(np.log2(len(out) + n)))
            wet = np.fft.irfft(np.fft.rfft(out, size) * np.fft.rfft(room / np.sqrt(np.sum(room ** 2)), size), size)[:len(out)]
            out = out + wet * self.echo * 0.8
        if self.crush:
            held = np.repeat(out[::3], 3)[:len(out)]
            peak = np.max(np.abs(held)) or 1
            levels = 2 ** (self.crush - 1)
            out = np.round(held / peak * levels) / levels * peak
        out -= np.mean(out)
        # the same loudness for every sound of one kind: the loudest 50 ms decide, the peak stays under 0.9
        window = min(len(out), RATE // 20)
        rms = np.sqrt(np.max(np.convolve(out ** 2, np.ones(window) / window, "valid")))
        out *= loud * 0.42 / rms
        peak = np.max(np.abs(out))
        if peak > 0.9:
            out = np.tanh(out / peak * 1.6) / np.tanh(1.6) * 0.9
        # cut the silent end and fade the rest out
        end = np.nonzero(np.abs(out) > 0.0015)[0][-1] + 1
        out = out[:min(len(out), end + 200)]
        fade = min(len(out), 400)
        out[-fade:] *= np.linspace(1, 0, fade)
        return out


def write(path, x):
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def main():
    p = argparse.ArgumentParser(description="Makes an original sound pack. The JSON format is at the top of this file.")
    p.add_argument("spec", type=Path)
    p.add_argument("out", type=Path)
    p.add_argument("--only", help="names, separated by commas")
    a = p.parse_args()
    spec = json.loads(a.spec.read_text(encoding="utf-8-sig"))
    recipes = dict(SOUNDS)
    for name, layers in spec.get("sounds", {}).items():
        if not re.fullmatch(r"\w+", name):
            sys.exit(f'"{name}": use letters and digits for the name of a sound')
        recipes[name] = (recipes.get(name, (0.55,))[0], layers)
    only = a.only.split(",") if a.only else list(recipes)
    for name in only:
        if name not in recipes:
            sys.exit(f'there is no sound "{name}". Sounds: {", ".join(recipes)}')
    a.out.mkdir(parents=True, exist_ok=True)
    rows = []
    print(f"{'sound':14}{'seconds':>8}{'peak':>7}{'loud':>7}{'bright Hz':>11}")
    for i, (name, (loud, layers)) in enumerate(recipes.items()):
        if name not in only:
            continue
        # every sound has its own seed, so --only gives the same sound as the whole pack
        voice = Voice(spec)
        voice.rng = np.random.default_rng([int(spec.get("seed", 1)), i])
        x = voice.make(loud, layers)
        path = a.out / f"{name}.wav"
        write(path, x)
        power = np.abs(np.fft.rfft(x)) ** 2
        bright = np.sum(power * np.fft.rfftfreq(len(x), 1 / RATE)) / np.sum(power)
        print(f"{name:14}{len(x) / RATE:8.2f}{np.max(np.abs(x)):7.2f}{np.sqrt(np.mean(x ** 2)):7.3f}{bright:11.0f}")
        rows.append(f'<button onclick="this.firstElementChild.currentTime=0;this.firstElementChild.play()"><audio src="data:audio/wav;base64,{base64.b64encode(path.read_bytes()).decode()}"></audio>{name}</button>')
    title = html.escape(spec.get("name", "Sound pack"))
    (a.out / "preview.html").write_text(
        f'<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>{title}</title>'
        "<style>body{font:18px system-ui;background:#221a44;color:#fff;margin:24px;max-width:900px}div{display:grid;grid-template-columns:repeat(auto-fill,minmax(140px,1fr));gap:12px}"
        "button{font:inherit;font-weight:700;color:#fff;background:#8f4dff;border:0;border-radius:14px;padding:18px 8px;box-shadow:0 5px #5e23cf;cursor:pointer}button:active{transform:translateY(4px);box-shadow:0 1px #5e23cf}</style>"
        f"<h1>{title}</h1><div>{''.join(rows)}</div>", encoding="utf-8")
    print(f"\n{len(rows)} sounds in {a.out}. Open preview.html to hear them.")


if __name__ == "__main__":
    main()
