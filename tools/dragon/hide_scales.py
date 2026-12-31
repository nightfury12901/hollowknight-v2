# Overlapping scales, a hand's breadth each, laid over the hide's own relief (tangent-space, OpenGL).
import sys,numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
src,dst=sys.argv[1:3]
N=4096; T=N//2
rng=np.random.default_rng(7)
st=17; n=T//st; st=T/n
gy,gx=np.mgrid[0:n,0:n].astype(np.float32)
px=(gx+0.5*(gy%2)+rng.uniform(-.22,.22,gx.shape))*st; py=(gy+rng.uniform(-.22,.22,gx.shape))*st
p=np.stack([px.ravel()%T,py.ravel()%T],1); t=cKDTree(p,boxsize=T)
yy,xx=np.mgrid[0:T,0:T].astype(np.float32)
d,i=t.query(np.stack([xx.ravel(),yy.ravel()],1),k=2,workers=4)
e=((d[:,1]-d[:,0])/st).reshape(T,T).astype(np.float32)
dy=((yy.ravel()-p[i[:,0],1]+T/2)%T-T/2).reshape(T,T)/st
h=np.clip(e/.45,0,1)**.55*st*.17+dy*st*.07+(rng.random(len(p))[i[:,0]].reshape(T,T))*st*.05
h=gaussian_filter(h,.7,mode='wrap'); h=np.tile(h,(2,2)).astype(np.float32)
sx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5; sy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5
b=np.asarray(Image.open(src).convert('RGB').resize((N,N),Image.LANCZOS),np.float32)/127.5-1
# rougher where the hide is already rough, smoother where it is smooth
k=gaussian_filter(np.hypot(b[...,0],b[...,1]),14); k=np.clip(.55+k*1.6,.55,1.25)
z=np.maximum(b[...,2],.2); x=b[...,0]/z-sx*k; y=b[...,1]/z+sy*k
l=1/np.sqrt(x*x+y*y+1)
Image.fromarray(np.clip((np.stack([x*l,y*l,l],-1)+1)*127.5,0,255).astype(np.uint8)).save(dst,quality=93)
