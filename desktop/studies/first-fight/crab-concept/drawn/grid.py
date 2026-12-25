# grid.py <screen.png> <sprite.png>: does every pixel of the drawing land on exactly one pixel of the picture? Offset per block, and pixels doubled or lost
import sys; import numpy as np; from PIL import Image
rough=(133,-15) if len(sys.argv)<4 else tuple(map(int,sys.argv[3].split(',')))
s=np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(int); a=np.asarray(Image.open(sys.argv[2])).astype(int); on=a[...,3]>0; c=a[...,:3]
ys,xs=np.where(on); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
def score(bx,ox,oy):
    X0,Y0,X1,Y1=bx; p=c[Y0:Y1,X0:X1]; m=on[Y0:Y1,X0:X1]; q=s[Y0+oy:Y1+oy,X0+ox:X1+ox]
    if q.shape!=p.shape or m.sum()<300: return None
    e=0; pc=p[m]; qc=q[m]; k=pc[:,0]*65536+pc[:,1]*256+pc[:,2]
    for u in np.unique(k): v=qc[k==u]; e+=np.abs(v-np.median(v,axis=0)).sum()
    return e/len(k)
whole=min(((score((x0,y0,x1,y1),ox,oy) or 1e9),ox,oy) for ox in range(rough[0]-8,rough[0]+9,4) for oy in range(rough[1]-12,rough[1]+13,4)); print("rough",whole)
_,rx,ry=whole; best=min(((score((x0,y0,x1,y1),ox,oy) or 1e9),ox,oy) for ox in range(rx-5,rx+6) for oy in range(ry-5,ry+6)); print("whole",best)
_,bx,by=best; out={}
for Y in range(y0,y1,54):
    row=[]
    for X in range(x0,x1,60):
        r=[(score((X,Y,min(X+60,x1),min(Y+54,y1)),bx+dx,by+dy),dx,dy) for dx in range(-3,4) for dy in range(-3,4)]; r=[t for t in r if t[0] is not None]
        row.append("  .  " if not r else "%+d,%+d"%min(r)[1:])
    print(" ".join(row))
