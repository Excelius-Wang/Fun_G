# door.py <in> <out>: the door panel one step darker, so that the face comes first
import sys; import numpy as np; from PIL import Image
a=np.asarray(Image.open(sys.argv[1])).copy(); H,W=a.shape[:2]; yy,xx=np.mgrid[0:H,0:W]; up=(yy<330)&(xx<330)&(a[...,3]>0)
for p,q in (((208,163,131),(184,144,116)),((171,120,98),(146,102,86))): a[up&(a[...,:3]==p).all(2)]=(*q,255)
Image.fromarray(a).save(sys.argv[2])
