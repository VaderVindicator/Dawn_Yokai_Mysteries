"""Generate original editable family model scenes, +Y up/+Z front. No rig yet."""
from pathlib import Path
import numpy as np, trimesh, math
from scipy.interpolate import PchipInterpolator
P=Path(__file__).resolve().parents[2]; A=P/'assets/characters/family/meshes'; A.mkdir(parents=True,exist_ok=True)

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

# Face proportions are adapted from the approved Dawn mesh; each adult gets separate hair and clothing.
loft('makoto_back',[(.32,0,-.04,.04,.05),(.23,0,-.08,.24,.22),(.09,0,-.10,.328,.252),(-.09,0,-.16,.305,.196),(-.25,0,-.17,.19,.125),(-.30,0,-.16,.02,.02)])
loft('makoto_sweep',[(.345,-.04,.04,.03,.025),(.28,-.105,.20,.13,.085),(.19,-.19,.27,.13,.075),(.09,-.27,.25,.08,.06),(-.05,-.31,.16,.035,.045),(-.24,-.29,.14,.002,.002)])
loft('makoto_sweep_right',[(.34,.07,.04,.03,.04),(.27,.16,.18,.13,.09),(.18,.24,.23,.095,.075),(.06,.30,.19,.06,.055),(-.10,.31,.12,.025,.035),(-.22,.28,.13,.002,.002)])
loft('makoto_tail',[(.13,0,-.31,.055,.06),(.04,0,-.38,.14,.12),(-.16,.035,-.46,.16,.145),(-.38,.06,-.44,.15,.13),(-.59,.02,-.42,.12,.105),(-.78,-.055,-.40,.065,.06),(-.86,-.08,-.35,.002,.002)])
for i,x in enumerate([-.095,0,.095]):
    loft('makoto_tail_lock'+str(i),[(.03,x*.4,-.39,.04,.045),(-.20,x,-.54,.07,.062),(-.43,x+.035,-.52,.072,.06),(-.64,x*.8-.03,-.48,.054,.043),(-.83+abs(x)*.4,x*.5-.07,-.38,.002,.002)])
loft('steve_back',[(.33,0,-.02,.05,.05),(.24,0,-.08,.27,.23),(.07,0,-.10,.345,.25),(-.095,0,-.13,.32,.21),(-.21,0,-.14,.24,.135),(-.26,0,-.13,.11,.07)])
for i,x in enumerate([-.245,-.13,0,.12,.235]):
    loft('steve_wave'+str(i),[(.36+(.04 if i in (1,2) else 0),x*.6,-.01,.026,.03),(.31,x*.72,.12,.115,.11),(.23,x-.055,.24,.13,.09),(.15,x-.09,.25,.078,.055),(.075 if i==0 else .145,x-.12,.22,.002,.002)])
# Beard hugs lower face; open mouth remains visible above the curved edge.
face=[(-.345,0,.07,.005,.005),(-.32,0,.105,.135,.145),(-.27,0,.102,.225,.209),(-.18,0,.085,.299,.265),(-.065,0,.065,.335,.292),(.055,0,.045,.330,.300),(.165,0,.025,.302,.282),(.255,0,.00,.240,.217),(.315,0,-.012,.122,.117),(.337,0,-.02,.002,.002)]
fc=PchipInterpolator(np.linspace(0,1,len(face)),np.array(face),axis=0)(np.linspace(0,1,81)); front=PchipInterpolator(fc[:,0],fc[:,2:],axis=0)
def beard():
    n=80;rings=26;v=[];f=[]
    for k in range(rings+1):
        t=k/rings
        for j in range(n):
            a=2*np.pi*j/n; # higher sides, lower center around mouth; rear trimmed
            top=-.075-.145*max(0,np.sin(a))**5 if np.sin(a)>=0 else -.12
            y=-.344+(top+.344)*t;z,rx,rz=front(y);extra=.012+.015*np.sin(np.pi*t);v.append(((rx+extra)*np.cos(a),y-.004,z+(rz+extra)*np.sin(a)))
    for k in range(rings):
        for j in range(n):
            a=k*n+j;b=k*n+(j+1)%n;c=a+n;d=b+n;f.extend([(a,b,c),(b,d,c)])
    m=trimesh.Trimesh(vertices=v,faces=f,process=False);m.fix_normals();(A/'steve_beard.obj').write_text('# Beard surface\n'+'\n'.join(['v %.6f %.6f %.6f'%tuple(x) for x in m.vertices]+['vn %.6f %.6f %.6f'%tuple(x) for x in m.vertex_normals]+['s 1']+['f '+' '.join(f'{i+1}//{i+1}' for i in face) for face in m.faces])+'\n')
beard()
# Each body has distinct silhouette. Meshes use local coordinate positions, editable in Godot/Blender.
for who,w,d,hip,shoulder in [('makoto',.215,.145,.82,1.30),('steve',.28,.19,.76,1.30)]:
    loft(who+'_shirt',[(hip-.035,0,0,w*.88,d*.9),(hip+.01,0,0,w,d),(hip+.12,0,0,w*.86,d*.95),(shoulder-.10,0,0,w*1.08,d),(shoulder,0,0,w*.92,d*.86),(shoulder+.045,0,0,.082,.085)])
    loft(who+'_pants_hip',[(hip-.13,0,0,w*.70,d*.81),(hip-.06,0,0,w*.96,d*.97),(hip+.01,0,0,w*.97,d*.97),(hip+.06,0,0,w*.91,d*.9)])
    for s in [-1,1]:
        x=s*w*.49
        loft(who+'_leg'+str(s),[(.09,x,0,.074 if who=='makoto' else .097,.085),(.17,x,0,w*.38,.091),(.39,x,0,w*.42,.10),(hip-.14,x,0,w*.48,d*.74),(hip-.03,x,0,w*.48,d*.77)])
        loft(who+'_sleeve'+str(s),[(shoulder-.26,s*w*1.35,.01,.063 if who=='makoto' else .085,.071),(shoulder-.19,s*w*1.24,0,w*.38,w*.41),(shoulder-.045,s*w*.99,0,w*.42,w*.44),(shoulder+.01,s*w*.76,0,.03,.03)])
        loft(who+'_forearm'+str(s),[(shoulder-.49,s*w*1.55,.015,.048 if who=='makoto' else .06,.05),(shoulder-.34,s*w*1.44,0,w*.28,w*.30),(shoulder-.24,s*w*1.34,0,w*.32,w*.35)])
        loft(who+'_shoe'+str(s),[(.012,x,.065,.08 if who=='makoto' else .10,.145),(.035,x,.065,.09 if who=='makoto' else .115,.16),(.095,x,.055,.087 if who=='makoto' else .11,.145),(.15,x,.008,.065 if who=='makoto' else .09,.085)])
for sign in [-1,1]:
    loft('steve_workarm'+str(sign),[(.81,sign*.434,.015,.064,.067),(.88,sign*.425,.01,.075,.078),(1.04,sign*.378,.01,.093,.097),(1.12,sign*.347,0,.106,.114),(1.25,sign*.277,0,.118,.123),(1.31,sign*.213,0,.03,.03)])
for who,w,d,hip in [('makoto',.215,.145,.82),('steve',.28,.19,.76)]:
    loft(who+'_belt',[(hip+.004,0,0,w*.985,d*.985),(hip+.013,0,0,w*1.025,d*1.025),(hip+.05,0,0,w*1.025,d*1.025),(hip+.06,0,0,w*.985,d*.985)])
loft('makoto_apron',[(.56,0,.05,.24,.135),(.60,0,.05,.246,.144),(.81,0,.02,.222,.16),(1.02,0,.02,.16,.15),(1.19,0,.045,.127,.11)])
loft('steve_jacket',[(.66,0,0,.27,.20),(.77,0,0,.28,.20),(.95,0,0,.29,.21),(1.22,0,0,.32,.205),(1.30,0,0,.27,.175),(1.35,0,0,.085,.085)])

palette={'skin':'efc4a5','skin_s':'efbc98','white':'fff4e4','iris':'322723','brown':'805038','pupil':'291c1a','mouth':'a66655','blackhair':'30282a','blacklock':'3d3333','redhair':'a54c26','redlight':'bf6734','beard':'913d22','sage':'8b9968','sagedark':'6c7c51','cream':'d6b994','belt':'604632','gold':'d0ab61','blue':'52698e','bluedark':'415676','darkpants':'453b3a','shoe':'604331','sole':'40332d','apron':'f0d7ad','maroon':'753b40','suit':'483731','shirt':'e9e4d8','tie':'465679'}
def vec(x): return 'Vector3('+', '.join(f'{a:.6g}' for a in x)+')'
class Scene:
    def __init__(self,name):self.name=name;self.ext={};self.nodes=[]
    def group(self,name,parent='.',p=None,s=None,hide=False):
        h=f'[node name="{name}" type="Node3D"'+(f' parent="{parent}"' if parent else '')+']\n';self.nodes.append(h+(f'position = {vec(p)}\n' if p else '')+(f'scale = {vec(s)}\n' if s else '')+('visible = false\n' if hide else ''));return name if parent in ('.',None) else parent+'/'+name
    def mesh(self,name,parent,shape,mat,p=None,s=None,r=None,source='family'):
        if shape in ('Sphere','Box'):ref=f'SubResource("{shape}")'
        else:
            key=source+'_'+shape;self.ext[key]=f'assets/characters/{source}/meshes/{shape}.obj';ref=f'ExtResource("{key}")'
        self.nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\n'+(f'position = {vec(p)}\n' if p else '')+(f'scale = {vec(s)}\n' if s else '')+(f'rotation_degrees = {vec(r)}\n' if r else '')+f'mesh = {ref}\nmaterial_override = SubResource("Mat_{mat}")\n')
    def save(self,who):
        resources=[]
        for k,v in palette.items(): resources.append(f'[sub_resource type="StandardMaterial3D" id="Mat_{k}"]\nalbedo_color = Color('+', '.join(f'{int(v[i:i+2],16)/255:.6f}' for i in (0,2,4))+', 1)\nroughness = 0.82\n'+('cull_mode = 2\n' if k=='beard' else ''))
        resources+=['[sub_resource type="SphereMesh" id="Sphere"]\nradius = 0.5\nheight = 1.0\nradial_segments = 40\nrings = 24\n','[sub_resource type="BoxMesh" id="Box"]\nsize = Vector3(1, 1, 1)\n'];ext=[f'[ext_resource type="ArrayMesh" path="res://{v}" id="{k}"]\n' for k,v in self.ext.items()]
        (P/'scenes/characters'/f'{who}_model.tscn').write_text(f'[gd_scene load_steps={len(ext)+len(resources)+1} format=3]\n\n'+'\n'.join(ext+resources+self.nodes))
for who in ['makoto','steve']:
    m=who=='makoto'; S=Scene(who);S.group(who.capitalize(),None); head=S.group('Head','.',(0,1.57 if m else 1.53,0),(.78,.81,.80) if m else (.87,.81,.88));skin='skin' if m else 'skin_s'; hair='blackhair' if m else 'redhair'; dark='blacklock' if m else 'beard'
    def dh(n,shape,mat):S.mesh(n,head,shape,mat,source='dawn')
    dh('Face','face_soft',skin);dh('HairCap','hair_cap',hair)
    for side,sign in [('Left',-1),('Right',1)]:
        for part,mat in [('white','white'),('iris','iris' if m else 'brown'),('pupil','pupil'),('spark','white'),('spark2','white'),('lash','blackhair' if m else 'beard'),('brow',hair)]: dh(side+part,side+part,mat)
        S.mesh(side+'Ear',head,'Sphere',skin,(sign*.31,-.075,.02),(.13,.19,.12))
        if m:S.mesh(side+'Earring',head,'Sphere','gold',(sign*.34,-.16,.06),(.038,.065,.04))
    S.mesh('Nose',head,'Sphere',skin,(0,-.077,.352),(.055,.055,.055) if m else (.085,.073,.065));dh('Smile','smile_curve','mouth')
    if m:
        for i in ['back','sweep','sweep_right','tail','tail_lock0','tail_lock1','tail_lock2']:S.mesh(i,head,'makoto_'+i,'blackhair' if 'lock' not in i else 'blacklock')
        S.mesh('HairTie',head,'Sphere','maroon',(0,.08,-.35),(.15,.105,.15))
    else:
        S.mesh('BackHair',head,'steve_back',hair)
        for i in range(5):S.mesh('Wave'+str(i),head,'steve_wave'+str(i),'redlight' if i%2 else hair)
        S.mesh('Beard',head,'steve_beard','beard')
        for sign in [-1,1]:S.mesh('Moustache'+str(sign),head,'Sphere','beard',(sign*.065,-.132,.343),(.15,.046,.045),(0,0,sign*14))
    S.mesh('Neck','.','Sphere',skin,(0,1.345,0),(.19,.22,.19) if m else (.25,.23,.24))
    basic=S.group('CasualTop'); work=S.group('WorkTop',hide=True); pant='cream' if m else 'darkpants'; top='sage' if m else 'blue';w=.215 if m else .28;hip=.82 if m else .76
    S.mesh('PantsHip','.',who+'_pants_hip',pant)
    for sign in [-1,1]:
        sid='L' if sign==-1 else 'R';S.mesh('Leg'+sid,'.',who+'_leg'+str(sign),pant);S.mesh('Shoe'+sid,'.',who+'_shoe'+str(sign),'shoe');S.mesh('Arm'+sid,basic,who+'_forearm'+str(sign),skin);
        if m:S.mesh('Arm'+sid,work,who+'_forearm'+str(sign),skin)
        S.mesh('Hand'+sid,'.','Sphere',skin,(sign*w*1.55,.78,.015),(.13,.17,.13) if m else (.17,.20,.16))
        for root,mt in [(basic,top),(work,top if m else 'suit')]: S.mesh('Sleeve'+sid,root,'steve_workarm'+str(sign) if not m and root==work else who+'_sleeve'+str(sign),mt)
    for root,mt in [(basic,top),(work,top if m else 'suit')]:
        S.mesh('Shirt',root,who+'_shirt' if root==basic or m else 'steve_jacket',mt)
        S.mesh('Belt',root,who+'_belt','belt');S.mesh('Buckle',root,'Box','gold',(0,hip+.025,.16 if m else .205),(.075,.052,.025))
        for sign in [-1,1]:S.mesh('Collar'+str(sign),root,'Box','sagedark' if m else ('bluedark' if root==basic else 'shirt'),(sign*.072,1.29,.114 if m else .15),(.075,.15,.027),(0,0,sign*30))
        for i in range(3):S.mesh('Button'+str(i),root,'Sphere','gold' if m else 'shirt',(0,1.18-i*.095,.151 if m else .195),(.025,.025,.018))
    if m:
        S.mesh('Apron',work,'makoto_apron','apron');
        for sign in [-1,1]:S.mesh('ApronStrap'+str(sign),work,'Box','apron',(sign*.099,1.245,.113),(.035,.21,.026),(0,0,sign*9))
        S.mesh('ApronWaist',work,'Box','maroon',(0,.86,.14),(.46,.045,.09));S.mesh('ApronPocket',work,'Box','cream',(.09,.73,.19),(.13,.12,.02));S.mesh('Necklace',basic,'Sphere','gold',(0,1.32,.13),(.042,.06,.026))
    else:
        S.mesh('ShirtFront',work,'Box','shirt',(0,1.135,.203),(.13,.30,.025));S.mesh('Tie',work,'Box','tie',(0,1.135,.224),(.052,.28,.022));S.mesh('TieKnot',work,'Sphere','tie',(0,1.29,.227),(.065,.065,.035));S.mesh('Watch','.','Box','belt',(-w*1.52,.84,.02),(.14,.045,.13));S.mesh('WatchFace','.','Sphere','gold',(-w*1.52,.84,.09),(.065,.05,.02))
    S.save(who)
