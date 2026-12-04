"""Render overhead tool props and icon art in the campaign projection."""
from render_environment import Model, Stage


def crowbar():
    model = Model()
    points = [(-.03,-.58,.05),(-.03,.33,.05),(-.01,.52,.057),(.13,.59,.058),(.24,.48,.05)]
    for a, b in zip(points, points[1:]):
        model.tube(a,b,.036,"6d3941",.40)
    model.box((-.028,-.56,.052),(.10,.17,.057),"9f9397",.55)
    model.box((.22,.50,.05),(.053,.13,.073),"b4a6a2",.57)
    return model


def grinder():
    model = Model()
    model.ellipsoid((0,.06,.06),(.13,.34,.104),"e36d2c")
    model.box((0,.29,.063),(.19,.15,.16),"2b2630")
    model.box((0,.40,.05),(.24,.19,.13),"432f3c")
    model.box((0,.39,.13),(.17,.13,.015),"a34f30")
    model.tube((0,-.21,.055),(0,-.38,.055),.125,"8f8c93",.32)
    model.tube((0,-.38,.04),(0,-.38,.072),.24,"52515b",.31,32)
    model.tube((0,-.38,.075),(0,-.38,.085),.123,"b9aca1",.21)
    model.tube((.08,-.19,.06),(.29,-.25,.06),.043,"282631",.23)
    for y in [-.03,.02,.07,.12,.17]:
        model.box((.082,y,.135),(.038,.016,.010),"4a3034")
    return model


def battery():
    model = Model()
    model.box((0,0,.06),(.34,.47,.15),"2f2a32",.15)
    model.box((0,0,.137),(.25,.36,.047),"bd572e",.19)
    model.box((0,.12,.165),(.15,.047,.01),"dcaa78",.16)
    return model


def brick():
    model = Model()
    model.box((0,0,.08),(.43,.30,.18),"a46b57",.08)
    model.box((-.06,0,.173),(.26,.048,.009),"7d5147")
    return model


def dog(coat, face, small, stride, lift=0.0):
    model = Model()
    length = .83 if small else 1.05
    model.ellipsoid((0,0,.33),(.17,length*.34,.20),coat)
    model.ellipsoid((0,-length*.31,.37),(.143,.174,.159),face)
    model.ellipsoid((0,-length*.47,.313),(.099,.143,.076),face)
    for side in [-1,1]:
        for fore in [-1,1]:
            y=fore*.25
            model.tube((side*.103,y,.30),(side*.116,y+stride*side*fore,.083+max(0.0,lift*side*fore)),.048,coat)
        model.ellipsoid((side*.105,-length*.245,.492),(.041,.080,.095),face)
    model.tube((0,length*.29,.33),(.045,length*.48,.42),.040,face)
    return model


if __name__ == "__main__":
    stage = Stage()
    for title, prop, view in [("crowbar",crowbar(),1.52),("grinder",grinder(),1.17),("tool_battery",battery(),.67),
                              ("half_brick",brick(),.65)]:
        stage.render(prop,(128,128),view,f"ui/inventory/{title}.png",heading=30 if title != "half_brick" else 0)
    for i,(coat,face) in enumerate([("846243","44352c"),("393238","38232c"),("915956","6d4a4a"),("8a6748","735440"),
                                   ("38333b","6c4545"),("ded7c8","795e4d"),("e4d6c7","aa7956"),("604039","473135")]):
        for frame,stride in enumerate([0.0,.16,-.16]):
            stage.render(dog(coat,face,i>=5,stride),(96,96),1.55,f"characters/dogs/dog_{i}_{frame}.png",focal_z=.28)

    from render_environment import car
    for flag in ["bakkie", "k9"]:
        truck = car("security", "c1ccd5")
        truck.box((1.48,0,.826),(.61,1.0,.015),"365877",.37)
        for side in [-1, 1]:
            truck.box((-.12,side*.87,.59),(1.6,.034,.09),"456785",.27)
        if flag == "k9":
            truck.box((-1.43,0,1.04),(1.24,1.52,.62),"9facb8",.33)
            truck.box((-1.43,0,1.36),(1.13,1.41,.03),"6b8296",.22)
            for side in [-1,1]:
                truck.box((-1.49,side*.766,1.18),(.72,.016,.20),"364552",.13)
        for direction, angle in [("east", 0), ("west", 180)]:
            stage.render(truck,(288,136),5.74,f"environment/vehicles/police_{flag}_{direction}.png",focal_z=.48,heading=angle)
