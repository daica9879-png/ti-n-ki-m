"""Thanh Liên. Metres, Y up. Bake lake_* in bake_micro_pbr_textures first."""
from math import sin, cos, pi, tau
from random import Random
import numpy as np
from myth_mesh import Sculpt

rng = Random(1806)
rand = rng.uniform
V = np.array
UP = V([0.,1.,0.])
gold, red, ebony = 'ffcb69','ff5635','643b39'

def radial(angle):
    return V([sin(angle),0.,cos(angle)])

def grid(m, rows, cols, point, tint, flip=False):
    verts,uv,faces=[],[],[]
    for j in range(rows+1):
        for i in range(cols+1):
            verts.append(point(i/cols,j/rows))
            uv.append([i/cols,j/rows])
            if j<rows and i<cols:
                a = j*(cols+1)+i
                faces.extend([[a,a+1,a+cols+1],[a+1,a+cols+2,a+cols+1]])
    m.surface(verts,uv,np.array(faces)[:,::-1] if flip else faces,tint)

def tube(m,points,radii,tint,sides=8):
    p=np.asarray(points)
    frames=[]
    axis=V([0.,0.,1.])
    for i in range(len(p)):
        d=p[min(i+1,len(p)-1)]-p[max(i-1,0)]
        d=d/np.linalg.norm(d)
        axis=axis-d*(axis@d)
        if np.linalg.norm(axis)<.001:
            axis=V([1.,0.,0.])
        axis=axis/np.linalg.norm(axis)
        frames.append((axis,np.cross(d,axis)))
    def point(u,v):
        i=round(v*(len(p)-1))
        a,b=frames[i]
        return p[i]+radii[i]*(a*cos(tau*u)+b*sin(tau*u))
    grid(m,len(p)-1,sides,point,tint)

def corners(k):
    return radial((k-.5)*pi/3),radial((k+.5)*pi/3)

def roof():
    m=Sculpt('lake_slate')
    for k in range(6):
        a,b=corners(k)
        def point(u,v):
            # Cubic valley and lifted wing tips, tile flutes between hips.
            r=.11+3.94*v
            y=3.35*(1-v)**3+.12*v+.4*(1-v)+1.07*(2*u-1)**4*v**4
            return ((1-u)*a+u*b)*r+UP*y
        m.joint('tile_'+str(k))
        grid(m,16,36,point,'a7b3d1')
        grid(m,16,24,lambda u,v:point(u,v)-UP*.135,'473738',True)
        grid(m,1,32,lambda u,v:point(u,1)-v*.135*UP,'9398ac')
        for i in range(1,22):
            line=[point(i/22,j/12) for j in range(13)]
            tube(m,line,[.008+j*.004 for j in range(13)],'f5f6ff',6)
            m.oval(line[-1],(.056,.052,.054),'c5c0b8',6,3)
        m.joint('hip_'+str(k))
        line=[point(0,j/14)+UP*.04 for j in range(15)]
        line.extend([line[-1]+a*.2+UP*.32,line[-1]+a*.31+UP*.73])
        tube(m,line,[.088]*14+[.115,.075,.008],'ccd5ef')
        m.oval(line[-2],(.096,.1,.096),'fff6c2')
    m.joint('finial')
    for y,r,s,h in [(3.42,.47,.16,.43),(3.82,.21,.1,.31),(4.19,.105,.008,.45)]:
        m.rod(UP*y,UP*(y+h),r,s,'e3ddbe',16)
    m.oval(UP*4.12,(.17,.17,.17),'ffefac')
    m.save('lake','moon_roof')

def timber():
    m=Sculpt('lake_wood')
    for k in range(6):
        a,b=corners(k)
        m.joint('pillar_'+str(k))
        p=a*2.62
        m.rod(p,p+UP*3.64,.18,.145,red,16)
        for y,r,h,t in [(0,.29,.19,ebony),(.19,.225,.08,gold),(3,.195,.08,gold),(3.18,.28,.15,ebony),(3.4,.37,.18,red)]:
            m.rod(p+y*UP,p+(y+h)*UP,r,r,t,12)
        for y,r,t in [(3.5,.16,red),(3.25,.07,gold),(3.09,.06,ebony)]:
            m.rod(p+UP*y,b*2.62+UP*y,r,r,t,8)
        for sign in [-1,1]:
            arm=radial((k-.5+sign)*pi/3)
            m.rod(p+UP*2.69,arm*.99+a*1.63+UP*3.39,.09,.12,red)
        m.rod(p+UP*3.31,a*3.93+UP*4.54,.125,.07,ebony)
        m.rod(a*3.87+UP*4.46,a*3.87+UP*3.98,.014,.014,gold)
        m.rod(a*3.87+UP*3.87,a*3.87+UP*4.04,.097,.036,gold)
        if k in (0,3):
            continue
        m.joint('rail_'+str(k))
        for y,r,t in [(.18,.075,ebony),(.64,.04,red),(.92,.075,red)]:
            m.rod(p+UP*y,b*2.62+UP*y,r,r,t)
        for i in range(1,12):
            base=(a+(b-a)*i/12)*2.62
            m.rod(base+UP*.19,base+UP*.92,.036,.036,red,6)
            m.oval(base+UP*.77,(.065,.086,.065),gold,6,4)
    m.save('lake','vermilion_frame')

def tree():
    m=Sculpt('lake_wood')
    p=V([0.,0.,0.])
    for i in range(10):
        d=radial(i*.628)
        tube(m,[p+UP*1.9,d*.48+UP*.72,d*1.3+UP*.14,d*2.5-UP*.28],[.29,.37,.19,.01],'533735')
    trunk=[p,[-.2,1,0],[-.56,2,.15],[-.66,3,.3],[-.36,4,.2],[.38,5,0],[1.1,6,-.14],[1.3,7,0],[1.1,8.3,.2],[.39,9.1,.53]]
    tube(m,trunk,[.85,.72,.63,.58,.51,.45,.36,.29,.22,.12],'52322a',16)
    def fork(p,angle,length,r,depth):
        d=radial(angle)
        mid=p+length*(.54*d+UP*.21)
        tip=p+length*(.78*d+UP*rand(.45,.88))
        tube(m,[p,mid,tip],[r,r*.68,r*.42],'573832',7)
        if depth:
            for s in (-1,1):
                fork(tip,angle+s*rand(.42,1.17),length*.61,r*.56,depth-1)
        else:
            m.joint('bud_'+str(len(m.parts)),tip)
            m.oval(tip,(.12,.13,.11),'694c39',6,3)
            m.joint('body')
    for i in range(10):
        fork(V(trunk[min(9,5+i//2)]),i*2.4,rand(1.7,2.53),.22,2)
    m.save('lake','old_pine')

def foliage():
    m=Sculpt('lake_leaf')
    for i in range(68):
        a=rand(0,tau)
        stem=radial(a)*rand(.2,1.15)+UP*rand(-.36,.41)
        for j in range(7):
            d=radial(a+j*2.4)
            w=radial(a+j*2.4+pi/2)*rand(.066,.143)
            start=stem+j*.086*radial(a)
            end=start+d*rand(.18,.43)+UP*rand(-.2,.24)
            c=(start+end)*.5
            tint=rng.choice(['73953f','b9d655','fff38e','71993e','b0cc57']) if c[1]>0 else rng.choice(['44783d','698f37','356549'])
            m.surface([start,c-w,end,c+w,c+UP*.075],[(0,.5),(.5,0),(1,.5),(.5,1),(.5,.5)],
                      [[0,4,1],[1,4,2],[2,4,3],[3,4,0]],tint)
    m.save('lake','leaf_spray')
    m=Sculpt('lake_leaf')
    for i in range(42):
        a=rand(0,tau)
        d=radial(a)
        p=d*rand(.01,.29)
        w=radial(a+pi/2)*.027
        q=p+UP*rand(.14,.42)
        m.surface([p-w,p+w,q-w+d*.065,q+w+d*.065,q*V([1,1.39,1])+d*.18],
          [(0,1),(1,1),(0,.4),(1,.4),(.5,0)],[[0,1,2],[2,1,3],[2,3,4]],rng.choice(['95ae44','647731','fff78a']))
    m.save('lake','sedge')

def stone():
    for k in range(3):
        m=Sculpt('lake_granite')
        def point(u,v):
            a=u*tau
            b=(v-.5)*pi
            r=cos(b)**.64*(1+.09*sin(4*a+k+v)+.1*cos(3*a+v*3)+.03*sin(9*a+v*11))
            return V([cos(a)*r+.23*v, np.sign(b)*abs(sin(b))**.75*.8+.12*r*sin(a*2+k)+.04*cos(6*a)*r, sin(a)*r])
        grid(m,12,22,point,'ffffff' if k else 'c9c6b8',True)
        m.save('lake','schist_'+str(k))
    m=Sculpt('lake_granite')
    for y,r,s,h in [(0,3.22,3.14,.33),(.33,3.14,3.29,.1),(.43,3.29,3.29,.12)]:
        m.rod(UP*y,UP*(y+h),r,s,'e7e2d6',12)
    m.save('lake','plinth')

if __name__=='__main__':
    roof()
    timber()
    tree()
    foliage()
    stone()
