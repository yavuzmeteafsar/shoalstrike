from PIL import Image
import numpy as np
from scipy import ndimage
Z=5
import os, subprocess
SVG=os.environ.get('PIRATE_SVG','assets-raw/pirate/Vector/shipsMiscellaneous_vector.svg')
if not os.path.exists('/tmp/vec5.png'): subprocess.run(['rsvg-convert','-z',str(Z),SVG,'-o','/tmp/vec5.png'],check=True)
V=Image.open('/tmp/vec5.png').convert('RGBA')
def crop(y0,x0,y1,x1,p=1):
    c=V.crop(((x0-p)*Z,(y0-p)*Z,(x1+p)*Z,(y1+p)*Z))
    return c.crop(c.getbbox())
hull=[crop(176,x,288,x+54) for x in (633,703,773,843)]
sailcols=[625,705,785,865,945,1025]
sailrows=[345,425,505,585]
sail=[[crop(y,x,y+51,x+70) for y in sailrows] for x in sailcols]
nest=crop(98,1042,114,1058)
flags=[crop(311,x,337,x+10) for x in (655,735,815,895,975,1055)]
fx={'explosion3':crop(46,1177,92,1223),'explosion2':crop(104,1168,168,1232),'explosion1':crop(183,1161,262,1239),'fire1':crop(277,1172,320,1194),'fire2':crop(289,1202,320,1217)}
def scale(im,f): return im.resize((max(1,round(im.width*f)),max(1,round(im.height*f))),Image.LANCZOS)
def make_hull(h,target_h):
    H=h.height; bow=h.crop((0,0,h.width,int(H*.36))); stern=h.crop((0,int(H*.62),h.width,H)); mid=h.crop((0,int(H*.36),h.width,int(H*.62)))
    need=target_h-bow.height-stern.height
    out=Image.new('RGBA',(h.width,target_h))
    out.paste(bow,(0,0),bow); y=bow.height
    while need>0:
        piece=mid.crop((0,0,mid.width,min(mid.height,need))); out.paste(piece,(0,y),piece); y+=piece.height; need-=piece.height
    out.paste(stern,(0,y),stern); return out
def make_ship(L,color,state,C=96):
    W=round(C*.74); f=W/hull[0].width
    hs=scale(hull[state],f); H=round(L*C*.94)
    if H<hs.height: hs=hs.resize((hs.width,H),Image.LANCZOS)
    hl=make_hull(hs,H) if H>hs.height else hs
    canvas=Image.new('RGBA',(C,L*C)); ox=(C-hl.width)//2; oy=(L*C-H)//2
    canvas.paste(hl,(ox,oy),hl)
    n={1:1,2:1,3:2,4:2,5:3}[L]
    sf=f*.82; s=scale(sail[color][state],sf); ns=scale(nest,sf*1.2); fl=scale(flags[color],sf)
    top=oy+H*.22; bot=oy+H*.78
    ys=[ (top+bot)/2 ] if n==1 else [top+(bot-top)*i/(n-1) for i in range(n)]
    for y in sorted(ys,reverse=True):
        sx=(C-s.width)//2; sy=int(y-s.height*.45)
        if state<3:
            canvas.paste(fl,(C//2-fl.width//2,int(sy-fl.height*.55)),fl)
        canvas.paste(s,(sx,sy),s)
        canvas.paste(ns,(C//2-ns.width//2,int(sy-ns.height*.15)),ns)
    return canvas
if __name__=='__main__':
    os.makedirs('Resources/Sprites/Ships',exist_ok=True)
    fleet=[('carrier',5,2),('battleship',4,3),('cruiser',3,4),('submarine',3,5),('destroyer',2,0)]
    for name,L,col in fleet:
        for st in range(4):
            make_ship(L,col,st,160).save(f'Resources/Sprites/Ships/{name}_{st}.png')
