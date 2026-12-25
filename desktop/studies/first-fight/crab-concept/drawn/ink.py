# ink.py <in> <out> <mode>: fewer steps of red, a one-pixel dark line round the figure and where one part lies in front of another
import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np; from PIL import Image; from collections import Counter
a=np.asarray(Image.open(sys.argv[1])).copy(); mode=sys.argv[3]; on=a[...,3]>0; c=a[...,:3].astype(int)
pal=Counter(map(tuple,c[on].tolist())); 
if mode=="list":
    for p,n in sorted(pal.items(),key=lambda t:-sum(t[0])): print(p,n)
    sys.exit()
# red family, eighteen steps drawn down to six. Everything else (door, brass, eyes, salt) stays
STEP={(255,177,98):(255,178,92),(248,145,83):(242,124,60),(237,116,70):(242,124,60),(225,96,60):(210,80,46),(214,83,57):(210,80,46),(202,73,54):(210,80,46),(184,64,52):(158,54,42),(163,56,54):(158,54,42),(142,51,58):(158,54,42),(118,45,62):(100,37,42),(99,42,64):(100,37,42),(82,40,63):(66,27,38),(65,35,57):(66,27,38),(52,29,48):(43,15,30),(38,23,34):(43,15,30)}
new=c.copy()
for p,q in STEP.items(): new[(c==p).all(2)&on]=q
def mode3(v):   # a lone pixel takes the colour of most of its neighbours
    o=v.copy(); H,W=on.shape
    for y,x in zip(*np.where(on)):
        if 0<y<H-1 and 0<x<W-1:
            n=Counter(map(tuple,v[y-1:y+2,x-1:x+2][on[y-1:y+2,x-1:x+2]].tolist())); t=tuple(v[y,x].tolist())
            if n[t]<=2 and n.most_common(1)[0][1]>=5: o[y,x]=n.most_common(1)[0][0]
    return o
new=mode3(new); LINE=(43,15,30)
if mode=="line": new=c.copy()
out=np.dstack([new,on*255]).astype(np.uint8)
pad=np.pad(on,1); ring=(pad[:-2,1:-1]|pad[2:,1:-1]|pad[1:-1,:-2]|pad[1:-1,2:])&~on; out[ring]=(*LINE,255)
Image.fromarray(out).save(sys.argv[2]); print("reds",len({tuple(q) for q in new[on].tolist()}),"line",ring.sum())
