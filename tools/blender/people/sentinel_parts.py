import json,struct,numpy as np,sys
src='assets/characters/cast/sentinel_v2.glb'; dst='assets/characters/cast/sentinel_v2_parts.glb'
b=open(src,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; ty={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; dt={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bn,dt,a['count']*ty,o).reshape(-1,ty),a
pr=j['meshes'][0]['primitives'][0]; A={k:acc(i) for k,i in pr['attributes'].items()}; I=acc(pr['indices'])[0].reshape(-1,3).astype('u4')
P=A['POSITION'][0]; J=A['JOINTS_0'][0]; W=A['WEIGHTS_0'][0].astype(float); names=[j['nodes'][k]['name'] for k in j['skins'][0]['joints']]
_,inv=np.unique(np.round(P,4),axis=0,return_inverse=True); inv=inv.ravel(); par=np.arange(inv.max()+1)
def f(x):
    while par[x]!=x: par[x]=par[par[x]]; x=par[x]
    return x
for t in inv[I]:
    a,b2,c=f(t[0]),f(t[1]),f(t[2]); par[b2]=a; par[f(c)]=a
r=np.array([f(x) for x in inv]); dom=J[np.arange(len(J)),W.argmax(1)]; tr=r[I[:,0]]
sets={k:[] for k in ['pauldron_R','guard_L','guard_R','crown','tasset_front','tasset_back','cape']}
for k in np.unique(tr):
    m=r==k; c=(tr==k).sum(); q=P[m]; lo,hi=q.min(0),q.max(0); d=names[np.bincount(dom[m]).argmax()]
    if c>5000: continue
    if d=='shoulder.R' and c==384: sets['pauldron_R'].append(k)
    elif d=='forearm.L' and c==288: sets['guard_L'].append(k)
    elif d=='forearm.R' and c==288: sets['guard_R'].append(k)
    elif d=='head' and c==728: sets['crown'].append(k)
    elif d=='hips' and c==816: sets['cape'].append(k)
    elif d=='hips' and c in(480,352): sets['tasset_front' if lo[2]<0 else 'tasset_back'].append(k)
buf=bytearray(); nj={'asset':j['asset'],'scene':j.get('scene',0),'scenes':j['scenes'],'nodes':json.loads(json.dumps(j['nodes'])),'skins':json.loads(json.dumps(j['skins'])),'samplers':j.get('samplers',[{}]),'textures':j['textures'],'materials':j['materials'],'extensionsUsed':j['extensionsUsed'],'images':[{'uri':'sentinel_v2_'+x['name']+'.png','name':x['name']} for x in j['images']],'meshes':[],'accessors':[],'bufferViews':[]}
def put(arr,ty,ct,norm=False,mm=False,target=None):
    while len(buf)%4: buf.append(0)
    v={'buffer':0,'byteOffset':len(buf),'byteLength':arr.nbytes}
    if target: v['target']=target
    nj['bufferViews'].append(v); buf.extend(arr.tobytes()); a={'bufferView':len(nj['bufferViews'])-1,'componentType':ct,'count':len(arr) if arr.ndim>1 else arr.size,'type':ty}
    if norm: a['normalized']=True
    if mm: a['min']=arr.min(0).tolist(); a['max']=arr.max(0).tolist()
    nj['accessors'].append(a); return len(nj['accessors'])-1
def mesh(name,mask):
    t=I[mask]; u,x=np.unique(t.ravel(),return_inverse=True); at={}
    for k,(arr,a) in A.items(): at[k]=put(arr[u].copy(),a['type'],a['componentType'],a.get('normalized',False),k=='POSITION',34962)
    nj['meshes'].append({'name':name,'primitives':[{'attributes':at,'indices':put(x.astype('<u4').ravel(),'SCALAR',5125,target=34963),'material':0}]}); return len(nj['meshes'])-1
ib,ia=acc(j['skins'][0]['inverseBindMatrices']); nj['skins'][0]['inverseBindMatrices']=put(ib.copy(),'MAT4',5126)
used=np.zeros(len(I),bool); rig=next(x for x in nj['nodes'] if x['name']=='SentinelRig'); body=next(x for x in nj['nodes'] if x.get('mesh')==0)
for k,v in sets.items():
    m=np.isin(tr,v); used|=m; print(k,len(v),m.sum())
    nj['nodes'].append({'name':'part_'+k,'mesh':mesh('part_'+k,m),'skin':0}); rig['children'].append(len(nj['nodes'])-1)
body['mesh']=mesh('body',~used)
nj['buffers']=[{'byteLength':len(buf)}]; js=json.dumps(nj).encode(); js+=b' '*((4-len(js)%4)%4)
while len(buf)%4: buf.append(0)
open(dst,'wb').write(struct.pack('<III',0x46546C67,2,20+len(js)+8+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf)); print(len(buf))
