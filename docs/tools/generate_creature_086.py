"""Original creature geometry. Rebuild OBJ + TSCN with numpy, scipy, trimesh.
Y up, Z front. Continuous tapered limbs, rigid head ornaments, skinned luminous veins.
"""
from pathlib import Path
import numpy as np, trimesh
from scipy.interpolate import PchipInterpolator
P=Path(__file__).resolve().parents[2]; A=P/'assets/characters/creature/meshes';A.mkdir(parents=True,exist_ok=True)
parts=[]
colors={'Shell':(.13,.095,.19),'Torso':(.19,.135,.27),'Hair':(.105,.068,.16),'HairLight':(.20,.12,.31),'Horn':(.23,.105,.34),'Claw':(.10,.065,.15),'Eye':(.90,.46,1),'Vein':(.57,.14,.95)}
def save(name,mesh,mat,group):
    mesh.fix_normals(); v=np.asarray(mesh.vertices); n=np.asarray(mesh.vertex_normals); f=np.asarray(mesh.faces)
    assert np.isfinite(v).all() and np.isfinite(n).all()
    (A/(name+'.obj')).write_text('\n'.join(['# Original creature mesh','o '+name]+['v %.6f %.6f %.6f'%tuple(x) for x in v]+['vn %.6f %.6f %.6f'%tuple(x) for x in n]+['s 1']+['f '+' '.join(f'{k+1}//{k+1}' for k in t) for t in f])+'\n')
    parts.append((name,mat,group))
def rings(q,frames,n):
    v=[];f=[]
    for (x,y,z,rx,rz),(u,w) in zip(q,frames):
        for a in np.arange(n)*2*np.pi/n:v.append(np.array([x,y,z])+max(rx,.001)*np.cos(a)*u+max(rz,.001)*np.sin(a)*w)
    for i in range(len(q)-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n;c=a+n;d=b+n;f.extend([(a,b,c),(b,d,c)])
    for i in (0,len(q)-1):
        k=len(v);v.append(q[i,:3]);f.extend((k,i*n+j,i*n+(j+1)%n) for j in range(n))
    return trimesh.Trimesh(vertices=v,faces=f,process=False)
def loft(name,rows,mat,group,n=40,steps=40):
    # rows x,y,z,xradius,zradius, strictly increasing y
    rows=np.array(rows); fn=PchipInterpolator(rows[:,1],rows[:,[0,2,3,4]],axis=0); y=np.linspace(rows[0,1],rows[-1,1],steps+1); x,z,rx,rz=fn(y).T
    q=np.stack([x,y,z,rx,rz],axis=1);save(name,rings(q,[(np.array([1,0,0]),np.array([0,0,1]))]*len(q),n),mat,group);return fn

def tube(name,rows,mat,group,n=16,steps=30):
    q=PchipInterpolator(np.linspace(0,1,len(rows)),np.array(rows),axis=0)(np.linspace(0,1,steps+1)); frames=[]
    for t in np.gradient(q[:,:3],axis=0):
        t=t/np.linalg.norm(t); ref=np.array([0,0,1.]) if abs(t[2])<.95 else np.array([0,1.,0]);u=np.cross(t,ref);u/=np.linalg.norm(u);w=np.cross(t,u);frames.append((u,w))
    save(name,rings(q,frames,n),mat,group)
def sphere(name,center,scale,mat,group):
    m=trimesh.creation.icosphere(subdivisions=3,radius=1);m.vertices=m.vertices*np.array(scale)+center;save(name,m,mat,group)
# Shell torso has no human anatomical detail. Armor-like continuous silhouette.
body=loft('torso',[(0,1.06,0,.075,.07),(0,1.18,0,.25,.155),(0,1.35,0,.22,.145),(0,1.50,0,.20,.135),(0,1.70,0,.29,.18),(0,1.86,-.015,.325,.165),(0,1.95,-.015,.24,.135),(0,2.01,0,.105,.095)],'Torso','Torso',64,65)
loft('neck',[(0,1.86,0,.10,.09),(0,2.04,0,.095,.09),(0,2.16,0,.12,.12)],'Shell','Neck')
head=loft('face',[(0,2.00,.035,.005,.008),(0,2.04,.04,.105,.11),(0,2.13,.02,.175,.152),(0,2.25,.008,.22,.19),(0,2.39,-.012,.22,.185),(0,2.50,-.018,.16,.14),(0,2.54,-.02,.005,.005)],'Shell','Head',64,60)
sphere('hair_cap',(0,2.41,-.057),(.237,.18,.21),'Hair','Head')
# Curving layered locks, asymmetry reminiscent of Jun's fringe.
for i,(x,tipx,tipy,tipz) in enumerate([(-.15,-.235,2.21,.13),(-.075,-.12,2.36,.215),(.015,-.025,2.22,.213),(.10,.07,2.36,.22),(.18,.19,2.32,.15),(.21,.285,2.33,.06)]):
    tube('fringe_'+str(i),[(x*.5,2.55,-.02,.045,.045),(x,2.48,.14,.07,.046),(tipx*.85,tipy+.09,tipz,.047,.032),(tipx,tipy,tipz,.001,.001)],'HairLight' if i%3==1 else 'Hair','Head',24,28)
for i in range(7):
    x=(i-3)*.058; tube('back_lock_'+str(i),[(x*.60,2.54,-.10,.054,.043),(x,2.43,-.22,.070,.046),(x*1.20,2.28+abs(i-3)*.017,-.20,.052,.032),(x*1.25,2.18+abs(i-3)*.022,-.17,.001,.001)],'HairLight' if i%3==0 else 'Hair','Head',24,26)
for s,side in [(-1,'L'),(1,'R')]:
    for i in range(3):
        tube('side_'+side+str(i),[(s*.14,2.49-i*.06,-.08,.07,.045),(s*.245,2.42-i*.07,-.10,.08,.05),(s*(.32-i*.02),2.40-i*.06,-.13-i*.03,.001,.001)],'Hair','Head',24,22)
    tube('horn_'+side,[(s*.14,2.49,-.035,.078,.065),(s*.25,2.60,-.045,.073,.058),(s*.32,2.69,-.05,.057,.043),(s*.315,2.77,-.045,.038,.027),(s*.265,2.86,-.025,.001,.001)],'Horn','Head',30,42)
    # Raised almond eye patches on the head surface (positive Z).
    cx=s*.105;cy=2.285;v=[];f=[];N=48
    def eye_pos(dx,dy):
        x=cx+dx;y=cy+dy+s*dx*.32;hx,hz,rx,rz=head(y);return (x,y,hz+rz*np.sqrt(max(.001,1-((x-hx)/rx)**2))+.008)
    v.append(eye_pos(0,0))
    for j in range(N):
        a=j*2*np.pi/N;v.append(eye_pos(.064*np.cos(a),.035*np.sin(a)*(.7+.3*abs(np.sin(a)))))
    for j in range(N):f.append((0,1+j,1+(j+1)%N))
    save('eye_'+side,trimesh.Trimesh(vertices=v,faces=f,process=False),'Eye','Head')
    arm=loft('arm_'+side,[(s*.435,.99,.00,.052,.047),(s*.425,1.12,0,.067,.06),(s*.37,1.38,0,.077,.069),(s*.345,1.51,0,.085,.075),(s*.31,1.71,0,.104,.09),(s*.28,1.85,-.01,.128,.115),(s*.26,1.91,-.01,.06,.07)],'Shell','Arm'+side,40,58)
    sphere('palm_'+side,(s*.44,.94,.015),(.072,.115,.06),'Shell','Hand'+side)
    for i in range(4):
        x=s*(.393+i*.033);end=.74+.018*abs(i-1.5)
        tube('finger_'+side+str(i),[(x,.91,.025,.026,.022),(x+s*.018,.83,.045,.021,.02),(x-s*.002,end,.085,.013,.012),(x-s*.025,end-.035,.105,.001,.001)],'Claw','Hand'+side,16,20)
    tube('thumb_'+side,[(s*.40,.99,.037,.03,.027),(s*.35,.935,.07,.024,.022),(s*.36,.87,.10,.001,.001)],'Claw','Hand'+side)
    leg=loft('leg_'+side,[(s*.145,.12,0,.052,.061),(s*.145,.30,0,.064,.065),(s*.15,.51,-.015,.086,.088),(s*.15,.73,.015,.089,.083),(s*.14,.96,0,.126,.115),(s*.13,1.18,0,.14,.127),(s*.125,1.26,0,.09,.075)],'Shell','Leg'+side,44,65)
    sphere('foot_'+side,(s*.145,.086,.075),(.102,.086,.145),'Shell','Foot'+side)
    for i in range(3):
        x=s*.145+(i-1)*.065;tube('toe_'+side+str(i),[(x,.075,.155,.04,.035),(x+(i-1)*.01,.055,.235,.028,.026),(x+(i-1)*.018,.026,.285,.001,.001)],'Claw','Foot'+side,16,20)
    # Veins sampled against identical loft surface with offset, skinned with same weights.
    def vein(name,fn,coords,group,back=False,r=.009):
        pts=[]
        for y,frac in coords:
            x,z,rx,rz=fn(y);pts.append((x+rx*frac,y,z+(-1 if back else 1)*(rz*np.sqrt(1-frac*frac)+.008),r,r))
        tube(name,pts,'Vein',group,10,36)
    vein('arm_vein_'+side,arm,[(1.82,s*.25),(1.68,-s*.20),(1.57,s*.40),(1.41,0),(1.24,s*.32),(1.06,s*.1)],'Arm'+side)
    vein('leg_vein_'+side,leg,[(1.14,s*.40),(1.00,-s*.12),(.86,s*.40),(.70,s*.15),(.50,-s*.20),(.27,s*.30)],'Leg'+side)
    for back in [False,True]:
        vein('torso_vein_'+side+('_back' if back else ''),body,[(1.9,s*.68),(1.84,s*.47),(1.78,s*.61),(1.71,s*.17),(1.65,0)],'Torso',back,.008)
vein('torso_vein_center',body,[(1.65,0),(1.57,.16),(1.47,-.12),(1.38,.05)],'Torso',False,.008)
# Godot resource assembly; material emission independent of aura.
resources=[]
for name,mat,group in parts:resources.append(f'[ext_resource type="ArrayMesh" path="res://assets/characters/creature/meshes/{name}.obj" id="{name}"]')
materials=[]
for key,c in colors.items():
    m=f'[sub_resource type="StandardMaterial3D" id="{key}"]\nalbedo_color = Color({c[0]}, {c[1]}, {c[2]}, 1)\nroughness = 0.62'
    if key in ['Eye','Vein']:m+=f'\nemission_enabled = true\nemission = Color({c[0]}, {c[1]}, {c[2]}, 1)\nemission_energy_multiplier = {2.8 if key=="Eye" else 1.4}'
    materials.append(m)
header=f'[gd_scene load_steps={len(resources)+len(materials)+2} format=3]\n\n[ext_resource type="Script" path="res://scripts/player/creature_model.gd" id="Rig"]'
nodes=['[node name="UnknownCreature" type="Node3D"]\nscript = ExtResource("Rig")']
for name,mat,group in parts:nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="." groups=["{group}"]]\nmesh = ExtResource("{name}")\nmaterial_override = SubResource("{mat}")')
(P/'scenes/characters/creature_model.tscn').write_text('\n\n'.join([header]+resources+materials+nodes)+'\n')
print(len(parts),'meshes')
