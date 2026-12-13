"""Architectural assemblies in metres. Each named accessory keeps its local pivot."""
from math import cos, sin, tau
from myth_mesh import Sculpt

GOLD, JADE, DARK, RED = "ffcc67", "48ffd6", "59395a", "ff4823"

def ring(m, x, y, z, radius, width, color, steps=24):
    def at(i):
        a = tau*i/steps
        return (x+radius*cos(a), y+radius*sin(a), z)
    for i in range(steps):
        m.rod(at(i),at(i+1),width,width,color,6)

def roof(m,x,y,z,w,d):
    # Individual flared tile courses, mirrored about the ridge.
    for side in (-1,1):
        for i in range(25):
            t = i/12-1
            eave = (x+w*t,y+.76*t**4,z+d*side)
            peak = (x+w*t*.84,y+1.48+.38*t**4,z)
            m.rod(eave,peak,w/22,w/25,JADE if i%2 else "659ca0",7)
            if i%6==0:
                m.oval(eave,(.18,.18,.18),GOLD)
    m.rod((x-w,y+1.65,z),(x+w,y+1.65,z),.18,.18,GOLD)

def pavilion():
    m = Sculpt("red_cedar")
    m.box((0,.27,0),(8,.54,5))
    for x in (-3,3):
        for z in (-1.9,1.9):
            m.rod((x,.5,z),(x,5,z),.23,.18,RED)
            for y in (.65,4.3,4.8):
                m.rod((x,y,z),(x,y+.22,z),.38,.38,GOLD)
    m.joint("eaves")
    roof(m,0,5,0,4.8,3.1)
    roof(m,0,6.7,0,3,1.9)
    m.joint("bell")
    m.rod((0,4.2,0),(0,6.7,0),.045,.045,DARK)
    m.rod((0,2.4,0),(0,4.3,0),1.1,.6,GOLD,24)
    for h in (2.4,2.65,3.7):
        r = 1.18-(h-2.4)*.24
        m.rod((0,h,0),(0,h+.11,0),r,r,DARK,24)
    m.oval((0,2.3,0),(.24,.4,.24),GOLD)
    m.save("crossings","bell_house")

def wheel():
    m = Sculpt("red_cedar")
    for z in (-1.2,1.2):
        for s in (-1,1):
            m.rod((s*2.9,0,z),(0,4,z),.29,.19,DARK)
    m.rod((0,4,-1.6),(0,4,1.6),.35,.35,GOLD)
    m.joint("wheel",(0,4,0))
    for z in (-.72,.72):
        ring(m,0,4,z,3.6,.16,GOLD)
        ring(m,0,4,z,2.92,.08,JADE)
    for i in range(16):
        a = tau*i/16
        x,y = 3.64*cos(a),4+3.64*sin(a)
        m.rod((0,4,0),(x,y,0),.17,.115)
        m.rod((x,y,-.94),(x,y,.94),.27,.27,"feb377",6)
    m.save("crossings","waterwheel")

def foundry():
    m = Sculpt("forge_iron")
    for y,r,s,h in [(0,3.6,3.2,.8),(.8,2.6,1.6,2.2),(3,1.6,3.1,2),(5,3.26,3.26,.4)]:
        m.rod((0,y,0),(0,y+h,0),r,s,"ffffff",12)
    m.joint("plume")
    for side in (-1,1):
        for i in range(9):
            m.rod((side*1.2,3.2,0),(side*(3.3+i*.51),10-i*.49,-1),.49,.016,GOLD if i%2 else RED)
        m.rod((0,5.5,0),(side*1.82,9.4,0),.79,.01,RED)
    m.joint("ember",(0,7,0))
    ring(m,0,7,0,1.53,.14,GOLD)
    m.rod((0,5.8,0),(0,7,0),.01,.81,RED,6)
    m.rod((0,7,0),(0,8.2,0),.81,.01,GOLD,6)
    m.save("crossings","phoenix_forge")
    m = Sculpt("aged_bronze")
    m.rod((0,0,0),(0,1,0),1.16,.77,DARK)
    m.box((0,1.22,0),(2.6,.54,1.18))
    m.rod((1.3,1.24,0),(2.45,1.36,0),.38,.02)
    m.joint("hammer")
    m.box((-.65,1.82,0),(.64,.66,1.02),GOLD)
    m.rod((-.65,1.82,0),(1.45,1.82,.63),.12,.12,RED)
    m.joint("ingots")
    for i in range(3):
        m.box((-1.41,.13+i*.26,.83),(.86,.26,.52),GOLD)
    m.save("crossings","anvil")

def ferry():
    m = Sculpt("ghost_lacquer")
    for i in range(21):
        t = i/10-1
        w,y = 1.6*(1-.81*t*t),.42+1.23*t**4
        m.box((5*t,y,0),(.54,.84,2*w))
        for side in (-1,1):
            m.box((5*t,y+.52,w*side),(.55,.4,.14),GOLD)
    m.joint("canopy")
    for x in (-2,2):
        for z in (-1,1):
            m.rod((x,.7,z),(x,3.1,z),.1,.1,GOLD)
    roof(m,0,3,0,2.64,1.72)
    m.joint("oar")
    m.rod((2.4,2.2,0),(5,.4,2.5),.08,.12,GOLD)
    m.rod((5,.4,2.5),(5.5,0,3),.21,.25)
    m.joint("lamps")
    for x in (-4,4):
        m.rod((x,1,0),(x,3.4,0),.08,.08,GOLD)
        m.oval((x,3.5,0),(.44,.62,.44),JADE)
    m.save("crossings","soul_ferry")
    m = Sculpt("red_cedar")
    for i in range(20):
        m.box((0,4.18,i*.53-5), (4,.29,.51))
    m.joint("pilings")
    for i in (-4,0,4):
        for s in (-1,1):
            m.rod((s*1.78,0,i),(s*1.78,5,i),.21,.21,DARK)
            m.rod((s*1.78,4.84,i),(s*1.78,5,i),.26,.26,GOLD)
    m.joint("mooring")
    for i in range(4):
        m.rod((1.78,4.38+.12*i,4),(1.78,4.47+.12*i,4),.28,.28)
    m.save("crossings","pier")

def lantern(name,skin,count):
    m = Sculpt(skin)
    m.rod((0,0,0),(0,.27,0),.68,.46,GOLD,8)
    m.joint("cage")
    for i in range(count):
        x,z = .48*cos(tau*i/count),.48*sin(tau*i/count)
        m.rod((x,.18,z),(x*1.26,1.38,z*1.26),.044,.06,GOLD)
    m.rod((0,1.34,0),(0,1.85,0),.88,.12,GOLD,count)
    m.rod((0,1.8,0),(0,2.33,0),.19,.01,GOLD)
    m.joint("wick")
    m.oval((0,.82,0),(.44,.61,.44))
    m.save("crossings",name)

if __name__=="__main__":
    pavilion()
    wheel()
    foundry()
    ferry()
    lantern("jade_lamp","aged_bronze",6)
    lantern("fire_lamp","forge_iron",4)
    lantern("spirit_lamp","ghost_lacquer",8)
