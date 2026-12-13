"""Bake tileable, linear relief fields and sRGB pigment maps. Needs numpy, Pillow, scipy."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom

OUT = Path(__file__).resolve().parents[1]/'assets/textures/pbr_details'
PALETTE = {
    'dragon_scales': ('123945','73d6ad','42ffdc'),
    'beast_fur': ('8e766a','fffaeb','ffd590'),
    'lava_crust': ('19192b','733f35','ff5209'),
    'crystal_ice': ('25619e','deffff','79eeff'),
    'aged_bronze': ('245657','d69952','ffa343'),
    'mossy_stone': ('344442','adbd86','bcea62'),
    'spider_lily_card': ('961029','ff6551','ff1934'),
    'spirit_herb_card': ('116645','c6ffcc','5dffd7'),
    'sanctuary_ground': ('244532','97ae61','96ffac'),
    'caldera_ground': ('241827','814939','ff520d'),
    'ferry_ground': ('221938','63638e','7095ff'),
    'red_cedar': ('492018','eb9952','ffad50'),
    'forge_iron': ('151126','78645a','ff4509'),
    'ghost_lacquer': ('170d30','635487','66ceff'),
    'lake_granite': ('52504a','eee8d9','191e12'),
    'lake_wood': ('663121','ffbc83','562913'),
    'lake_slate': ('192034','788297','1c1923'),
    'lake_leaf': ('739348','e5ff9c','364320')
}
N = 512
y,x = np.indices((N,N))/N
tau = 2*np.pi

def rgb(code):
    return np.array(list(bytes.fromhex(code)),float)

def card(lily):
    a = Image.new('L',(N,N))
    d = ImageDraw.Draw(a)
    for cx,cy,h in [(120,204,130),(269,127,176),(395,223,103)]:
        d.line([(256,512),(cx,cy)],185,7)
        for j in range(19 if lily else 9):
            t = j*2.40
            reach = h*(0.45+0.32*np.sin(4*t))
            pts = [(cx+reach*np.cos(t)*u,cy-h*u*(0.5+0.25*np.sin(t))+h*u*u*0.39) for u in np.linspace(0,1,25)]
            d.line(pts,255,5 if lily else 15)
            a1,b = pts[-1]
            d.ellipse((a1-4,b-4,a1+4,b+4),255)
            d.polygon([(cx,cy),(cx+42*np.cos(t)-12,cy+43*np.sin(t)),(cx+81*np.cos(t),cy+74*np.sin(t)),(cx+42*np.cos(t)+12,cy+43*np.sin(t))],255)
    return np.asarray(a)

def bake(key):
    rng = np.random.default_rng(700+list(PALETTE).index(key))
    def field(k):
        return zoom(rng.random((k,k)),N/k,mode='grid-wrap',grid_mode=True)
    noise = .48*field(8)+.29*field(32)+.15*field(128)+.08*field(512)
    h = noise.copy()
    a = None
    glow = np.maximum(0,noise-.70)
    if key=='dragon_scales':
        u = (x*10+.5*np.floor(y*12))%1-.5
        h = np.clip(1.07-(y*12%1)*.7-u*u*2.6,0,1)*.86+.14*noise
        glow = np.exp(-((h-.18)*22)**2)*.42
    elif key=='beast_fur':
        hairs = gaussian_filter(rng.random((N,N)),(15,.8),mode='wrap')
        h = np.clip(.5+4*(np.roll(hairs,3,1)-.5)+.17*np.sin(tau*(x*46+np.sin(y*tau)*.79+noise)),0,1)
    elif key in ('lava_crust','caldera_ground','crystal_ice'):
        cells = np.stack([np.hypot((x-u+.5)%1-.5,(y-v+.5)%1-.5) for u,v in rng.random((26,2))])
        pair = np.partition(cells,1,axis=0)
        edge = abs(pair[1]-pair[0]+.028*(noise-.5))
        glow = np.exp(-edge*170)
        h = .75*noise+.25*(1-glow)
    elif key.endswith('_card'):
        a = card(key.startswith('spider'))
        glow = (a==255)*.57
        h = noise*.4+.6*(1-y)
    elif key in ('mossy_stone','aged_bronze'):
        glyph = np.abs(np.cos(tau*x*4)+np.sin(tau*y*4))
        h -= .26*(glyph<.12)
        glow = np.exp(-glyph*32)*.26
    elif key=='red_cedar':
        grain = tau*(y*16+noise*2.1+.22*np.sin(tau*x*2))
        h = .65*noise+.21*(1+np.cos(grain))+.08*np.sin(grain*4)
        glow = .13*np.maximum(0,np.cos(grain*2)-.74)
    elif key=='forge_iron':
        h = .56*noise+.22*field(112)+.22*field(250)
        seam = np.abs(np.sin(tau*4*y+.24*np.sin(tau*x*3)))
        glow = np.exp(-seam*22)*noise
        h -= glow*.3
    elif key=='ghost_lacquer':
        scroll = np.cos(tau*4*y+np.sin(tau*4*x)*2)+np.cos(tau*6*x)
        h = .78*noise+.12*(1+scroll)
        glow = np.exp(-np.abs(scroll)*38)*.56
    elif key.startswith('lake_'):
        h = .53*noise+.29*field(77)+.18*field(259)
        if key=='lake_granite':
            seam = np.abs(np.cos(tau*(x*2+y*3+noise*.42)))
            h += .16*np.sin(tau*(x+y*2+noise))-.28*np.exp(-seam*21)
        elif key=='lake_wood':
            h += .1*np.sin(tau*(x*21+.63*noise))+.05*np.sin(tau*x*83)
        elif key=='lake_leaf':
            h += .1*np.sin(tau*7*(y+abs(x-.5)))-.1*np.exp(-abs(x-.5)*80)
        glow = .02*noise
    low,high,fire = map(rgb,PALETTE[key])
    color = low+(high-low)*np.clip((h-.5)*1.55+.5,0,1)[...,None]
    if a is not None:
        color[a==185] = [33,123,76]
        color = np.dstack((color,a))
    h = gaussian_filter(h,1.2,mode='wrap')
    n = np.stack([4*(np.roll(h,1,i)-np.roll(h,-1,i)) for i in (1,0)]+[np.ones_like(h)],axis=2)
    normal = 127.5+127.5*n/np.linalg.norm(n,axis=2,keepdims=True)
    rough = (127 if key in ['crystal_ice','aged_bronze','ghost_lacquer','forge_iron'] else 205)-h*69
    for suffix,arr in [('albedo',color),('normal',normal),('roughness',rough),('emissive',fire*glow[...,None])]:
        Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(OUT/f'{key}_{suffix}.png')

if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    for name in PALETTE:
        bake(name)
