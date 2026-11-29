"""Render the Jacobs pantry props, cabin inventory art and Saafiya’s accessory poses."""
from pathlib import Path
import sys


from render_environment import Model, Stage
from render_interiors import UNIT, jacobs_lower

sys.path.insert(0, str(Path(__file__).with_name("sprite_kit")))
from mesh import CELL, ROOT, Renderer, atlas
from people import person
from presets import GEAR, HERO, pose_hands


def chair():
    model = Model()
    model.box((0, 0, .45), (.48, .43, .07), "8b644d", .16)
    for x in [-.20, .20]:
        for y in [-.17, .17]:
            model.box((x, y, .23), (.056, .056, .46), "604738")
        model.box((x, .19, .66), (.055, .05, .52), "725340")
    model.box((0, .19, .85), (.443, .05, .09), "977157")
    model.box((0, .19, .66), (.41, .045, .07), "85604d")
    return model


def stiletto():
    model = Model()
    model.box((0, .30, 0), (.115, .46, .07), "2e2633", .25)
    model.box((0, .077, 0), (.27, .055, .066), "90746a", .52)
    model.box((0, .513, 0), (.134, .055, .069), "846f69", .52)
    model.ellipsoid((0, .30, .045), (.031, .12, .025), "623446")
    for y in [.14, .46]:
        model.ellipsoid((0, y, .047), (.028, .02, .015), "a99178")
    model.mesh([(-.057,.057,.002),(.057,.057,.002),(0,-.56,.008),(0,.057,.046)],
               [(0,2,3),(3,2,1),(0,1,2)], "aeb4bf", .78)
    return model


def pack():
    model = Model()
    model.box((0, 0, 0), (.38, .57, .12), "c8bcaa", .12)
    model.box((0, -.115, .061), (.37, .32, .006), "5b4453", .14)
    model.box((0, -.04, .067), (.28, .023, .003), "bd9c81", .14)
    model.box((0, .18, .063), (.27, .033, .002), "83715f")
    return model


def pillow_sack():
    model = Model()
    model.ellipsoid((0, .04, .08), (.26, .29, .14), "cec1aa")
    model.ellipsoid((.17, .22, .06), (.14, .13, .11), "b8a78f")
    model.tube((0, -.18, .085), (-.08, -.27, .11), .063, "afa08b")
    model.box((-.04, -.215, .14), (.12, .031, .018), "6a4d39")
    return model


if __name__ == "__main__":
    stage = Stage()
    ground = jacobs_lower()
    stage.render(ground.model, (1350, 759), 900 * UNIT, "environment/interiors/jacobs_ground.png")
    stage.render(chair(), (136, 136), 1.13, "props/rendered/jacobs_chair.png", focal_z=.43)
    stage.render(stiletto(), (128, 128), 1.22, "ui/inventory/stiletto.png", heading=28)
    stage.render(pack(), (128, 128), .84, "ui/inventory/cigarettes.png", heading=-22)
    stage.render(pillow_sack(), (128, 128), .86, "ui/inventory/pillow_sack.png", heading=14)
    renderer = Renderer()
    ready = pose_hands(GEAR[0], "ready")[0]
    poses = [(ready, (-.07, -.37, 1.22)), ((.24,-.11,1.05),(-.20,-.34,1.24)),
             ((.17,-.40,1.18),(-.24,-.08,.98))]
    frames = [renderer.render(person(HERO, hands=hands, layer="upper")) for hands in poses]
    frames.append(renderer.render(person(HERO, layer="upper")))
    atlas(frames, (CELL, CELL), len(frames)).save(ROOT / "assets/characters/sprite_kit/saafiya_offhand.png", optimize=True)
