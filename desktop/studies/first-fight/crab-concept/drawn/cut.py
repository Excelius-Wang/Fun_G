import sys; import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from blobs import blobs; import numpy as np; from PIL import Image
D=sys.argv[1]; K=int(sys.argv[2])   # cut.py <folder of tries> <pixels to a block> <try> ...
for d in sys.argv[3:]:
    i=Image.open(D+"/"+d+"/crab_new.png").convert("RGB"); w=np.asarray(i).astype(int)
    best=min(((np.abs(np.diff(w[:,o+0::1],axis=1)).max(2)[:, [x for x in range(w.shape[1]-1-o) if x%K!=K-1]]>8).mean(),o) for o in range(K)); oy=min(((np.abs(np.diff(w[o:],axis=0)).max(2)[[y for y in range(w.shape[0]-1-o) if y%K!=K-1]]>8).mean(),o) for o in range(K)); print(d,i.size,"grid x",best,"y",oy)
    a=w[oy[1]+K//2::K,best[1]+K//2::K]; H,W=a.shape[:2]; near=np.abs(a-a[2,2]).max(2)<10; lab,n=blobs(near); solid=np.ones((H,W),bool)
    for k in range(1,len(n)):
        if n[k]>=4: solid&=lab!=k
    lab,n=blobs(solid); n[0]=0; solid=lab==n.argmax(); ys,xs=np.where(solid); c=Image.fromarray(np.dstack([a,solid*255]).astype(np.uint8)[ys.min():ys.max()+1,xs.min():xs.max()+1],"RGBA")
    o=Image.new("RGBA",(640,540)); o.paste(c,(320-c.width//2,505-c.height),c); o.save(D+"/"+d+".png"); print(d,c.size,"colours",len(np.unique(a[solid],axis=0)))
