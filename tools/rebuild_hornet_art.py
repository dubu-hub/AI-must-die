import argparse
from pathlib import Path
import re

import numpy as np
from PIL import Image, ImageDraw
import hornet_actions as actions
import hornet_locomotion as locomotion

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
REF = ROOT.parent / "丝之歌大黄蜂"
LANCZOS = Image.Resampling.LANCZOS


def read_plate(name):
    return Image.open(REF / name).convert("RGBA")


def fit(image, bounds):
    copy = image.copy()
    copy.thumbnail(bounds, LANCZOS)
    return copy


def preview_art():
    plate = read_plate("大黄蜂_正面透明.png")
    front = plate.crop(plate.getbbox())
    front.save(ASSETS / "characters/hornet.png", optimize=True)
    face = plate.crop((470, 58, 755, 484))
    head = Image.new("RGBA", (160, 160))
    bust = fit(face, (140, 145))
    head.alpha_composite(bust, ((160 - bust.width) // 2, 7))
    head.save(ASSETS / "ui/head_hornet.png")
    # Keep both horns within the short roster row even on narrow screens.
    strip = Image.open(ASSETS / "ui/scenery/moon.webp").convert("RGB")
    strip = strip.crop((530, 210, 1130, 370))
    strip = Image.blend(strip, Image.new("RGB", strip.size, (24, 13, 24)), .60).convert("RGBA")
    bust = fit(plate.crop((412, 50, 816, 588)), (205, 156))
    strip.alpha_composite(bust, (443 - bust.width // 2, 3))
    strip.save(ASSETS / "ui/lobby/hornet_strip.webp", lossless=True)


def needle_art():
    # The reference includes black margin around the blade. Trace its outer boundary
    # and the eye opening before rotating the texture into grip-track space.
    mask = Image.new("L", (90,590))
    draw = ImageDraw.Draw(mask)
    draw.ellipse((20,1,67,50),fill=255)
    draw.ellipse((29,9,59,39),fill=0)
    draw.polygon([(38,46),(49,46),(49,194),(52,212),(68,229),(64,309),(44,583),
                  (40,571),(17,252),(17,229),(34,211),(38,195)], fill=255)
    original = read_plate("苍白蜂钢织针.png")
    original.putalpha(Image.fromarray(np.minimum(np.asarray(mask),np.asarray(original.getchannel("A")))))
    original.save(ASSETS / "weapons/hornet.png")
    needle = fit(original.transpose(Image.Transpose.ROTATE_90), (320,52))
    for path in ["weapons/hornet_held.png","anim/hornet/basic_needle.png"]:
        needle.save(ASSETS/path)


def build_animations(selection):
    folder = ASSETS / "anim/hornet"
    resource = (folder / "hornet.tres").read_text(encoding="utf-8")
    clips = re.findall(r'"loop": (true|false), "name": &"(\w+)"', resource)
    tracks = {}
    for loop, name in clips:
        if selection == "locomotion" and name not in locomotion.CLIPS:
            continue
        if selection == "actions" and name in locomotion.CLIPS:
            continue
        count = len(re.findall(r'id="' + re.escape(name) + r'_\d+"', resource))
        height = 512 if name.startswith("rope_") else 256
        sheet = Image.new("RGBA", (1024, ((count + 3)//4)*height))
        track = []
        for i in range(count):
            phase = i / (count if loop == "true" else max(1, count-1))
            if name in locomotion.CLIPS:
                frame = locomotion.pose(name, phase)
                palm = locomotion.grip(name, phase)
            else:
                pose = actions.sample(name, phase)
                frame = actions.render(pose, phase)
                palm = actions.grip(pose, name, phase)
            sheet.alpha_composite(frame, (256*(i%4), height*(i//4)))
            track.extend(palm)
        sheet.save(folder / (name + ".webp"), lossless=True, method=5)
        tracks[name] = track

    # Merge just this character's selected tracks, including newly authored clips.
    path = ROOT / "scripts/weapon_tracks.gd"
    data = path.read_text(encoding="utf-8")
    start = data.index('"hornet": {', data.index('static var TRACKS'))
    end = data.index('\n    },', start)
    block = data[start:end]
    for name, values in tracks.items():
        entry = '"' + name + '": PackedInt32Array([' + ', '.join(map(str, values)) + ']),'
        pattern = r'"' + name + r'": PackedInt32Array\(\[[^\]]*\]\),'
        block, found = re.subn(pattern, entry, block)
        if not found:
            block += '\n        ' + entry
    path.write_text(data[:start] + block + data[end:], encoding="utf-8")


def front_idle():
    sheet = Image.new("RGBA", (2048, 2560))
    for i in range(20):
        sheet.alpha_composite(actions.front_frame(i/20), (512*(i%4), 512*(i//4)))
    sheet.save(ASSETS / "ui/idle/hornet_front.webp", lossless=True, method=5)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--locomotion", action="store_const", dest="selection", const="locomotion")
    group.add_argument("--actions", action="store_const", dest="selection", const="actions")
    selection = parser.parse_args().selection
    if selection is None:
        preview_art()
        needle_art()
    if selection != "locomotion":
        front_idle()
    build_animations(selection)
