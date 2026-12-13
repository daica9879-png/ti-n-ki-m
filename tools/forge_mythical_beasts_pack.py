"""Run after bake_micro_pbr_textures.py. Articulated animal parts pivot at their roots."""
from myth_mesh import Sculpt, PI, math

SKINS = dict(thanh_long="dragon_scales", bach_ho="beast_fur", chu_tuoc="lava_crust",
    huyen_vu="crystal_ice", cuu_vi="beast_fur", ky_lan="lava_crust",
    loi_ung="crystal_ice", linh_loc="beast_fur", nham_nguu="aged_bronze",
    cot_long="beast_fur", thao_thiet="mossy_stone", tien_hac="beast_fur", cam_ly="beast_fur")
GOLD,INK,RED,JADE = "ffbd46","202039","ed421c","52efbe"

def forge(name,skin):
    a = Sculpt(skin)
    o,r = a.oval,a.rod
    bird = name in ('tien_hac','chu_tuoc','loi_ung')
    dragon = name in ('thanh_long','cot_long')
    fish = name=='cam_ly'
    bull = name in ('nham_nguu','thao_thiet')
    turtle = name=='huyen_vu'
    deer = name=='linh_loc'
    tone = dict(linh_loc="91ccee",thao_thiet="943c55",cuu_vi="ffddbc",cam_ly="fff4d3",bach_ho="e4eeff").get(name,"ffffff")
    if dragon:
        for i in range(17):
            z = .92-i*.32
            h = 1.53+.22*math.sin(i*.54)
            w = .35-.015*i
            a.joint('coil_%02d'%i,(0,h,z))
            o((0,h,z),(w,w,.31),tone,12,7)
            r((0,h+w*.72,z),(0,h+w*1.7,z-.25),w*.37,0,GOLD if name=='thanh_long' else INK)
            if name=='cot_long' and i<12:
                for s in (-1,1):
                    r((0,h,z),(s*.49,h-.49,z-.19),.08,.015,"ebe0ce",7)
    elif bird or fish:
        o((0,1,0),(.42,.48,.98),tone,24,15)
        for s in (-1,1):
            a.joint("wing_l" if s<0 else "wing_r",(s*.27,1,0))
            span = .61 if fish else 1.85
            for j in range(11):
                z = .48-.088*j
                reach = span*(1-.004*j*j)
                r((s*.21,1,z),(s*reach,1+.12*math.sin(j*.42),z-.24-j*.044),.14,.015,
                  [tone,GOLD,RED][j%3] if name=='chu_tuoc' else (INK if j>6 else tone),10)
            if bird:
                a.joint('body')
                r((s*.11,.78,-.3),(s*.15,.55,-1.19),.045,.024,INK)
        a.joint('tail_0',(0,1,-.72))
        for j in range(-4,5):
            l = 2.6 if name=='chu_tuoc' else 1.46
            r((0,1,-.61),(0 if fish else j*.13,1+(j*.15 if fish else -.12),-l+abs(j)*.07),.145,.026,RED if fish else GOLD,10)
        a.joint('body')
        if fish:
            for s in (-1,1):
                for j in range(4):
                    o((s*.32,1.14,.56-j*.33),(.097,.218,.18),RED if j!=2 else GOLD,8,5)
        else:
            r((0,1,.46),(0,1.67,.89),.24,.127,tone,14)
    else:
        thick = .78 if bull or turtle else (.36 if deer else .49)
        o((0,1.05,0),(thick,.53,1.06),tone,20,12)
        for s in (-1,1):
            for end in (-1,1):
                x,z = s*thick*.75,end*.64
                a.joint('leg_%d_%d'%(s,end),(x,1.13,z))
                knee = z+.18*end
                o((x,.93,z),(thick*.46,.42,.32),tone)
                r((x,.95,z),(x,.52,knee),thick*.37,.108,tone)
                r((x,.52,knee),(x,.11,z),.11,.069,INK)
                o((x,.09,z+.05),(.135,.102,.21),GOLD if deer else INK,10,6)
        a.joint("body")
        r((0,1.05,.61),(0,1.68,.95),.4,.24,tone)
        if turtle:
            o((0,1.35,-.05),(.94,.65,1.21),INK,18,10)
            for i in range(8):
                t = i*PI/4
                o((.61*math.sin(t),1.75,.79*math.cos(t)),(.31,.186,.33),tone,9,5)
            r((0,1,-1),(.48,2.46,-1.42),.15,.092,JADE)
            o((.48,2.46,-1.29),(.15,.14,.29),JADE)
        elif name=='cuu_vi':
            for j in range(9):
                t = (j-4)*.346
                a.joint("tail_"+str(j),(0,1,-.81))
                x,y = math.sin(t),math.cos(t)
                r((0,1,-.81),(x,1+y,-1.76),.085,.235,tone)
                r((x,1+y,-1.76),(1.42*x,1+1.52*y,-2.05),.24,0,RED)
        else:
            a.joint('tail_0',(0,1.26,-.9))
            r((0,1.26,-.9),(.13,.84,-1.68),.095,.041,tone)
            o((.13,.83,-1.72),(.11,.12,.26),GOLD)
        a.joint('body')
        if name=='bach_ho' or bull:
            for s in (-1,1):
                o((s*thick,1.27,.57),(.136,.33,.39),GOLD)
                for j in range(6):
                    r((0,1.59,.55-.22*j),(s*thick,1,.59-.22*j),.082,.014,INK)
    y,z = (1,.82) if fish else (1.69,.96) if bird else (1.59,1.14)
    a.joint('head',(0,y,z))
    w = .24 if bird else (.57 if bull else .37)
    o((0,y,z),(w,w,.42),tone,16,10)
    if bird:
        r((0,y,z+.26),(0,y-.07,z+.91),.125,0,GOLD)
        o((0,y+.19,z),(.15,.1,.21),RED)
    elif not fish:
        o((0,y-.12,z+.31),(w*.73,.171,.27),tone)
        o((0,y-.05,z+.55),(.112,.061,.052),INK)
    for s in (-1,1):
        o((s*w*.74,y+.06,z+.26),(.073,.072,.081),INK,10,6)
        o((s*w*.76,y+.07,z+.313),(.042,.04,.041),GOLD,8,5)
        if bird or fish or turtle:
            continue
        r((s*w*.59,y+.17,z),(s*w*1.08,y+.54,z-.15),.151,0,tone)
        if dragon or deer or bull or name=='ky_lan':
            p = (s*(w+.38),y+.42,z-.24)
            r((s*w*.62,y+.2,z),p,.112,.073,GOLD)
            r(p,(s*(w+.54),y+.81,z-.46),.076,0,GOLD)
            if deer or dragon:
                r(p,(p[0],y+.83,z+.02),.053,0,GOLD)
        if name=='thao_thiet' or dragon:
            r((s*.19,y-.11,z+.39),(s*.24,y-.49,z+.46),.065,0,"fff3ac")
    count = a.save('beasts',name)
    assert 2500<=count<=8000,(name,count)

if __name__=='__main__':
    for name,skin in SKINS.items():
        forge(name,skin)
