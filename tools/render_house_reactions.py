"""Render the Jacobs house surrender poses and Saafiya's recovery steps."""
from math import pi, sin
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from render_crowd_reactions import CELL, OUT, REST, capture, crowd, draw_pose

sys.path.insert(0, str(Path(__file__).with_name("sprite_kit")))
from mesh import BODY_VIEW, Renderer
from people import joints, person
from presets import HERO


def write_atlas(frames, path):
    width, height = frames[0].size
    sheet = Image.new("RGBA", (width * 4, height * 3))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i % 4 * width, i // 4 * height))
    sheet.save(path, optimize=True)


def surrender(index):
    resting = np.array(REST)
    lifted = resting.copy()
    lifted[6:] = [(-.35, -.06, 1.52), (-.33, -.13, 1.78),
                  (.35, -.06, 1.52), (.33, -.13, 1.78)]
    frames = []
    for frame in range(12):
        if frame <= 6:
            phase = frame / 6
            stretch = phase * phase * (3 - 2 * phase)
            pose = resting + (lifted - resting) * stretch
        else:
            pose = lifted.copy()
            step = sin((frame - 7) * pi / 2) * .17
            for side, knee, foot in [(-1, 2, 3), (1, 4, 5)]:
                pose[knee, 1] += side * step * .42
                pose[foot, 1] += side * step
        draw_pose(index, pose)
        frames.append(capture())
    write_atlas(frames, OUT / "reactions" / f"house_yield_{index:02d}.png")


def shove(index):
    frames = []
    for frame in range(12):
        extension = sin(frame / 11 * pi)
        pose = np.array(REST)
        pose[1, 1] -= extension * .12
        for sign, elbow, hand in [(-1, 6, 7), (1, 8, 9)]:
            pose[elbow] += np.array((sign * .03, -.19, .17)) * extension
            pose[hand] += np.array((-sign * .07, -.50, .38)) * extension
        draw_pose(index, pose)
        frames.append(capture())
    write_atlas(frames, OUT / "reactions" / f"house_shove_{index:02d}.png")


def stagger(renderer, direction, label):
    frames = []
    cell = 176
    for frame in range(12):
        progress = frame / 11
        motion = sin(progress * pi) ** 1.15
        step = direction * sin(progress * 2 * pi) * .19 * motion
        lean = direction * motion * .29
        dip = motion * .14
        pose = joints(HERO)
        pose["lean"] += lean
        pose["bob"] -= dip
        pose["head"][1:] += (-lean, -dip)
        pose["hips"][2] -= dip
        for side, suffix in [(1, "R"), (-1, "L")]:
            pose[f"hip.{suffix}"][2] -= dip
            pose[f"knee.{suffix}"][1:] += (side * step * .55 - dip * .45, -dip * .50)
            pose[f"ankle.{suffix}"][1] += side * step
            pose[f"shoulder.{suffix}"][1:] += (-lean, -dip)
            pose[f"elbow.{suffix}"] += (side * motion * .12, -lean * 1.11, -dip)
            pose[f"hand.{suffix}"] += (side * motion * .21, -lean * 1.47, motion * .12)
        frames.append(renderer.render(person(HERO, pose=pose), pixels=(cell, cell), view=BODY_VIEW * cell / 128))
    write_atlas(frames, OUT / "sprite_kit" / f"saafiya_stagger_{label}.png")


if __name__ == "__main__":
    crowd["cam"].SetParallelScale(.65 * CELL / 128)
    crowd["win"].SetSize(240, 240)
    for look in [0, 2, 4, 6, 7, 9]:
        surrender(look)
        if look != 4:
            shove(look)
    renderer = Renderer()
    stagger(renderer, 1, "forward")
    stagger(renderer, -1, "backward")
