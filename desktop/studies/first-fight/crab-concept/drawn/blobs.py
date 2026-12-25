import numpy as np
def blobs(m):
    """Connected patches (4 neighbours) by runs and union-find. Returns labels (0 = none) and sizes."""
    h,w=m.shape; p=np.zeros((h,w+2),np.int8); p[:,1:-1]=m; d=np.diff(p,axis=1); sy,sx=np.where(d==1); ey,ex=np.where(d==-1)
    n=len(sy); up=list(range(n))
    def f(i):
        while up[i]!=i: up[i]=up[up[i]]; i=up[i]
        return i
    first=np.searchsorted(sy,np.arange(h+1))
    for y in range(1,h):
        i,j=first[y-1],first[y]; a,b=first[y],first[y+1]
        while i<a and j<b:
            if sx[i]<ex[j] and sx[j]<ex[i]:
                r,s=f(i),f(j)
                if r!=s: up[s]=r
            if ex[i]<ex[j]: i+=1
            else: j+=1
    root=np.array([f(i) for i in range(n)],int); u,k=np.unique(root,return_inverse=True) if n else (root,root)
    lab=np.zeros((h,w),int)
    for i in range(n): lab[sy[i],sx[i]:ex[i]]=k[i]+1
    return lab,np.bincount(lab.ravel(),minlength=len(u)+1)
