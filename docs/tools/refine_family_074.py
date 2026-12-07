"""Generate revised garment meshes from unchanged original OBJ files (idempotent)."""
from pathlib import Path
import numpy as np
from scipy.interpolate import PchipInterpolator
import trimesh
P=Path(__file__).resolve().parents[2]
A=P/'assets/characters/family/meshes'

def load(name):
    lines=(A/(name+'.obj')).read_text().splitlines()
    v=np.array([[float(x) for x in l.split()[1:4]] for l in lines if l.startswith('v ')])
    f=np.array([[int(x.split('/')[0])-1 for x in l.split()[1:]] for l in lines if l.startswith('f ')])
    return v,f

def save(name,v,f,closed=True):
    m=trimesh.Trimesh(vertices=v,faces=f,process=False)
    if closed: m.fix_normals()
    out=['# Revised garment 0.7.4', 'o '+name]+['v %.6f %.6f %.6f'%tuple(x) for x in m.vertices]+['vn %.6f %.6f %.6f'%tuple(x) for x in m.vertex_normals]+['s 1']+['f '+' '.join(f'{k+1}//{k+1}' for k in t) for t in m.faces]
    (A/(name+'.obj')).write_text('\n'.join(out)+'\n')

for who in ('makoto','steve'):
    name=who+'_belt';v,f=load(name)
    # Allow room for shirt at the waist, keeping the original shape and Y height.
    v[:,[0,2]]*=1.07
    save(name+'_074',v,f)
    for side in ('-1','1'):
        name=who+'_forearm'+side;v,f=load(name)
        # The upper forearm overlaps the lower sleeve by 0.02 units.
        # Contract only the hidden top rings to leave the colored cuff outside the skin.
        for y in np.unique(v[:,1]):
            ids=np.where(v[:,1]==y)[0]; center=v[ids][:,[0,2]].mean(axis=0)
            u=np.clip((y-1.01)/.045,0,1);u=u*u*(3-2*u)
            v[np.ix_(ids,[0,2])]=center+(v[np.ix_(ids,[0,2])]-center)*(1-.23*u)
        save(name+'_074',v,f)

# A thin conforming shirtfront and tie, instead of boxes cutting through the jacket.
v,f=load('steve_jacket');rings=v[:31*40].reshape(31,40,3)
y=rings[:,0,1];rx=(rings[:,:,0].max(axis=1)-rings[:,:,0].min(axis=1))/2
rz=(rings[:,:,2].max(axis=1)-rings[:,:,2].min(axis=1))/2
cx=(rings[:,:,0].max(axis=1)+rings[:,:,0].min(axis=1))/2
cz=(rings[:,:,2].max(axis=1)+rings[:,:,2].min(axis=1))/2
interp=PchipInterpolator(y,np.stack([rx,rz,cx,cz],axis=1),axis=0)
def front(x,y):
    a,b,c,d=interp(y)
    return d+b*np.sqrt(max(0,1-((x-c)/a)**2))
def patch(name,levels,offset):
    # Cross-section of the panel is a narrow strip on the jacket front.
    widths=PchipInterpolator([a for a,b in levels],[b for a,b in levels]);ys=np.linspace(levels[0][0],levels[-1][0],33);vv=[];ff=[];nx=9
    for yy in ys:
        for xx in np.linspace(-widths(yy),widths(yy),nx):vv.append((xx,yy,front(xx,yy)+offset))
    for j in range(len(ys)-1):
        for k in range(nx-1):
            a=j*nx+k;b=a+1;c=a+nx;d=c+1;ff.extend([(a,b,c),(b,d,c)])
    save(name,np.array(vv),np.array(ff),False)
patch('steve_shirtfront_074',[(.98,.050),(1.08,.058),(1.19,.069),(1.295,.058)],.010)
patch('steve_tie_074',[(.995,.002),(1.025,.032),(1.14,.024),(1.25,.020),(1.285,.018)],.023)
print('Tie knot center Z:',round(front(0,1.29)+.031,4))
