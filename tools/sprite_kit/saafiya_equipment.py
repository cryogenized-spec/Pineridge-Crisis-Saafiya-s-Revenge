"""Bake Saafiya's left-handed pistol and right-handed Bowie poses."""
from math import pi, sin

import numpy as np

from campaign_poses import crouch, gesture_art
from generate import SPRITES, save
from mesh import BODY_VIEW, CELL, Mesh, Renderer, atlas
from people import person, v
from presets import GEAR, HERO, POSE_NAMES, pose_hands


PISTOLS = (*GEAR[:2], GEAR[5])
RIGHT_OFFHAND = (.23, -.18, 1.16)
RIGHT_STANDALONE = (.20, -.30, 1.19)


def reflect_hand(point):
    return (-point[0], point[1], point[2])


def pistol_hands(gear, pose):
    grip, support = pose_hands(gear, pose)
    return (reflect_hand(support), reflect_hand(grip))


def add_bowie(model, hand, angle=0.0):
    """Add a polished, clip-point blade and brown laminate to a hand socket."""
    first = len(model.parts)
    model.bar("Laminate grip", (0, .025, .014), (.072, .15, .042), "392a2b", "Prop", "leather")
    model.bar("Laminate seam", (.009, .028, .036), (.014, .122, .006), "8d664e", "Prop", "fabric")
    model.bar("Guard", (0, -.061, .012), (.124, .026, .044), "ccc8c1", "Prop", "metal")
    # The clip and bright cutting bevel share the blade's upper ridge.
    outline = [
        (-.048, -.072, .016), (.043, -.072, .016), (.046, -.23, .015),
        (.021, -.303, .014), (-.018, -.342, .014), (-.037, -.246, .015),
        (-.034, -.163, .015), (-.011, -.084, .046), (-.014, -.218, .040),
    ]
    model.add("Steel face", (outline, [(0, 7, 8, 6), (6, 8, 5), (5, 8, 4),
              (7, 1, 2, 8)]), "a4b6c5", "Prop", "metal", smooth=False)
    model.add("Polished bevel", (outline, [(8, 2, 3, 4)]), "f1ebe2", "Prop", "metal", smooth=False)
    rotation = np.array([[np.cos(angle), -np.sin(angle), 0.0],
                         [np.sin(angle), np.cos(angle), 0.0], [0.0, 0.0, 1.0]])
    for part in model.parts[first:]:
        part.points = part.points @ rotation.T + hand


def render_equipment(renderer):
    for low in (False, True):
        def upper(hands):
            return person(HERO, layer="upper", pose=crouch(0, False, hands)) if low else person(HERO, hands=hands, layer="upper")

        stance = "crouch" if low else "standing"
        frames = [renderer.render(upper(pistol_hands(gear, pose)))
                  for gear in PISTOLS for pose in POSE_NAMES]
        save(atlas(frames, (CELL, CELL), 4), SPRITES / f"saafiya_left_pistol_{stance}.png")

        frames = []
        for gear in PISTOLS[:2]:
            for pose in ("ready", "recoil"):
                hands = (RIGHT_OFFHAND, pistol_hands(gear, pose)[1])
                frames.append(renderer.render(upper(hands)))
        frames.append(renderer.render(upper((RIGHT_STANDALONE, (-.24, -.08, .98)))))
        frames.append(renderer.render(upper(None)))
        for pose in ("ready", "recoil"):
            hands = (RIGHT_OFFHAND, pistol_hands(PISTOLS[2], pose)[1])
            frames.append(renderer.render(upper(hands)))
        save(atlas(frames, (CELL, CELL), 2), SPRITES / f"saafiya_right_offhand_{stance}.png")

    knife = Mesh()
    add_bowie(knife, v(0, 0, .05))
    save(renderer.render(knife, pixels=(96, 96), view=.56, focus=(0, -.10, .05)),
         SPRITES / "saafiya_bowie_held.png")

    for index, gear in enumerate((None, *PISTOLS)):
        hands = pistol_hands(gear, "ready") if gear else None

        def bowie(model, pose, sweep, progress):
            # Keep the empty hand or the pistol hand clear of the visible sweep.
            add_bowie(model, pose["hand.R"], -.2 + sweep * 1.55 + sin(pi * progress) * .32)

        gesture_art(renderer, "swipe", hands=hands, prop=bowie, output_name=f"bowie_swipe_{index}")


if __name__ == "__main__":
    render_equipment(Renderer())
