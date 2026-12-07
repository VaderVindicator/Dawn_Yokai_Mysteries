"""Densify the approved skirt profile, retaining its 96 angular samples and UVs.
Remove the artificial caps: a garment has an open hem and waist, not a solid disk.
Run with Python, numpy and trimesh. The original skirt.obj is preserved.
"""
from pathlib import Path
import numpy as np
import trimesh
root=Path(__file__).resolve().parents[2]
folder=root/'assets/characters/dawn/meshes'
lines=(folder/'skirt.obj').read_text().splitlines()
v=np.array([[float(x) for x in l.split()[1:]] for l in lines if l.startswith('v ')])[:1248].reshape(13,96,3)
uv=np.array([[float(x) for x in l.split()[1:]] for l in lines if l.startswith('vt ')])[:1248].reshape(13,96,2)
old_y=v[:,0,1][::-1]
# Include all original rings plus subdivisions no more than 0.008 units apart.
y=np.sort(np.unique(np.concatenate([old_y,np.arange(.285,.605,.008)])))[::-1]
new=np.empty((len(y),96,3)); tex=np.empty((len(y),96,2))
for j in range(96):
    for k in range(3): new[:,j,k]=np.interp(y,old_y,v[::-1,j,k])
    for k in range(2): tex[:,j,k]=np.interp(y,old_y,uv[::-1,j,k])
faces=[]
for i in range(len(y)-1):
    for j in range(96):
        a=i*96+j;b=i*96+(j+1)%96;d=(i+1)*96+j;e=(i+1)*96+(j+1)%96
        faces.extend([(a,b,d),(b,e,d)])
mesh=trimesh.Trimesh(vertices=new.reshape(-1,3),faces=faces,process=False)
assert np.mean(np.sum(mesh.vertex_normals[:,[0,2]]*mesh.vertices[:,[0,2]],axis=1))>0
out=['# Open pleated garment, 0.5.4; original profile retained','o skirt_adaptive054']
out+=['v %.6f %.6f %.6f'%tuple(p) for p in mesh.vertices]
out+=['vt %.6f %.6f'%tuple(p) for p in tex.reshape(-1,2)]
out+=['vn %.6f %.6f %.6f'%tuple(p) for p in mesh.vertex_normals]
out+=['s 1']+['f '+' '.join(f'{i+1}/{i+1}/{i+1}' for i in f) for f in faces]
(folder/'skirt_adaptive054.obj').write_text('\n'.join(out)+'\n')
print(f'{len(y)} rings, {len(mesh.vertices)} vertices, {len(faces)} triangles')
