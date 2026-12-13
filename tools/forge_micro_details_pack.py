"""Small scenery. One mesh per GLB for direct MultiMesh instancing."""
from myth_mesh import Sculpt, math, PI

GOLD, RED, WOOD, BONE = "ffc157","fa403a","6d3928","ffefc8"
def ring(n):
    for i in range(n):
        a = 2*PI*i/n
        yield math.cos(a), math.sin(a)

def forge(name,skin):
    a = Sculpt(skin)
    b,r,o = a.box,a.rod,a.oval
    def pole(x,y,z,h,w,t="ffffff",s=None):
        r((x,y,z),(x,y+h,z),w,w if s is None else s,t,14)
    if name=="tea_table":
        pole(0,0,0,.61,.32,s=.21)
        pole(0,.61,0,.13,.78)
        o((0,.89,0),(.21,.18,.2),GOLD)
        r((0,.87,0),(.3,1,0),.074,.045,GOLD)
        pole(0,1,0,.08,.12,GOLD,.075)
        for x,z in ring(4):
            pole(x*.48,.74,z*.48,.115,.048,BONE,.083)
    elif name=="censer":
        o((0,.4,0),(.51,.33,.51))
        for x,z in ring(3):
            pole(x*.31,0,z*.31,.35,.068,GOLD)
            pole(x*.08,.69,z*.08,.44,.012,RED)
        pole(0,.61,0,.08,.39,GOLD,.44)
        for x in [-.51,.51]:
            o((x,.56,0),(.065,.22,.08),GOLD)
    elif name=="sword_rack":
        for x in [-.82,.82]:
            b((x,.55,0),(.12,1.1,.15),WOOD)
            b((x,.06,0),(.25,.12,.85),WOOD)
        for y in [.25,.84]:
            b((0,y,0),(1.8,.11,.12),WOOD)
        for x in [-.6,-.3,0,.3,.6]:
            b((x,.62,.12),(.09,.98,.05))
            b((x,1.11,.12),(.27,.05,.08),GOLD)
            pole(x,1.14,.12,.31,.04,RED)
    elif name=="wine_jars":
        for x,y,z in [(-.36,0,0),(.36,0,0),(0,0,.6),(0,.67,.19)]:
            o((x,y+.32,z),(.36,.33,.36),"a75a38")
            pole(x,y+.58,z,.12,.14,RED,.19)
    elif name=="lantern":
        pole(0,0,0,2.5,.06,WOOD)
        b((.33,2.43,0),(.88,.075,.08),WOOD)
        o((.56,1.94,0),(.35,.45,.35),RED)
        for y in [1.51,2.32]:
            pole(.56,y,0,.07,.21,GOLD)
        for y in [1.84,1.96,2.08]:
            b((.56,y,.351),(.22,.032,.018),GOLD)
        b((.56,1.96,.36),(.028,.39,.02),GOLD)
        pole(.56,1.21,0,.31,.03,RED)
    elif name=="chimes":
        pole(0,0,0,2.4,.04,WOOD)
        b((.32,2.37,0),(.76,.08,.08),WOOD)
        pole(.5,2.15,0,.23,.34,GOLD,.05)
        for i,(x,z) in enumerate(ring(6)):
            pole(.5+x*.25,1.27+.06*i,z*.25,.88-.06*i,.041)
    elif name=="stele":
        b((0,.14,0),(1.5,.28,.76))
        b((0,1.24,0),(1,2,.46))
        o((0,2.18,0),(.5,.32,.23))
        b((0,1.37,.232),(.072,1.42,.016),GOLD)
        b((0,1.83,.232),(.54,.075,.022),GOLD)
        for s in [-1,1]:
            r((0,1.45,.24),(s*.33,1,.24),.04,.01,GOLD)
    elif name=="steps":
        for i in range(3):
            for x in [-.47,.47]:
                b((x,.065*i+.065,i*.36),(.92,.13*(i+1),.36))
    elif name=="banner":
        pole(0,0,0,3,.055,WOOD)
        pole(0,3,0,.32,.12,GOLD,0)
        for i in range(16):
            b((.05+i*.103,2.26,0),(.104,1.18,.025),GOLD if i in [0,15] else RED)
            for s in [-1,1]:
                b((.05+i*.103,2.26+s*(.37-abs(7.5-i)*.045),.019),(.109,.06,.017),GOLD)
    elif name in ("tu_chi","huyet_sam","bang_lien","lotus"):
        tint = dict(tu_chi="d78bff",huyet_sam="ff393d",bang_lien="adfaff",lotus="ffaacc")[name]
        if name=="lotus":
            o((0,0,0),(.61,.035,.55),"45a84e")
        for x,z in ring(8):
            r((0,.02,0),(x*.35,.29,z*.35),.076,.01,"53d98d")
            o((x*.14,.36,z*.14),(.09,.17,.09),tint,8,5)
        pole(0,0,0,.51,.047,GOLD)
    elif name=="mushrooms":
        for i,(x,z) in enumerate(ring(4)):
            h = .18+i*.067
            pole(x*.21,0,z*.21,h,.042)
            o((x*.21,h,z*.21),(.15,.114,.15),"64ffdc",9,5)
    elif name=="moss_rocks":
        for i,(x,z) in enumerate(ring(5)):
            o((x*.43,.16,z*.43),(.25+i*.06,.17+i*.08,.32),n=7,m=4)
    elif name=="crystals":
        for i,(x,z) in enumerate(ring(5)):
            p = (x*.49,.4+i*.22,z*.49)
            r((0,0,0),p,.18,.11,n=6)
            r(p,(p[0]*1.23,p[1]+.3,p[2]*1.23),.11,0,n=6)
    elif name=="ribs":
        for j in range(6):
            o((0,.18,j*.46),(.25,.16,.32),BONE)
            for s in [-1,1]:
                p = (s*(.65+j*.08),.68,j*.46)
                r((0,.14,j*.46),p,.12,.09,BONE)
                r(p,(s*.58,1.6,j*.46),.09,0,BONE)
    elif name=="broken_sword":
        b((0,.4,0),(.19,.8,.07))
        b((0,.8,0),(.54,.08,.1),GOLD)
        pole(0,.84,0,.42,.061,WOOD)
    else:
        for x,z in ring(3):
            a.surface([(-x*.43,0,-z*.43),(x*.43,0,z*.43),(x*.43,.95,z*.43),(-x*.43,.95,-z*.43)],
                      [[0,1],[1,1],[1,0],[0,0]],[[0,1,2],[0,2,3]],"ffffff")
    a.save('details',name)

if __name__=='__main__':
    for skin,names in {
        "mossy_stone":"tea_table stele steps moss_rocks",
        "aged_bronze":"censer sword_rack chimes broken_sword",
        "beast_fur":"wine_jars lantern banner ribs",
        "crystal_ice":"bang_lien crystals mushrooms",
        "dragon_scales":"tu_chi lotus",
        "lava_crust":"huyet_sam",
        "spider_lily_card":"spider_lily",
        "spirit_herb_card":"herb"
    }.items():
        for name in names.split():
            forge(name,skin)
