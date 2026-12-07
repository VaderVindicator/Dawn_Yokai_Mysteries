from pathlib import Path
import numpy as np, trimesh, math, json, shutil
from scipy.interpolate import PchipInterpolator
from PIL import Image
P=Path(__file__).resolve().parents[2]; A=P/'assets/characters/dawn'; M=A/'meshes'; M.mkdir(exist_ok=True)
# Reusable, closed smooth lofts. Coordinates are in Godot's +Y up, +Z front system.
meshdata={}
def loft(name, controls, n=32, steps=24, pleats=0):
    c=np.array(controls,float); t=np.linspace(0,1,len(c)); tt=np.linspace(0,1,steps+1); q=PchipInterpolator(t,c,axis=0)(tt)
    verts=[]; uv=[]; faces=[]
    for y,x,z,rx,rz in q:
        for j in range(n):
            a=2*np.pi*j/n; f=1+(.055*min(1,max(0,(.52-y)/.15))*np.cos(pleats*a) if pleats else 0)
            verts.append((x+max(rx,.0003)*f*np.cos(a), y,z+max(rz,.0003)*f*np.sin(a)))
            uv.append((j/n,(y+.82)/1.23))
    for i in range(steps):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n;d=(i+1)*n+j;e=(i+1)*n+(j+1)%n
            faces.extend([(a,b,d),(b,e,d)])
    for k,i in enumerate([0,steps]):
        idx=len(verts); y,x,z,_,_=q[i]; verts.append((x,y,z));uv.append((.5,(y+.82)/1.23))
        for j in range(n): faces.append((idx,i*n+j,i*n+(j+1)%n))
    mesh=trimesh.Trimesh(vertices=verts,faces=faces,process=False); mesh.fix_normals(); norms=mesh.vertex_normals
    out=['# Dawn original procedural mesh; smooth normals, UVs','o '+name]+['v %.6f %.6f %.6f'%tuple(v) for v in mesh.vertices]+['vt %.6f %.6f'%tuple(v) for v in uv]+['vn %.6f %.6f %.6f'%tuple(v) for v in norms]+['s 1']
    out+=['f '+' '.join(f'{i+1}/{i+1}/{i+1}' for i in face) for face in mesh.faces]
    (M/(name+'.obj')).write_text('\n'.join(out)+'\n'); meshdata[name]=mesh
    return name
# gradient v=0 bottom, v=1 top, continuous transition
im=Image.new('RGB',(16,256)); pal=[(0,np.array([45,37,40])),(.58,np.array([45,37,40])),(.79,np.array([120,43,36])),(1,np.array([185,62,42]))]
for y in range(256):
    t=y/255
    for (a,c),(b,d) in zip(pal,pal[1:]):
        if a<=t<=b:
            w=(t-a)/(b-a); w=w*w*(3-2*w); col=tuple(np.rint(c*(1-w)+d*w).astype(int));break
    for x in range(16): im.putpixel((x,y),col)
im.save(A/'hair_gradient.png')
# Body pieces with rounded shoulders and hems; lengths/pivots match old rig.
jacket_controls=[(-.028,0,0,.18,.128),(.005,0,0,.232,.168),(.055,0,0,.235,.167),(.19,0,0,.214,.163),(.34,0,0,.222,.165),(.42,0,0,.162,.128),(.46,0,0,.09,.09)]
loft('jacket',jacket_controls,n=64,steps=48)
loft('sleeve',[(.035,0,0,.035,.045),(-.025,0,0,.093,.096),(-.12,0,0,.092,.094),(-.20,0,0,.086,.09),(-.24,0,0,.058,.062)])
loft('trouser',[(.045,0,0,.075,.087),(.005,0,0,.110,.107),(-.10,0,0,.111,.105),(-.185,0,0,.103,.103),(-.225,0,0,.101,.101),(-.255,0,0,.085,.087)])
loft('lower_trouser',[(.048,0,0,.086,.088),(.002,0,0,.105,.105),(-.075,0,0,.106,.106),(-.15,0,0,.106,.108),(-.205,0,0,.107,.109),(-.232,0,0,.096,.10),(-.244,0,0,.080,.084)])
loft('flex_pants',[(.045,0,0,.075,.087),(.005,0,0,.109,.106),(-.10,0,0,.112,.107),(-.205,0,0,.105,.104),(-.285,0,0,.106,.106),(-.355,0,0,.106,.108),(-.410,0,0,.107,.109),(-.437,0,0,.098,.10),(-.449,0,0,.081,.085)],n=48,steps=50)
loft('flex_sleeve',[(.035,0,0,.035,.045),(-.025,0,0,.093,.096),(-.10,0,0,.092,.094),(-.175,0,0,.087,.09),(-.23,0,0,.083,.086),(-.30,0,0,.083,.086),(-.32,0,0,.073,.076),(-.335,0,0,.054,.057)],n=40,steps=40)
loft('skirt',[(.605,0,0,.195,.146),(.55,0,0,.224,.16),(.43,0,0,.264,.192),(.295,0,0,.30,.225),(.285,0,0,.296,.22)],n=96,steps=12,pleats=16)
loft('shoe',[( -.275,0,.055,.085,.12),(-.263,0,.06,.115,.167),(-.22,0,.06,.12,.17),(-.155,0,.045,.105,.14),(-.13,0,.01,.075,.08)])
# Hair: continuous silhouette, layered locks, pointed ends. Long locks are gradient mapped.
loft('back_hair',[(.36,0,-.025,.045,.045),(.30,0,-.065,.235,.19),(.15,0,-.105,.357,.263),(-.07,0,-.14,.36,.252),(-.34,0,-.21,.32,.16),(-.58,0,-.225,.29,.125),(-.69,0,-.23,.16,.075),(-.74,0,-.24,.025,.015)])
for k,x in enumerate([-.28,-.19,-.095,0,.095,.19,.28]):
    end=-.65-.10*(1-abs(x)/.3)+.035*math.sin(k*2.3)
    loft('back_lock'+str(k),[(.26,x*.48,-.18,.032,.035),(.08,x*.95,-.27,.093,.074),(-.20,x,-.29,.099,.088),(-.47,x*1.10,-.29,.085,.071),(end+.08,x*1.08,-.26,.051,.045),(end,x*.90,-.24,.001,.001)],n=20)
for side in [-1,1]:
    for k in range(2):
        x=side*(.30+.035*k); z=.085-.145*k
        loft(f'side_{side}_{k}',[(.29,x*.65,.10,.03,.035),(.13,x*.95,z,.106,.105),(-.12,x,z-.025,.092,.086),(-.39,x*1.09,z-.055,.084,.077),(-.61-.07*k,x*1.12,z-.095,.05,.048),(-.70-.07*k,x*.94,z-.12,.001,.001)],n=24)
loft('hair_cap',[(.12,0,-.035,.320,.303),(.18,0,-.025,.338,.310),(.25,0,-.02,.302,.268),(.31,0,-.02,.205,.190),(.36,0,-.025,.048,.055),(.372,0,-.025,.002,.002)],n=64,steps=36)
# Swept fringe pieces, each with tapered point; keep eyes clear.
fringes=[[(.34,-.13,.09,.025,.04),(.27,-.19,.22,.10,.075),(.17,-.25,.27,.115,.064),(.065,-.31,.26,.07,.045),(-.02,-.37,.21,.002,.003)],[(.35,-.055,.095,.03,.04),(.29,-.10,.26,.11,.075),(.20,-.13,.33,.115,.058),(.12,-.16,.34,.063,.04),(.075,-.20,.32,.002,.003)],[(.36,.025,.095,.03,.04),(.29,.04,.26,.12,.076),(.18,.085,.345,.128,.06),(.085,.135,.35,.07,.039),(.035,.16,.34,.002,.003)],[(.33,.12,.08,.03,.04),(.26,.20,.23,.1,.079),(.17,.26,.29,.10,.064),(.07,.31,.245,.06,.043),(-.015,.355,.20,.002,.003)]]
for i,c in enumerate(fringes): loft(f'fringe{i}',c,n=24)
# Face: fuller cheeks and a soft chin. All facial decals are conforming 3D meshes,
# not floating eyeballs. Front (+Z) surface sampled from the very same loft.
face_controls=[(-.345,0,.07,.005,.005),(-.32,0,.105,.135,.145),(-.27,0,.102,.225,.209),(-.18,0,.085,.299,.265),(-.065,0,.065,.335,.292),(.055,0,.045,.330,.300),(.165,0,.025,.302,.282),(.255,0,.00,.240,.217),(.315,0,-.012,.122,.117),(.337,0,-.02,.002,.002)]
loft('face_soft',face_controls,n=96,steps=80)
_fc=PchipInterpolator(np.linspace(0,1,len(face_controls)),np.array(face_controls),axis=0)(np.linspace(0,1,81))
_front=PchipInterpolator(_fc[:,0],_fc[:,2:],axis=0)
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
    (M/(name+'.obj')).write_text('\n'.join(out)+'\n');meshdata[name]=m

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
    cx=sign*.148;cy=.008; tilt=sign*.08
    patch(side+'white',cx,cy,.096,.105,.005,tilt)
    patch(side+'iris',cx-sign*.007,cy-.008,.067,.092,.009,tilt)
    patch(side+'pupil',cx-sign*.009,cy+.006,.041,.068,.013,tilt)
    patch(side+'spark',cx-.021,cy+.043,.022,.026,.017)
    patch(side+'spark2',cx+.023,cy-.044,.009,.013,.017)
    a=np.linspace(.0,np.pi,35);stroke(side+'lash',[(cx+.096*np.cos(t),cy+.106*np.sin(t)+tilt*.096*np.cos(t)) for t in a],.022,.015)
    for i in range(2):
        x=cx+sign*(.074+i*.009);y=cy+.064-i*.018
        stroke(side+'lash_tip'+str(i),[(x,y),(x+sign*.024,y+.019),(x+sign*.032,y+.029)],.016,.016)
    stroke(side+'brow',[(cx+.067*t,.146+.017*(1-t*t)+sign*.006*t) for t in np.linspace(-1,1,23)],.023,.007)
    stroke(side+'closed',[(cx+.083*t,cy-.012+.024*t*t) for t in np.linspace(-1,1,25)],.017,.009)
    patch(side+'blush',sign*.235,-.117,.045,.020,.003)
    for i in range(2):
        x=sign*(.222+i*.024);stroke(side+'blushline'+str(i),[(x,-.121),(x+.006,-.106)],.009,.007)
stroke('smile_curve',[(.046*t,-.180+.023*t*t) for t in np.linspace(-1,1,35)],.009,.007)

# Curved garment details follow the torso instead of floating in front of it.
_jc=PchipInterpolator(np.linspace(0,1,len(jacket_controls)),np.array(jacket_controls),axis=0)(np.linspace(0,1,49))
_jf=PchipInterpolator(_jc[:,0],_jc[:,2:],axis=0)
def jacket_z(x,y):
    z,rx,rz=_jf(y); return z+rz*np.sqrt(max(.002,1-(x/rx)**2))
def sample_path(points):
    return [tuple((1-t)*np.array(a)+t*np.array(b)) for a,b in zip(points,points[1:]) for t in np.linspace(0,1,14,endpoint=False)]+[points[-1]]
for side in [-1,1]:
    stroke('paj_collar'+str(side),sample_path([(side*.095,.435),(side*.15,.391),(side*.111,.338),(side*.026,.372),(0,.35)]),.019,.008,jacket_z)
    stroke('sailor_collar'+str(side),sample_path([(side*.18,.389),(side*.115,.343),(0,.293)]),.036,.009,jacket_z)
    stroke('sailor_stripe'+str(side),sample_path([(side*.173,.402),(side*.109,.36),(0,.308)]),.010,.013,jacket_z)
stroke('paj_placket',sample_path([(0,.016),(0,.12),(0,.25),(0,.35)]),.012,.007,jacket_z)
stroke('paj_pocket',sample_path([(.075,.292),(.16,.292),(.16,.227),(.15,.215),(.09,.215),(.075,.227),(.075,.292)]),.009,.008,jacket_z)
# Original model scene preserved for Makoto and legacy prototype. New scene reuses same animation script.
res=[]; nodes=[]; mats={}; ext=[]
def mat(name,color,rough=.83,tex=False):
    rgb=tuple(int(color[i:i+2],16)/255 for i in (0,2,4)); s=f'[sub_resource type="StandardMaterial3D" id="Mat_{name}"]\nalbedo_color = Color({rgb[0]:.5f}, {rgb[1]:.5f}, {rgb[2]:.5f}, 1)\nroughness = {rough}\n'
    if tex:s+='albedo_texture = ExtResource("gradient")\n'
    res.append(s); mats[name]=name
for args in [('skin','f2c7aa'),('hair','2d2528'),('gradient','ffffff',.83,True),('paj','b18ac3'),('trim','e1c5e0'),('slipper','9d74b6'),('navy','39405d'),('cardigan','c6a27e'),('white','f7ecdf'),('iris','815238',.6),('pupil','35201e',.45),('lash','352528'),('blush','efaa98'),('mouth','a35e5b'),('gold','edc779',.55),('red','a63740'),('shoe','513b32'),('denim','64839f'),('sole','dfcbb7'),('ivory','fff0d9'),('clipred','ad3c38')]:mat(*args)
res.append('[sub_resource type="SphereMesh" id="Sphere"]\nradius = 0.5\nheight = 1.0\nradial_segments = 32\nrings = 16\n')
res.append('[sub_resource type="BoxMesh" id="Box"]\nsize = Vector3(1, 1, 1)\n')
def v(a):return 'Vector3('+', '.join(f'{float(x):.6g}' for x in a)+')'
def node(name,parent=None,pos=None,rot=None,vis=True):
    s=f'[node name="{name}" type="Node3D"'+(f' parent="{parent}"' if parent is not None else '')+']\n'
    if parent is None:s+='script = ExtResource("script")\n'
    if pos is not None:s+='position = '+v(pos)+'\n'
    if rot is not None:s+='rotation_degrees = '+v(rot)+'\n'
    if not vis:s+='visible = false\n'
    nodes.append(s);return name if parent=='.' else (parent+'/'+name if parent else '.')
def mesh(name,parent,material,pos=(0,0,0),scale=(1,1,1),rot=None,shape='Sphere',vis=True):
    s=f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\nposition = {v(pos)}\nscale = {v(scale)}\n'
    if rot is not None:s+='rotation_degrees = '+v(rot)+'\n'
    if not vis:s+='visible = false\n'
    s+=('mesh = SubResource("'+shape+'")\n' if shape in ['Sphere','Box'] else 'mesh = ExtResource("m_'+shape+'")\n')+f'material_override = SubResource("Mat_{material}")\n';nodes.append(s)
def outfit(parent,id): return node('Outfit_'+id,parent,vis=id=='pajamas')
def bar(name,parent,material,a,b,width,depth=None):
    a=np.array(a);b=np.array(b);d=b-a; angle=-math.degrees(math.atan2(d[0],d[1]));mesh(name,parent,material,(a+b)/2,(width,np.linalg.norm(d)+width*.3,depth or width),(0,0,angle))
node('DawnModel'); B=node('Body','.'); U=node('UpperBody',B,(0,.54,0)); H=node('Head',U,(0,.755,0))
# Head and expression; eye assemblies are separate to support closing during wakeup.
mesh('Face',H,'skin',shape='face_soft');mesh('HairBack',H,'gradient',shape='back_hair');mesh('HairCap',H,'hair',shape='hair_cap')
for k in range(7):mesh('BackLock'+str(k),H,'gradient',shape='back_lock'+str(k))
for sign,side in [(-1,'Left'),(1,'Right')]:
    mesh(side+'Ear',H,'skin',(sign*.318,-.028,.06),(.119,.148,.125));mesh(side+'EarInner',H,'blush',(sign*.341,-.026,.104),(.052,.074,.025))
    for k in range(2):mesh(side+'Lock'+str(k),H,'gradient',shape=f'side_{sign}_{k}')
    eye=node(side+'EyeGroup',H)
    for suffix,material in [('white','white'),('iris','iris'),('pupil','pupil'),('spark','white'),('spark2','white'),('lash','lash'),('lash_tip0','lash'),('lash_tip1','lash')]:
        mesh(suffix,eye,material,shape=side+suffix)
    mesh(side+'ClosedEye',H,'lash',shape=side+'closed',vis=False)
    mesh(side+'Brow',H,'hair',shape=side+'brow')
    mesh(side+'Blush',H,'blush',shape=side+'blush')
    for j in range(2):mesh(side+'BlushLine'+str(j),H,'mouth',shape=side+'blushline'+str(j))
for k in range(4):mesh('Fringe'+str(k),H,'hair',shape='fringe'+str(k))
mesh('Nose',H,'skin',(0,-.077,face_z(0,-.077)-.005),(.041,.039,.040))
mesh('Smile',H,'mouth',shape='smile_curve')
# Pirate hair clip, side of fringe (Dawn's right, viewer left in front view).
C=node('PirateSkullClip',H,(-.245,.195,.327),(0,-22,-17))
for j,(a,b) in enumerate([((-.064,-.046,.035),(.064,.038,.035)),((-.064,.038,.035),(.064,-.046,.035))]):
    bar('Bone'+str(j),C,'ivory',a,b,.024,.023)
    for l,p in enumerate([a,b]):mesh('BoneEnd%d%d'%(j,l),C,'ivory',p,(.032,.029,.025))
mesh('Skull',C,'ivory',(0,.008,.036),(.108,.091,.04));mesh('Jaw',C,'ivory',(0,-.037,.035),(.064,.051,.035));
for sign in [-1,1]:mesh('Socket'+str(sign),C,'lash',(sign*.023,.01,.057),(.025,.029,.012))
mesh('Nasal',C,'lash',(0,-.018,.057),(.012,.017,.009));mesh('Bandana',C,'clipred',(0,.05,.038),(.111,.035,.041),(0,0,-5));mesh('Knot',C,'clipred',(-.062,.034,.037),(.035,.03,.025));mesh('RibbonTail',C,'clipred',(-.083,.014,.034),(.058,.022,.025),(0,0,35))
# Neck, body, articulated costume groups.
mesh('Neck',U,'skin',(0,.49,0),(.16,.18,.16))
for id,top in [('pajamas','paj'),('school','navy'),('cardigan','cardigan'),('casual','white')]:
    g=outfit(U,id);mesh('Jacket',g,top,shape='jacket')
    if id=='pajamas':
        mesh('Placket',g,'trim',shape='paj_placket')
        for j,y in enumerate([.12,.23,.34]):mesh('Button'+str(j),g,'gold',(0,y,jacket_z(0,y)+.008),(.040,.040,.024))
        for sign in [-1,1]:mesh('Collar'+str(sign),g,'trim',shape='paj_collar'+str(sign))
        mesh('Pocket',g,'trim',shape='paj_pocket')
        mesh('Hem',g,'trim',(0,.055,0),(.481,.025,.35))
    elif id in ('school','cardigan'):
        for sign in [-1,1]:
            mesh('SailorCollar'+str(sign),g,'navy' if id=='cardigan' else 'white',shape='sailor_collar'+str(sign))
            mesh('CollarStripe'+str(sign),g,'white',shape='sailor_stripe'+str(sign))
            mesh('Bow'+str(sign),g,'red',(sign*.06,.295,.193),(.12,.079,.04),(0,0,sign*17));bar('TieTail'+str(sign),g,'red',(0,.289,.20),(sign*.046,.156,.183),.053,.027)
        mesh('BowKnot',g,'red',(0,.293,.217),(.06,.06,.035));mesh('BackCollar',g,'navy',(0,.366,-.145),(.29,.17,.045));
    else:
        mesh('NeckTrim',g,'slipper',(0,.424,.018),(.28,.062,.25));mesh('Hem',g,'white',(0,.05,0),(.48,.035,.34))
for id,material in [('pajamas','paj'),('school','navy'),('cardigan','navy'),('casual','denim')]:
    g=outfit(B,id)
    if id in ('school','cardigan'):mesh('PleatedSkirt',g,material,(0,.06,0),shape='skirt')
    else:mesh('Hips',g,material,(0,.555,0),(.394,.115,.277))
for sign,side in [(-1,'Left'),(1,'Right')]:
    L=node(side+'Leg',B,(sign*.126,.54,0)); nodes[-1]+='scale = Vector3(1, 1.125, 1)\n'; K=node('Knee',L,(0,-.205,0)); AR=node(side+'Arm',U,(sign*.242,.37,0),(0,0,sign*11)); E=node('Elbow',AR,(sign*.025,-.175,0))
    mesh('Hand',E,'skin',(0,-.185,.008),(.142,.176,.135));mesh('Thumb',E,'skin',(-sign*.048,-.168,.049),(.053,.076,.059))
    for id,top in [('pajamas','paj'),('school','navy'),('cardigan','cardigan'),('casual','white')]:
        ar=outfit(AR,id); el=outfit(E,id); lg=outfit(L,id); kn=outfit(K,id)
        if id=='casual':mesh('Sleeve',ar,top,(sign*.025,0,0),(1,.72,1),shape='sleeve')
        else:mesh('FlexSleeve',ar,top,(sign*.025,0,0),shape='flex_sleeve')
        if id=='casual':
            mesh('SleeveTrim',ar,'slipper',(sign*.025,-.133,0),(.19,.042,.195));mesh('Forearm',el,'skin',(0,-.06,0),(.157,.245,.157));
        else:
            mesh('Cuff',el,'trim' if id=='pajamas' else 'white',(0,-.124,0),(.165,.034,.174));
            if id!='pajamas':mesh('CuffStripe',el,'white',(0,-.09,0),(.168,.019,.177))
        if id=='pajamas':
            mesh('FlexPants',lg,'paj',shape='flex_pants');mesh('Hem',kn,'trim',(0,-.20,0),(.229,.023,.232));mesh('Slipper',kn,'slipper',shape='shoe')
        else:
            mesh('UpperLeg',lg,'denim' if id=='casual' else 'skin',shape='trouser');mesh('LowerLeg',kn,'skin',(0,-.071,0),(.176,.207,.176))
            if id=='casual':mesh('ShortHem',lg,'denim',(0,-.174,0),(.224,.035,.225));mesh('Sock',kn,'white',(0,-.157,0),(.18,.15,.18));mesh('Sneaker',kn,'slipper',shape='shoe');mesh('Sole',kn,'sole',(0,-.255,.058),(.243,.033,.348));mesh('ToeCap',kn,'sole',(0,-.215,.174),(.21,.10,.15));
            else:mesh('KneeSock',kn,'navy',(0,-.087,0),(.188,.204,.186));mesh('Loafer',kn,'shoe',shape='shoe');mesh('LoaferBand',kn,'shoe',(0,-.158,.08),(.20,.035,.086))
        if id=='casual':
            for j in range(3):mesh('Lace'+str(j),kn,'white',(0,-.133-j*.011,.027+j*.039),(.118,.019,.023))
# emit scene
ext=['[ext_resource type="Script" path="res://scripts/player/dawn_prototype_model.gd" id="script"]','[ext_resource type="Texture2D" path="res://assets/characters/dawn/hair_gradient.png" id="gradient"]']
for name in meshdata:ext.append(f'[ext_resource type="ArrayMesh" path="res://assets/characters/dawn/meshes/{name}.obj" id="m_{name}"]')
scene='[gd_scene load_steps=%d format=3]\n\n'%(1+len(ext)+len(res))+'\n\n'.join(ext+res+nodes)+'\n'
(P/'scenes/characters/dawn_final_model.tscn').write_text(scene)
print('Meshes:',len(meshdata),'nodes:',len(nodes),'triangles unique:',sum(len(x.faces) for x in meshdata.values()))
