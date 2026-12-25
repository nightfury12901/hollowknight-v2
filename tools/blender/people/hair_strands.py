# hair strand sheet: 4 clumps side by side, root at the bottom; R=shade A=cover
import numpy as np, sys
from PIL import Image, ImageFilter
r=np.random.default_rng(3); W,H=1024,1024; al=np.zeros((H,W)); sh=np.full((H,W),.35)
yy=np.linspace(0,1,H)          # 0 root .. 1 tip
for c in range(4):
    x0=c*256+128; n=[150,120,95,60][c]
    for i in range(n):
        u=r.normal(0,.36); u=np.clip(u,-.92,.92); L=r.uniform(.62,1.0)*(1-.22*abs(u)); w=r.uniform(1.4,3.4); b=r.uniform(.25,1.0); p=r.uniform(0,6); conv=r.uniform(.25,.75)
        xs=x0+118*u*(1-conv*yy**1.6)+np.sin(yy*r.uniform(2,6)+p)*r.uniform(1,7)*yy
        r0=r.uniform(0,.10)
        for y in np.nonzero((yy<=L)&(yy>=r0))[0]:
            ww=w*(1-.75*(yy[y]/L)**3)*min(1,.25+(yy[y]-r0)*12); a=int(xs[y]-ww); e=int(xs[y]+ww)+1; k=np.arange(max(c*256+2,a),min(c*256+254,e)); 
            if len(k)==0: continue
            f=np.clip(1-abs(k-xs[y])/ww,0,1); q=f>al[y,k]*.75; sh[y,k]=np.where(q,b*(.6+.4*f),sh[y,k]); al[y,k]=np.maximum(al[y,k],np.clip(f*1.9,0,1))
im=np.zeros((H,W,4),np.uint8); s=(np.clip(sh,0,1))[::-1]; a=al[::-1]
base=np.array([11,9,9]); hi=np.array([40,32,28]); im[...,:3]=(base+(hi-base)*(s[...,None]**1.6)).astype(np.uint8); im[...,3]=(a*255).astype(np.uint8)
Image.fromarray(im).save(sys.argv[1])
