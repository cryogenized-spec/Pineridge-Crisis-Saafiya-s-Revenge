"""Inspect pre-render output for alpha, fixed framing and labelled bearings.

Pixel QA is not artistic likeness certification. Astra's multiple-view inspection
still requires comparing against the approved user-supplied character illustration.
"""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

DIRECTIONS = [("S",90),("SW",135),("W",180),("NW",225),("N",270),("NE",315),("E",0),("SE",45)]
BODY_VIEWS = ["front","left","back","right"]

def frame(path, size):
    im = Image.open(path).convert("RGBA")
    assert im.size == size, (path, im.size, size)
    bbox = im.getchannel("A").getbbox()
    assert bbox and bbox[0]>=2 and bbox[1]>=2 and bbox[2] <= size[0]-2 and bbox[3] <= size[1]-2, (path,bbox)
    assert im.getchannel("A").getextrema()[1] >= 150, path
    return im

def contact_sheet(images, captions, columns, target):
    w,h=images[0].size
    p,band=16,28
    rows=(len(images)+columns-1)//columns
    dst=Image.new("RGB",(columns*(w+p)+p,rows*(h+band+p)+p),"#251a2b")
    canvas=ImageDraw.Draw(dst)
    for i,img in enumerate(images):
        x=p+(i%columns)*(w+p)
        y=p+(i//columns)*(h+band+p)
        canvas.rectangle((x-2,y-2,x+w+2,y+h+2),fill="#a388a6")
        dst.paste(img,(x,y),img)
        canvas.text((x+3,y+h+7),captions[i],fill="#f2dded")
    dst.save(target,quality=93)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--input",type=Path,required=True)
    parser.add_argument("--mode",choices=("qa","eight-way"),default="qa")
    o=parser.parse_args()
    meta=json.loads((o.input/"render-manifest.json").read_text())
    assert meta["status"].startswith("PROTOTYPE ONLY"),meta
    assert meta["mode"]==o.mode
    if o.mode=="qa":
        frames=[frame(o.input/("saafiya-fullbody-"+name+".png"),(480,720)) for name in BODY_VIEWS]
        assert ImageChops.difference(frames[0],frames[2]).getbbox(), "Front/back renders identical"
        contact_sheet(frames,[x.upper() for x in BODY_VIEWS],4,o.input/"QA-fullbody.jpg")
        top=frame(o.input/"saafiya-overhead-south.png",(meta["cell"],)*2)
        contact_sheet([top],["SOUTH / FRONT / OVERHEAD"],1,o.input/"QA-overhead.jpg")
    else:
        frames=[frame(o.input/("saafiya-"+name+".png"),(meta["cell"],)*2) for name,_ in DIRECTIONS]
        assert len({im.tobytes() for im in frames})==8,"Eight views not distinct"
        contact_sheet(frames,[f"{n} / {heading} deg" for n,heading in DIRECTIONS],4,o.input/"QA-eight-directions.jpg")
        # Reproducible, genuine eight-camera 3D sprite atlas in the established
        # 4-column x 2-row, 128px Godot cell arrangement. No mirror/rotate trick.
        cell = meta["cell"]
        atlas = Image.new("RGBA",(cell*4,cell*2),(0,0,0,0))
        for index, im in enumerate(frames):
            atlas.paste(im,((index%4)*cell,(index//4)*cell))
        atlas.save(o.input/"saafiya-turn-eight.png")
    print("SAAFIYA_PRERENDER_QA_PASS — geometry and alpha only; likeness not certified")

if __name__=="__main__":
    main()
