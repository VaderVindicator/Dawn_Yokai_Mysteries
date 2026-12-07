from pathlib import Path
import re,numpy as np,trimesh
from scipy.spatial.transform import Rotation
from PIL import Image,ImageDraw,ImageFont
from numba import njit
P=Path(__file__).resolve().parents[2]
@njit
def raster(pts, faces, cols, img, depth):
 h,w=depth.shape
 for tri in faces:
  a,b,c=pts[tri[0]],pts[tri[1]],pts[tri[2]]
  den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1]);
  if abs(den)<1e-8:continue
  for y in range(max(0,int(np.floor(min(a[1],b[1],c[1])))),min(h,int(np.ceil(max(a[1],b[1],c[1])))+1)):
   for x in range(max(0,int(np.floor(min(a[0],b[0],c[0])))),min(w,int(np.ceil(max(a[0],b[0],c[0])))+1)):
    u=((b[1]-c[1])*(x+.5-c[0])+(c[0]-b[0])*(y+.5-c[1]))/den;v=((c[1]-a[1])*(x+.5-c[0])+(a[0]-c[0])*(y+.5-c[1]))/den;z=1-u-v
    if u>=0 and v>=0 and z>=0:
     d=u*a[2]+v*b[2]+z*c[2]
     if d>depth[y,x]:
      depth[y,x]=d
      for k in range(3):img[y,x,k]=min(255,max(0,u*cols[tri[0],k]+v*cols[tri[1],k]+z*cols[tri[2],k]))

def load(who):
 s=(P/'scenes/characters'/f'{who}_model.tscn').read_text(); chunks=re.split(r'(?=^\[)',s,flags=re.M)
 materials={};ext={};nodes=[];lookup={};cache={}
 for c in chunks:
  if c.startswith('[sub_resource type="StandardMaterial3D"'):
   k=re.search(r'id="([^"]+)"',c)[1];materials[k]=np.array([float(x) for x in re.search(r'Color\(([^)]+)\)',c)[1].split(',')[:3]])
  if c.startswith('[ext_resource type="ArrayMesh"'):
   a=re.search(r'path="res://([^"]+)" id="([^"]+)"',c);ext[a[2]]=P/a[1]
  if c.startswith('[node'):
   h=c.splitlines()[0];name=re.search(r'name="([^"]+)"',h)[1];pa=re.search(r'parent="([^"]+)"',h);path=(pa[1]+'/' if pa and pa[1]!='.' else '')+name if pa else '.';parent=pa[1] if pa else None
   def vec(k,d):
    a=re.search(r'^'+k+r' = Vector3\(([^)]+)\)',c,re.M);return np.array([float(x) for x in a[1].split(',')]) if a else np.array(d)
   tr=np.eye(4);tr[:3,:3]=Rotation.from_euler('zxy',vec('rotation_degrees',[0,0,0])[[2,0,1]],degrees=True).as_matrix()@np.diag(vec('scale',[1,1,1]));tr[:3,3]=vec('position',[0,0,0]);tr=lookup[parent]@tr if parent else tr;lookup[path]=tr
   a=re.search(r'^mesh = (?:SubResource|ExtResource)\("([^"]+)"\)',c,re.M);m=re.search(r'material_override = SubResource\("([^"]+)"\)',c)
   if a:nodes.append((path,tr,a[1],m[1]))
 for k in ['Sphere','Box']+list(ext):
  m=trimesh.creation.icosphere(subdivisions=3,radius=.5) if k=='Sphere' else trimesh.creation.box() if k=='Box' else trimesh.load(ext[k],force='mesh',process=False)
  cache[k]=(np.array(m.vertices),np.array(m.faces),np.array(m.vertex_normals))
 return nodes,cache,materials

def render(data,angle,work,night=False):
 nodes,cache,mats=data;w,h=360,485;img=np.full((h,w,3),[246,238,230],np.uint8);depth=np.full((h,w),-1e9);scale=145
 az=np.deg2rad(angle);el=np.deg2rad(3);view=np.array([np.sin(az)*np.cos(el),np.sin(el),np.cos(az)*np.cos(el)]);right=np.array([np.cos(az),0,-np.sin(az)]);up=np.cross(view,right);light=view*.55+up*.65-right*.35;light/=np.linalg.norm(light)
 for path,tr,shape,mat in nodes:
  if path.startswith('School/') and not work or path.startswith('Casual/') and work:continue
  if '/NightmareEyes/' in path and not night or night and path in ('Head/Leftiris','Head/Rightiris'):continue
  v,f,n=cache[shape];v2=v@tr[:3,:3].T+tr[:3,3];n2=n@np.linalg.inv(tr[:3,:3]);n2/=np.maximum(np.linalg.norm(n2,axis=1,keepdims=True),1e-10)
  shade=.75+.55*np.maximum(0,n2@light);col=shade[:,None]*mats[mat]*255;
  if mat in ("Eye","Vein"): col=np.broadcast_to(mats[mat]*255,(len(v),3)).copy()
  proj=np.stack([w/2+scale*(v2@right),h-32-scale*(v2@up),v2@view],1);raster(proj,f,col,img,depth)
 return Image.fromarray(img)

canvas=Image.new('RGB',(1440,570),'#f6eee6');d=ImageDraw.Draw(canvas);font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',23)
data=load('creature');jun=load('jun')
for i,(obj,angle,label) in enumerate([(jun,0,'Jun • mesma escala'),(data,0,'Criatura • frente'),(data,90,'Lateral'),(data,180,'Costas')]):
 canvas.paste(render(obj,angle,False),(i*360,42));d.text((i*360+180,546),label,font=font,anchor='mm',fill='#4b3447')
d.text((20,20),'CRIATURA DESCONHECIDA | 0.8.6 — malhas reais, renderização externa',font=font,anchor='lm',fill='#4b3447')
canvas.save(P/'docs/reference/creature_mesh_preview.png')
