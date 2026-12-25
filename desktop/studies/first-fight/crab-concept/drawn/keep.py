# keep.py <dir> <out.png>: cut a key drawing on its own canvas (640x540), then slide it so that the rear legs lie on those of the standing crab
import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from blobs import blobs; import numpy as np; from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); K=3; i=Image.open(sys.argv[1]+"/crab_new.png").convert("RGB"); w=np.asarray(i).astype(int)
bad=((w[:w.shape[0]//K*K,:w.shape[1]//K*K].reshape(w.shape[0]//K,K,w.shape[1]//K,K,3).max((1,3))-w[:w.shape[0]//K*K,:w.shape[1]//K*K].reshape(w.shape[0]//K,K,w.shape[1]//K,K,3).min((1,3))).max(2)>10).mean()
a=w[K//2::K,K//2::K]; H,W=a.shape[:2]; near=np.abs(a-a[2,2]).max(2)<10; lab,n=blobs(near); solid=np.ones((H,W),bool)
for k in range(1,len(n)):
    if n[k]>=4: solid&=lab!=k
lab,n=blobs(solid); n[0]=0; big=n.argmax(); keep=np.isin(lab,[k for k in range(1,len(n)) if n[k]>=60]); solid&=keep
out=np.zeros((540,640,4),np.uint8); h,ww=min(H,540),min(W,640); out[:h,:ww,:3]=a[:h,:ww]; out[:h,:ww,3]=solid[:h,:ww]*255
b=np.asarray(Image.open(HERE+"/poses/carry.png")).astype(int); bo=b[...,3]>0
def cost(dx,dy,box):
    x0,y0,x1,y1=box; q=out[y0-dy:y1-dy,x0-dx:x1-dx].astype(int)
    if q.shape!=(y1-y0,x1-x0,4): return 9e9
    p=b[y0:y1,x0:x1]; po=p[...,3]>0; qo=q[...,3]>0; d=np.where(po&qo,np.abs(p[...,:3]-q[...,:3]).sum(2),0)+(po!=qo)*300; return d.mean()
r=(cost(0,0,(45,330,175,505)),0,0)   # every drawing is made on the same canvas, so nothing slides
o=Image.new("RGBA",(640,540)); o.paste(Image.fromarray(out),(r[1],r[2])); o.save(sys.argv[2]); ys,xs=np.where(solid)
print(sys.argv[1],i.size,"broken blocks %.3f"%bad,"colours",len(np.unique(a[solid],axis=0)),"box",xs.min(),ys.min(),xs.max(),ys.max(),"slide",r[1:],"rear legs differ %.0f"%r[0])
