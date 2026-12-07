"""Jun Song 0.8.2: original static modular geometry, +Y up, +Z front.
Requires numpy, scipy and trimesh only to regenerate. Godot consumes OBJ and TSCN directly.
"""
from pathlib import Path
import numpy as np, trimesh, math
from scipy.interpolate import PchipInterpolator
P=Path(__file__).resolve().parents[2]; A=P/'assets/characters/jun/meshes'; A.mkdir(parents=True,exist_ok=True)
meshdata={}
def loft(name, controls, n=40, steps=30):
    q=PchipInterpolator(np.linspace(0,1,len(controls)),np.array(controls),axis=0)(np.linspace(0,1,steps+1)); v=[]; f=[]
    for y,x,z,rx,rz in q:
        for a in np.arange(n)*2*np.pi/n: v.append((x+max(rx,.0005)*np.cos(a),y,z+max(rz,.0005)*np.sin(a)))
    for i in range(steps):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n;c=a+n;d=b+n;f.extend([(a,b,c),(b,d,c)])
    for i in (0,steps):
        k=len(v);v.append((q[i][1],q[i][0],q[i][2]));f.extend((k,i*n+j,i*n+(j+1)%n) for j in range(n))
    m=trimesh.Trimesh(vertices=v,faces=f,process=False);m.fix_normals(); out=['# Original family character loft','o '+name]+['v %.6f %.6f %.6f'%tuple(x) for x in m.vertices]+['vn %.6f %.6f %.6f'%tuple(x) for x in m.vertex_normals]+['s 1']+['f '+' '.join(f'{k+1}//{k+1}' for k in t) for t in m.faces]; (A/(name+'.obj')).write_text('\n'.join(out)+'\n');return name


# Local head geometry; custom jaw, smaller eyes, side-swept short hair.
face=[(-.345,0,.045,.005,.005),(-.32,0,.07,.145,.145),(-.27,0,.085,.235,.209),(-.18,0,.065,.293,.255),(-.065,0,.045,.321,.282),(.055,0,.025,.322,.288),(.165,0,.012,.295,.270),(.255,0,-.01,.235,.210),(.315,0,-.025,.122,.117),(.337,0,-.03,.002,.002)]
loft('face',face,n=96,steps=80)
_fc=PchipInterpolator(np.linspace(0,1,len(face)),np.array(face),axis=0)(np.linspace(0,1,81)); _front=PchipInterpolator(_fc[:,0],_fc[:,2:],axis=0)
def face_z(x,y):
    z,rx,rz=_front(y);return z+rz*np.sqrt(max(.002,1-(x/rx)**2))
def patch(name,cx,cy,rx,ry,depth,tilt=0):
    verts=[(cx,cy,face_z(cx,cy)+depth)]; faces=[]; n=64; rings=8
    for r in range(1,rings+1):
        for i in range(n):
            a=i*2*np.pi/n; dx=rx*r/rings*np.cos(a);dy=ry*r/rings*np.sin(a)
            x=cx+dx; y=cy+dy+tilt*dx
            verts.append((x,y,face_z(x,y)+depth))
    for i in range(n): faces.append((0,1+i,1+(i+1)%n))
    for r in range(rings-1):
        for i in range(n):
            a=1+r*n+i;b=1+r*n+(i+1)%n;d=a+n;e=b+n;faces.extend([(a,d,b),(b,d,e)])
    save_surface(name,verts,faces)
def save_surface(name,verts,faces):
    m=trimesh.Trimesh(vertices=verts,faces=faces,process=False)
    # make all polygons front facing; Godot uses OBJ importer winding conversion.
    m.faces=np.array([f if m.face_normals[i,2]>0 else f[::-1] for i,f in enumerate(m.faces)])
    out=['# Curved facial geometry','o '+name]+['v %.7f %.7f %.7f'%tuple(v) for v in m.vertices]+['vn %.7f %.7f %.7f'%tuple(v) for v in m.vertex_normals]+['s 1']
    out+=['f '+' '.join(f'{i+1}//{i+1}' for i in f) for f in m.faces]
    (A/(name+'.obj')).write_text('\n'.join(out)+'\n');meshdata[name]=m

def stroke(name,points,width,depth,surface=None):
    surface=face_z if surface is None else surface
    verts=[];faces=[]
    for i,(x,y) in enumerate(points):
        a=np.array(points[max(0,i-1)]); b=np.array(points[min(len(points)-1,i+1)]);d=b-a; d=d/max(np.linalg.norm(d),1e-8);n=np.array([-d[1],d[0]])
        w=width*(.25+.75*np.sin(np.pi*(i+.5)/len(points))**.35)
        for q in [-1,1]:
            xx,yy=np.array([x,y])+q*n*w/2;verts.append((xx,yy,surface(xx,yy)+depth))
        if i: k=2*i;faces.extend([(k-2,k-1,k),(k-1,k+1,k)])
    save_surface(name,verts,faces)

for sign,side in [(-1,'Left'),(1,'Right')]:
    cx=sign*.142; cy=.005; tilt=sign*.08
    patch(side+'white',cx,cy,.092,.085,.005,tilt)
    patch(side+'iris',cx-sign*.006,cy-.005,.058,.074,.009,tilt)
    patch(side+'pupil',cx-sign*.008,cy+.003,.037,.054,.013,tilt)
    patch(side+'spark',cx-.017,cy+.033,.016,.019,.017)
    patch(side+'spark2',cx+.021,cy-.031,.008,.010,.017)
    stroke(side+'lash',[(cx+.092*np.cos(t),cy+.085*np.sin(t)+tilt*.092*np.cos(t)) for t in np.linspace(0,np.pi,35)],.016,.015)
    stroke(side+'brow',[(cx+.073*t,.132+.017*(1-t*t)+sign*.01*t) for t in np.linspace(-1,1,25)],.034,.008)
stroke('smile',[(.056*t,-.180+.018*t*t) for t in np.linspace(-1,1,35)],.011,.008)
loft('hair_cap',[(.115,0,-.045,.324,.307),(.18,0,-.035,.339,.315),(.27,0,-.035,.29,.265),(.34,-.015,-.035,.18,.18),(.392,-.035,-.035,.002,.002)],n=64,steps=40)
loft('hair_back',[(.34,0,-.06,.07,.08),(.25,0,-.10,.26,.22),(.10,0,-.12,.337,.245),(-.05,0,-.16,.32,.195),(-.18,0,-.16,.245,.15),(-.25,0,-.13,.09,.06),(-.29,0,-.13,.002,.002)],n=64)
# Asymmetric fringe, with individual tapering strands; leave both eyes unobstructed.
for i,(x,endx,endy) in enumerate([(-.19,-.34,-.025),(-.11,-.22,.08),(-.035,-.12,.045),(.045,.03,.035),(.125,.20,.095),(.22,.35,-.02)]):
    loft('fringe'+str(i),[(.37,x*.5,.035,.018,.025),(.31,x*.8,.15,.093,.085),(.23,x,.257,.109,.071),(.145,(x+endx)/2,.30,.07,.043),(endy,endx,.255 if abs(endx)>.27 else .304,.002,.002)],n=32,steps=36)
for sign in [-1,1]:
    for i in range(3):
        z=-.03-i*.09
        loft(f'side_{sign}_{i}',[(.27,sign*.19,z,.028,.05),(.17,sign*.28,z,.095,.09),(.035,sign*.32,z-.025,.072,.063),(-.10,sign*.34,z-.04,.042,.047),(-.17-i*.02,sign*(.30-i*.015),z-.045,.002,.002)],n=24)
for i,x in enumerate(np.linspace(-.24,.24,5)):
    loft('back_lock'+str(i),[(.30,x*.4,-.17,.025,.04),(.16,x*.85,-.29,.092,.066),(-.035,x,-.32,.085,.064),(-.17,x*.90,-.27,.06,.06),(-.275+abs(x)*.12,x*.80,-.21,.002,.002)],n=24)
# Body: positions in common model space. Modular sleeves, pants and shoes.
shirt=[(.70,0,0,.195,.153),(.77,0,0,.208,.154),(.92,0,0,.205,.143),(1.065,0,0,.233,.146),(1.155,0,0,.211,.128),(1.205,0,0,.085,.083)]
loft('shirt',shirt,n=64,steps=44)
loft('school_shirt',[(.798,0,0,.188,.128),(.83,0,0,.207,.139)]+shirt[2:],n=64,steps=44)
# Open overshirt is a thick, curved shell, not a coplanar decal. Cutout spans front centre.
def overshirt():
    controls=[(.69,0,0,.219,.177),(.77,0,0,.229,.178),(.92,0,0,.225,.165),(1.065,0,0,.251,.164),(1.155,0,0,.231,.148),(1.213,0,0,.104,.100)]
    q=PchipInterpolator(np.linspace(0,1,len(controls)),np.array(controls),axis=0)(np.linspace(0,1,41)); n=64; v=[];f=[]
    for wall in (0,.009):
        for y,x,z,rx,rz in q:
            gap=.43 if y<1.09 else .57
            for a in np.linspace(np.pi/2+gap,np.pi/2+2*np.pi-gap,n):v.append((x+(rx-wall)*np.cos(a),y,z+(rz-wall)*np.sin(a)))
    N=len(q)*n
    for wall in range(2):
        off=wall*N
        for i in range(len(q)-1):
            for j in range(n-1):
                a=off+i*n+j;b=a+1;c=a+n;d=c+1;f.extend([(a,b,c),(b,d,c)] if not wall else [(c,b,a),(c,d,b)])
    for i in range(len(q)-1):
        for j in [0,n-1]:
            a=i*n+j;b=a+n;f.extend([(a,b,a+N),(b,b+N,a+N)])
    for i in [0,len(q)-1]:
        for j in range(n-1):
            a=i*n+j;b=a+1;f.extend([(a,b,a+N),(b,b+N,a+N)])
    save_closed('overshirt',v,f)
def save_closed(name,v,f):
    m=trimesh.Trimesh(vertices=v,faces=f,process=False)
    m.fix_normals()
    out=['# Jun original mesh','o '+name]+['v %.6f %.6f %.6f'%tuple(x) for x in m.vertices]+['vn %.6f %.6f %.6f'%tuple(x) for x in m.vertex_normals]+['s 1']+['f '+' '.join(f'{k+1}//{k+1}' for k in face) for face in m.faces]
    (A/(name+'.obj')).write_text(chr(10).join(out)+chr(10))
overshirt()
loft('hip',[(.695,0,0,.107,.076),(.73,0,0,.196,.110),(.78,0,0,.202,.128),(.815,0,0,.193,.126)])
loft('belt',[(.775,0,0,.203,.141),(.783,0,0,.212,.147),(.809,0,0,.212,.147),(.815,0,0,.203,.141)])
for sign in [-1,1]:
    x=sign*.103
    loft(f'leg_{sign}',[(.10,x,0,.073,.080),(.18,x,0,.083,.088),(.39,x,0,.088,.097),(.56,x,0,.096,.107),(.73,x,0,.104,.113),(.77,x,0,.095,.107)])
    loft(f'sleeve_{sign}',[(.925,sign*.289,0,.067,.073),(1.0,sign*.275,0,.080,.084),(1.10,sign*.228,0,.09,.098),(1.16,sign*.185,0,.065,.073),(1.18,sign*.16,0,.03,.035)])
    loft(f'cuff_{sign}',[(.915,sign*.29,0,.069,.076),(.923,sign*.29,0,.074,.081),(.953,sign*.284,0,.076,.082),(.959,sign*.284,0,.070,.077)])
    loft(f'forearm_{sign}',[(.70,sign*.324,.015,.044,.047),(.77,sign*.315,.009,.052,.052),(.86,sign*.30,0,.059,.060),(.945,sign*.287,0,.058,.063)])
    loft(f'shoe_{sign}',[(.015,x,.052,.082,.14),(.037,x,.052,.093,.149),(.08,x,.056,.092,.146),(.125,x,.027,.075,.115),(.15,x,0,.065,.08)])
    loft(f'sole_{sign}',[(.004,x,.052,.087,.144),(.018,x,.052,.096,.153),(.039,x,.052,.096,.153),(.047,x,.052,.091,.15)])
# Distinct collar tips and tie: actual thin meshes with solid depth.
for sign in [-1,1]:
    save_closed(f'collar_{sign}',[(sign*.025,1.196,.093),(sign*.10,1.193,.082),(sign*.145,1.125,.134),(sign*.072,1.085,.165),(sign*.025,1.196,.103),(sign*.10,1.193,.092),(sign*.145,1.125,.144),(sign*.072,1.085,.175)],[(0,1,2),(0,2,3),(4,6,5),(4,7,6),(0,4,5),(0,5,1),(1,5,6),(1,6,2),(2,6,7),(2,7,3),(3,7,4),(3,4,0)])
loft('tie',[(.824,0,.151,.002,.004),(.866,0,.157,.041,.012),(1.07,0,.168,.024,.012),(1.126,0,.143,.035,.015),(1.152,0,.128,.016,.007)],n=24)
palette={'skin':'edc5a6','white':'f0eee6','iris':'563c2e','pupil':'261d21','spark':'fff8eb','mouth':'a26356','hair':'26252d','hairlight':'302f39','blue':'8daec5','bluedark':'7395b5','gray':'55575e','navy':'303e59','shoe':'27272d','sole':'e5e0d8','belt':'28252a','metal':'a6a1a4','violet':'a84df5'}
def vec(x): return 'Vector3('+', '.join(f'{a:.6g}' for a in x)+')'
class Scene:
    def __init__(self,name):self.name=name;self.ext={};self.nodes=[]
    def group(self,name,parent='.',p=None,s=None,hide=False):
        h=f'[node name="{name}" type="Node3D"'+(f' parent="{parent}"' if parent else '')+']\n';self.nodes.append(h+(f'position = {vec(p)}\n' if p else '')+(f'scale = {vec(s)}\n' if s else '')+('visible = false\n' if hide else ''));return name if parent in ('.',None) else parent+'/'+name
    def mesh(self,name,parent,shape,mat,p=None,s=None,r=None,source='jun'):
        if shape in ('Sphere','Box'):ref=f'SubResource("{shape}")'
        else:
            key=source+'_'+shape;self.ext[key]=f'assets/characters/{source}/meshes/{shape}.obj';ref=f'ExtResource("{key}")'
        self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\n'+(f'position = {vec(p)}\n' if p else '')+(f'scale = {vec(s)}\n' if s else '')+(f'rotation_degrees = {vec(r)}\n' if r else '')+f'mesh = {ref}\nmaterial_override = SubResource("Mat_{mat}")\n')
    def save(self,who):
        resources=[]
        for k,v in palette.items(): resources.append(f'[sub_resource type="StandardMaterial3D" id="Mat_{k}"]\nalbedo_color = Color('+', '.join(f'{int(v[i:i+2],16)/255:.6f}' for i in (0,2,4))+', 1)\nroughness = 0.82\n'+('emission_enabled = true\nemission = Color(0.62, 0.15, 1, 1)\nemission_energy_multiplier = 1.1\n' if k=='violet' else ''))
        resources+=['[sub_resource type="SphereMesh" id="Sphere"]\nradius = 0.5\nheight = 1.0\nradial_segments = 40\nrings = 24\n','[sub_resource type="BoxMesh" id="Box"]\nsize = Vector3(1, 1, 1)\n'];ext=[f'[ext_resource type="ArrayMesh" path="res://{v}" id="{k}"]\n' for k,v in self.ext.items()]
        ext.insert(0, '[ext_resource type="Script" path="res://scripts/player/jun_model.gd" id="ModelScript"]\n')
        self.nodes[0] += 'script = ExtResource("ModelScript")\n'
        (P/'scenes/characters'/f'{who}_model.tscn').write_text(f'[gd_scene load_steps={len(ext)+len(resources)+1} format=3]\n\n'+'\n'.join(ext+resources+self.nodes))

S=Scene('jun');S.group('Jun',None); head=S.group('Head','.',(0,1.43,0),(.92,.88,.94))
S.mesh('Face',head,'face','skin'); S.mesh('HairCap',head,'hair_cap','hair');S.mesh('BackHair',head,'hair_back','hair')
for i in range(6): S.mesh('Fringe'+str(i),head,'fringe'+str(i),'hairlight' if i%3==1 else 'hair')
for i in range(5): S.mesh('BackLock'+str(i),head,'back_lock'+str(i),'hairlight' if i%2 else 'hair')
for sign,side in [(-1,'Left'),(1,'Right')]:
    for i in range(3): S.mesh(side+'Hair'+str(i),head,f'side_{sign}_{i}','hair')
    for part,mat in [('white','white'),('iris','iris'),('pupil','pupil'),('spark','spark'),('spark2','spark'),('lash','hair'),('brow','hair')]: S.mesh(side+part,head,side+part,mat)
    S.mesh(side+'Ear',head,'Sphere','skin',(sign*.305,-.066,.008),(.13,.19,.12))
S.mesh('Nose',head,'Sphere','skin',(0,-.079,.325),(.064,.063,.059));S.mesh('Smile',head,'smile','mouth');S.mesh('Neck','.','Sphere','skin',(0,1.20,0),(.16,.24,.17))
for sign,side in [(-1,'L'),(1,'R')]:
    S.mesh('Forearm'+side,'.',f'forearm_{sign}','skin');S.mesh('Hand'+side,'.','Sphere','skin',(sign*.325,.673,.015),(.12,.155,.11))
for mode,top,pants in [('Casual','blue','gray'),('School','white','navy')]:
    g=S.group(mode,hide=mode!='Casual');S.mesh('Shirt',g,'shirt' if mode=='Casual' else 'school_shirt','white');S.mesh('Hip',g,'hip',pants)
    if mode=='Casual': S.mesh('Overshirt',g,'overshirt','blue')
    else:
        S.mesh('Belt',g,'belt','belt'); S.mesh('Buckle',g,'Box','metal',(0,.797,.151),(.067,.033,.012));S.mesh('BuckleInset',g,'Box','belt',(0,.797,.159),(.047,.020,.006));S.mesh('Tie',g,'tie','navy')
    for sign,side in [(-1,'L'),(1,'R')]:
        S.mesh('Collar'+side,g,f'collar_{sign}',top); S.mesh('Sleeve'+side,g,f'sleeve_{sign}',top);S.mesh('Cuff'+side,g,f'cuff_{sign}','bluedark' if mode=='Casual' else 'white'); S.mesh('Leg'+side,g,f'leg_{sign}',pants);S.mesh('Shoe'+side,g,f'shoe_{sign}','shoe');S.mesh('Sole'+side,g,f'sole_{sign}','sole' if mode=='Casual' else 'shoe')
        if mode=='Casual':
            for i in range(3):S.mesh('Lace'+side+str(i),g,'Box','white',(sign*.103,.119-i*.012,.07+i*.025),(.075,.009,.014))
    for i,y in enumerate([.78,.86,.94,1.02]):
        if mode=='Casual': S.mesh('Button'+str(i),g,'Sphere','white',(-.11,y,.163 if y<.9 else .15),(.026,.026,.015))
night=S.group('NightmareEyes',head,hide=True)
for side in ['Left','Right']: S.mesh(side+'VioletIris',night,side+'iris','violet')
S.save('jun')
