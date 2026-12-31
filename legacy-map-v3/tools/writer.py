import os
D.update(images=[],textures=[],samplers=[dict(wrapS=10497,wrapT=10497,minFilter=9987,magFilter=9729)])
assets={}
def view(data):
 i=len(D['bufferViews']);D['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)));buf.extend(data);buf.extend(bytes(-len(buf)%4));return i
def acc(v,idx=False):
 v=v.astype('<u4' if idx else '<f4');i=len(D['accessors']);e=dict(bufferView=view(v.tobytes()),componentType=5125 if idx else 5126,count=len(v),type='SCALAR' if idx else 'VEC'+str(v.shape[1]))
 if not idx:e.update(min=v.min(0).tolist(),max=v.max(0).tolist())
 D['accessors'].append(e);return i
def texture(n,k):
 path='V2/game/pbr/'+n+'_'+k+'.jpg'
 if path not in assets:
  i=len(assets);assets[path]=i;D['images'].append(dict(name=n+'_'+k,mimeType='image/jpeg',bufferView=view(open(path,'rb').read())));D['textures'].append(dict(source=i,sampler=0))
 return dict(index=assets[path])
tex=dict(Ground='grass_ground',Urban='concrete_floor',Parks='grass_ground',Forest='grass_ground',Brick='brick_wall_001',Stone='grey_plaster',Houses='wood_plank_wall',Roof='rusty_corrugated_iron',RedRoof='clay_roof_tiles',Walls='castle_brick_02_red',Tower='castle_brick_02_red',Church='white_plaster_02',Streets='asphalt_02',Bridges='clean_asphalt',Paths='brick_pavement_02',Ballast='gravel_ground_01',Paving='cobblestone_floor_02',Curb='concrete_floor',Piers='concrete_floor',Timber='wood_plank_wall',Panel='concrete_floor',Sand='sandy_gravel')
def export(name,color,v):
 if not len(v):return
 v=np.asarray(v).reshape(-1,3,3)[:,:,[0,2,1]]*[1,1,-1]
 n=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]);l=np.linalg.norm(n,axis=1);ok=l>.000001
 if not ok.any():return
 v=v[ok];n=n[ok]/l[ok,None];flip=n[:,1]<0;v[flip]=v[flip,::-1];n[flip]*=-1
 i=len(D['nodes']);D['scenes'][0]['nodes'].append(i);D['nodes'].append(dict(mesh=i,name=name))
 rgb=np.array(list(bytes.fromhex(color)))/255
 pbr=dict(baseColorFactor=[*(rgb**2.2),1],metallicFactor=.8 if name in ['Gold','Rails','Steel','Dome'] else 0,roughnessFactor=.22 if name in ['Gold','Dome','Glass','Water'] else .78)
 mat=dict(name=name,doubleSided=True,pbrMetallicRoughness=pbr)
 q=v.reshape(-1,3);nn=n.repeat(3,0)
 uv=q[:,[0,2]].copy()
 side=abs(nn[:,1])<.6
 uv[side,0]=np.where(abs(nn[side,0])>.707,q[side,2],q[side,0]);uv[side,1]=-q[side,1]
 uv/= 8 if name in ['Ground','Urban','Forest','Parks','Streets'] else 3.2
 if name in tex:
  t=tex[name];pbr.update(baseColorTexture=texture(t,'color'),baseColorFactor=[*(np.clip(rgb*1.25,.25,1)),1],metallicFactor=1,roughnessFactor=1,metallicRoughnessTexture=texture(t,'orm'))
  mat.update(normalTexture=dict(**texture(t,'normal'),scale=.67),occlusionTexture=texture(t,'orm'))
 D['materials'].append(mat)
 packed=np.column_stack([q,nn,uv]).astype('<f4');_,ix,ids=np.unique(packed.view('V32').ravel(),return_index=True,return_inverse=True)
 D['meshes'].append(dict(name=name,primitives=[dict(indices=acc(ids.ravel(),True),attributes=dict(POSITION=acc(q[ix]),NORMAL=acc(nn[ix]),TEXCOORD_0=acc(uv[ix])),material=i)]))
 print(name,len(v),flush=True)
