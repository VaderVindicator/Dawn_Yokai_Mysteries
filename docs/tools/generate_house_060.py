from pathlib import Path
import math,json
P=Path(__file__).resolve().parents[2]; A=P/'assets/environments/house'; A.mkdir(parents=True,exist_ok=True)
def v(x): return 'Vector3('+', '.join(f'{i:.6g}' for i in x)+')'
def col(s): return 'Color('+', '.join(f'{int(s[i:i+2],16)/255:.5f}' for i in (0,2,4))+', 1)'
# Smooth bevel mesh, unit dimensions; shared between decorative models.
verts=[]; norms=[]; faces=[]; R=.13; n=10
for axis in range(3):
 for sign in (-1,1):
  a=(axis+1)%3;b=(axis+2)%3; start=len(verts)
  for j in range(n+1):
   for i in range(n+1):
    p=[0.,0.,0.];p[axis]=sign*.5;p[a]=-.5+i/n;p[b]=-.5+j/n
    c=[max(-.5+R,min(.5-R,k)) for k in p]; d=[p[k]-c[k] for k in range(3)];l=math.sqrt(sum(k*k for k in d));nn=[k/l for k in d];verts.append([c[k]+R*nn[k] for k in range(3)]);norms.append(nn)
  for j in range(n):
   for i in range(n):
    q=start+j*(n+1)+i; f=(q,q+1,q+n+2,q+n+1);faces.append(f if sign>0 else f[::-1])
(A/'rounded_unit.obj').write_text('o RoundedUnit\n'+'\n'.join('v '+' '.join(f'{x:.6f}' for x in p) for p in verts)+'\n'+'\n'.join('vn '+' '.join(f'{x:.6f}' for x in p) for p in norms)+'\n'+'\n'.join('f '+' '.join(f'{i+1}//{i+1}' for i in f) for f in faces)+'\n')
colors={'cream':'f1dfc3','trim':'ad794c','wood':'c58b57','darkwood':'805238','oak':'b98255','floor':'ffffff','tile':'e5d9c7','grout':'bdad99','sage':'91a58a','sageDark':'687f6a','sofa':'a6b6a1','pillow':'e7c7a5','rose':'d9a1a0','rug':'b9c7ac','rugtrim':'e8ddc7','ivory':'e9e6df','metal':'a5a9a8','black':'303239','screen':'424f60','glass':'a8cdd9','curtain':'d6bfa1','leaf':'638b57','soil':'695242','clay':'c18c69','brass':'dec184','white':'faf0db','food':'be9660','toast':'b57b44','egg':'f3d067','red':'b15a4f','blue':'7196a7','green':'87a36e','paper':'e2d2b9','dark':'554034'}
class Scene:
 def __init__(self,name,script,center,size,shift,offset):
  self.name=name;self.ext={'Script':('Script',script),'Player':('PackedScene','res://scenes/characters/dawn_prototype.tscn'),'Camera':('Script','res://scripts/camera/follow_camera.gd'),'Door':('PackedScene','res://scenes/interaction/bedroom_door_visual.tscn'),'Round':('ArrayMesh','res://assets/environments/house/rounded_unit.obj'),'FloorTex':('Texture2D','res://assets/textures/bedroom/floor_planks.png'),'WindowTex':('Texture2D','res://assets/textures/bedroom/window_view.png')};self.res={};self.nodes=[];self.shapes=[];self.markers={};self.i=0
  for k,c in colors.items():
   s=f'albedo_color = {col(c)}\nroughness = 0.86'
   if k=='floor':s+='\nalbedo_texture = ExtResource("FloorTex")\nuv1_scale = Vector3(3, 3, 3)'
   if k=='metal':s+='\nmetallic = 0.35'
   self.res['Mat_'+k]=('StandardMaterial3D',s)
  self.res['WindowMat']=('StandardMaterial3D','albedo_texture = ExtResource("WindowTex")\nroughness = 0.8\nshading_mode = 0')
  self.res['Env']=('Environment','background_mode = 1\nbackground_color = Color(0.16, 0.17, 0.21, 1)\nambient_light_source = 2\nambient_light_color = Color(1, 0.93, 0.84, 1)\nambient_light_energy = 0.82')
  self.node(name,'Node3D',None,'script = ExtResource("Script")');self.node('WorldEnvironment','WorldEnvironment','.','environment = SubResource("Env")');self.node('Sun','DirectionalLight3D','.','rotation_degrees = Vector3(-58, 35, 0)\nlight_energy = 0.95\nshadow_enabled = true');self.node('Geometry','Node3D','.');self.node('Interactables','Node3D','.');self.node('Characters','Node3D','.');self.node('Dawn',None,'Characters','',instance='Player');self.node('Camera3D','Camera3D','.',f'projection = 1\nsize = {size}\ncurrent = true\nscript = ExtResource("Camera")\ntarget_path = NodePath("../Characters/Dawn")\nroom_center = {v(center)}\ncamera_offset = {v(offset)}\nfollow_amount = 0.28\nmax_shift = Vector2({shift[0]}, {shift[1]})');
 def node(self,name,typ,parent,body='',instance=None):
  s=f'[node name="{name}"'+(f' type="{typ}"' if typ else '')+(f' parent="{parent}"' if parent is not None else '')+(f' instance=ExtResource("{instance}")' if instance else '')+']';self.nodes.append(s+'\n'+body+'\n');return name
 def uniq(self,n): self.i+=1;return n+str(self.i)
 def resadd(self,typ,body):
  k=(typ,body)
  for id,p in self.res.items():
   if p==k:return id
  id=f'R{len(self.res)}';self.res[id]=k;return id
 def box(self,name,p,d,mat='wood',solid=False,rounded=False,rot=(0,0,0),parent='Geometry',visible=True):
  name=self.uniq(name);x=f'position = {v(p)}\nrotation_degrees = {v(rot)}';path=parent+'/'+name
  if solid:
   self.node(name,'StaticBody3D',parent,x+'\ncollision_layer = 1\ncollision_mask = 0');r=self.resadd('BoxShape3D','size = '+v(d));self.node('Collision','CollisionShape3D',path,f'shape = SubResource("{r}")');self.shapes.append((name,p,d,rot));x='';parent=path;name='Visual'
  if visible:
   if rounded: m='ExtResource("Round")';x+= '\nscale = '+v(d)
   else: m=f'SubResource("{self.resadd("BoxMesh","size = "+v(d))}")'
   self.node(name,'MeshInstance3D',parent,x+f'\nmesh = {m}\nmaterial_override = SubResource("'+('WindowMat' if mat=='window' else 'Mat_'+mat)+'")')
 def cyl(self,name,p,r,h,mat='wood',r2=None,rot=(0,0,0)):
  r2=r if r2 is None else r2; m=self.resadd('CylinderMesh',f'top_radius = {r}\nbottom_radius = {r2}\nheight = {h}\nradial_segments = 20\nrings = 1');self.node(self.uniq(name),'MeshInstance3D','Geometry',f'position = {v(p)}\nrotation_degrees = {v(rot)}\nmesh = SubResource("{m}")\nmaterial_override = SubResource("Mat_{mat}")')
 def sphere(self,name,p,d,mat):
  m=self.resadd('SphereMesh','radius = 0.5\nheight = 1.0\nradial_segments = 16\nrings = 8');self.node(self.uniq(name),'MeshInstance3D','Geometry',f'position = {v(p)}\nscale = {v(d)}\nmesh = SubResource("{m}")\nmaterial_override = SubResource("Mat_{mat}")')
 def marker(self,name,p):self.node(name,'Marker3D','Interactables','position = '+v(p));self.markers[name]=p
 def door(self,name,p,yaw):
  self.node(name,'StaticBody3D','Geometry',f'position = {v(p)}\nrotation_degrees = Vector3(0, {yaw}, 0)\ncollision_layer = 1\ncollision_mask = 0');r=self.resadd('BoxShape3D','size = Vector3(1.76, 2.38, 0.22)');self.node('Collision','CollisionShape3D','Geometry/'+name,f'position = Vector3(0, 1.19, 0)\nshape = SubResource("{r}")');self.node('BedroomDoorVisual',None,'Geometry/'+name,instance='Door');self.shapes.append((name,(p[0],p[1]+1.19,p[2]),(1.76,2.38,.22),(0,0,0)))
 def plant(self,x,y,z):
  self.cyl('Pot',(x,y+.15,z),.21,.30,'clay',.15);self.cyl('Soil',(x,y+.30,z),.18,.025,'soil')
  for i in range(6):
   t=i*math.tau/6;self.sphere('Leaves',(x+.15*math.cos(t),y+.43+(i%3)*.07,z+.15*math.sin(t)),(.24,.30,.24),'leaf')
 def window(self,x,y,z,w=2.4):
  self.box('WindowFrame',(x,y,z),(w+.16,1.36,.10),'trim');self.box('WindowView',(x,y,z+.06),(w,1.19,.035),'window');self.box('Mullion',(x,y,z+.09),(.065,1.22,.055),'ivory');self.box('Sill',(x,y-.67,z+.1),(w+.23,.12,.29),'wood')
  for side in (-1,1):
   for i in range(5):self.box('Curtain',(x+side*(w*.50-.045-i*.087),y,z+.19+(i%2)*.03),(.10,1.42,.10),'curtain',rounded=True)
  self.cyl('Rod',(x,y+.76,z+.20),.038,w+.42,'darkwood',rot=(0,0,90))
 def frame(self,x,y,z,w=.64,h=.47):
  self.box('PictureFrame',(x,y,z),(w,h,.045),'darkwood',rounded=True);self.box('PicturePaper',(x,y,z+.027),(w-.09,h-.09,.012),'paper');self.box('PictureSky',(x,y+.035,z+.036),(w-.14,h*.41,.009),'blue');self.box('PictureHill',(x,y-.07,z+.038),(w-.14,h*.28,.009),'green')
 def save(self,file):
  s=f'[gd_scene load_steps={len(self.ext)+len(self.res)+1} format=3]\n\n'+ '\n'.join(f'[ext_resource type="{t}" path="{p}" id="{id}"]' for id,(t,p) in self.ext.items())+'\n\n'+'\n\n'.join(f'[sub_resource type="{t}" id="{id}"]\n{b}' for id,(t,b) in self.res.items())+'\n\n'+'\n'.join(self.nodes);(P/file).write_text(s)
B=Scene('Hallway','res://scripts/interaction/hallway_preview.gd',(.45,-.15,2.85),15.4,(1.15,1.5),(8,10,12))
# Upper floor and outer cutaway walls. Door coordinates intentionally unchanged.
B.box('UpperFloor',(.50,-.10,.25),(8.2,.20,3.8),'floor',True)
for x,w in [(-2.95,1.30),(-.05,1.30),(3.40,2.4)]:B.box('BackWall',(x,1.3,-1.65),(w,2.6,.18),'cream',True);B.box('Baseboard',(x,.08,-1.52),(w,.16,.09),'trim')
# bedroom opening -2.3..-.7; parent's .6..2.2
for x in (-1.5,1.4):B.box('Lintel',(x,2.49,-1.65),(1.60,.22,.18),'cream',True)
B.door('BedroomDoor',(-1.5,0,-1.65),180);B.door('ParentsDoor',(1.4,0,-1.65),180)
B.box('LeftWall',(-3.60,1.3,.25),(.18,2.6,3.8),'cream',True);B.box('LeftTrim',(-3.46,.08,.25),(.10,.16,3.8),'trim')
B.box('UpperRightGuard',(4.60,1.3,.25),(.18,2.6,3.8),solid=True,visible=False)
# Front cutaway guard; gap into staircase at x 1.65..4.15.
for x,w in [(-.975,5.25),(4.375,.45)]:
 B.box('FrontGuard',(x,1.3,2.15),(w,2.6,.15),solid=True,visible=False)
 B.box('LowRailing',(x,.12,2.10),(w,.24,.13),'darkwood')
# Entry landing and stair: 18 visible treads, a continuous physics ramp.
x=2.9; z0=2.15; length=5.4; drop=2.7; width=2.5; angle=math.degrees(math.atan2(drop,length)); rad=math.radians(angle)
B.box('StairRamp',(x,-drop/2-.10*math.cos(rad),z0+length/2-.10*math.sin(rad)),(width,.20,math.hypot(length,drop)),'wood',True,rot=(angle,0,0),visible=False)
for i in range(18):
 z=z0+(i+.5)*length/18; y=-(i+.5)*drop/18
 B.box('Tread',(x,y-.075,z),(width,.15,length/18+.002),'wood');B.box('Nosing',(x,y-.018,z+.13),(width+.025,.036,.05),'darkwood',rounded=True)
 # Side stringers below treads, not in path.
 for s in (-1,1):B.box('Stringer',(x+s*1.22,y-.28,z),(.14,.46,.30),'darkwood')
for s in (-1,1):
 sx=x+s*1.25
 B.box('StairGuard',(sx,-drop/2+.95,z0+length/2),(.12,2.2,math.hypot(length,drop)),'wood',True,rot=(angle,0,0),visible=False)
 B.box('Handrail',(sx,-drop/2+1.0,z0+length/2),(.12,.13,math.hypot(length,drop)),'darkwood',rounded=True,rot=(angle,0,0))
 for i in range(10):
  t=i/9;B.box('Baluster',(sx,-drop*t+.5,z0+length*t),(.085,1.0,.085),'trim',rounded=True)
B.box('LowerLanding',(x,-drop-.10,8.35),(width,.2,1.6),'floor',True)
for s in (-1,1):B.box('LandingGuard',(x+s*1.25,-drop+1.3,8.35),(.15,2.6,1.6),solid=True,visible=False)
B.box('EndGuard',(x,-drop+1.3,9.15),(width,2.6,.15),solid=True,visible=False)
# hall furnishing, away from door trajectory
B.box('HallConsole',(-3.05,.50,1.12),(.64,1.0,1.15),'wood',True,True);B.box('ConsoleTop',(-3.05,1.04,1.12),(.73,.10,1.23),'darkwood',rounded=True);B.plant(-3.05,1.1,1.35)
B.frame(-.05,1.78,-1.53,.72,.55);B.frame(3.35,1.77,-1.53,.85,.65)
B.box('HallRunner',(0,.012,1.08),(3.4,.024,.88),'rug',rounded=True);B.box('RunnerInset',(0,.028,1.08),(3.24,.012,.72),'rugtrim',rounded=True);B.box('RunnerCenter',(0,.038,1.08),(3.10,.012,.58),'rug',rounded=True)
B.marker('Bedroom',(-1.5,0,.35));B.marker('Parents',(1.4,0,-.58));B.marker('Downstairs',(x,-drop,8.38));B.marker('Spawn',(-1.5,0,.35));B.marker('ReturnFromDownstairs',(x,-drop,8.30));B.save('scenes/chapter_01/hallway.tscn')
# Lower floor. Coordinates: left living / right kitchen, entrance opposite stair landing.
L=Scene('LivingKitchen','res://scripts/interaction/living_kitchen.gd',(0,.65,0),15.3,(.9,.65),(9,11,13))
L.box('Floor',(0,-.10,0),(14,.2,10),'floor',True)
# Kitchen tiled zone (non-colliding visual surface, slight clearance above floor).
L.box('KitchenTile',(3.75,.006,-.5),(6.5,.012,8.6),'grout')
for i in range(9):
 for j in range(12):L.box('Tile',(.5+(i+.5)*6.5/9,.016,-4.8+(j+.5)*8.6/12),(6.5/9-.024,.016,8.6/12-.024),'tile')
# Back opening is a continuous landing; lower cutaway front/right walls are invisible for camera.
for x,w in [(-4.175,5.65),(4.175,5.65)]:L.box('BackWall',(x,1.42,-5),(w,2.84,.18),'cream',True);L.box('Baseboard',(x,.09,-4.87),(w,.18,.09),'trim')
L.box('LeftWall',(-7,1.42,0),(.18,2.84,10),'cream',True);L.box('LeftTrim',(-6.87,.09,0),(.09,.18,10),'trim')
L.box('RightGuard',(7,1.42,0),(.18,2.84,10),solid=True,visible=False)
for x,w in [(-3.975,6.05),(3.975,6.05)]:L.box('FrontGuard',(x,1.42,5),(w,2.84,.18),solid=True,visible=False);L.box('FrontThreshold',(x,.12,4.97),(w,.24,.12),'trim')
# Back landing: stairs actually traversed in upper scene; show landing and low steps beyond threshold.
L.box('StairLanding',(0,-.1,-5.65),(2.7,.2,1.3),'floor',True)
for s in (-1,1):
 L.box('LandingSide',(s*1.35,1.0,-5.65),(.14,2.2,1.3),'cream',True);L.box('LandingRail',(s*1.35,1.08,-5.65),(.12,.13,1.3),'darkwood',rounded=True)
L.box('LandingEnd',(0,1.42,-6.3),(2.7,2.84,.18),'cream',True)
for i in range(3):L.box('StairHint',(0,.08+i*.16,-5.93-i*.15),(2.3,.16+i*.32,.15),'wood')
L.door('FrontDoor',(0,0,5),0);L.door('ServiceDoor',(5.65,0,-5),180)
# Service door is decorative in front of closed wall; no access this stage.
L.window(-3.55,1.93,-4.87,3.05);L.window(2.65,1.96,-4.87,2.45)
# Living room: sofa faces left to media wall. Side/end routes remain wide.
L.box('LivingRug',(-4.0,.012,.05),(4.9,.024,4.1),'rug',rounded=True);L.box('RugBorder',(-4.0,.028,.05),(4.72,.012,3.92),'rugtrim',rounded=True);L.box('RugCenter',(-4.0,.040,.05),(4.55,.012,3.75),'rug',rounded=True)
L.box('Sofa',(-2.58,.51,.12),(1.24,1.02,3.0),'sofa',True,True);L.box('SofaBack',(-2.04,1.0,.12),(.26,.94,2.98),'sageDark',rounded=True)
for zz in (-.85,.12,1.09):
 L.box('Seat',(-2.72,.68,zz),(.84,.22,.90),'sofa',rounded=True);L.box('BackCushion',(-2.21,1.01,zz),(.22,.67,.88),'sofa',rounded=True)
for zz in (-1.32,1.56):L.box('Arm',(-2.63,.91,zz),(1.13,.46,.22),'sageDark',rounded=True)
for zz,c in [(-.77,'pillow'),(.99,'rose')]:L.box('Pillow',(-2.48,1.02,zz),(.32,.48,.50),c,rounded=True,rot=(8,0,15))
L.box('MediaConsole',(-6.34,.42,.04),(1.0,.84,3.5),'wood',True,True);L.box('MediaTop',(-6.34,.89,.04),(1.07,.10,3.58),'darkwood',rounded=True)
for zz in (-1.1,.05,1.2):L.box('MediaDrawer',(-5.82,.46,zz),(.035,.54,1.07),'oak',rounded=True);L.box('Pull',(-5.78,.46,zz),(.06,.055,.21),'brass',rounded=True)
L.box('TVStand',(-6.30,.98,.04),(.60,.12,1.10),'black',rounded=True);L.box('TV',(-6.43,1.67,.04),(.16,1.28,2.2),'black',True,True);L.box('Screen',(-6.335,1.67,.04),(.035,1.12,2.03),'screen',rounded=True)
L.box('CoffeeTable',(-4.48,.40,.10),(1.12,.80,1.65),'wood',True,True);L.box('CoffeeTop',(-4.48,.83,.10),(1.21,.13,1.75),'oak',rounded=True);L.box('Magazine',(-4.61,.91,.31),(.31,.045,.42),'blue',rounded=True,rot=(0,18,0));L.cyl('Cup',(-4.22,.99,-.20),.08,.17,'ivory');L.plant(-6.30,.94,1.48)
L.box('Sideboard',(-5.70,.56,-4.20),(1.65,1.12,.83),'wood',True,True);L.box('SideTop',(-5.70,1.16,-4.20),(1.74,.12,.92),'darkwood',rounded=True)
for xx in (-6.10,-5.5):L.box('PhotoFrame',(xx,1.45,-4.30),(.42,.50,.07),'darkwood',rounded=True,rot=(-12,0,0));L.box('Photo',(xx,1.46,-4.25),(.33,.40,.02),'paper',rot=(-12,0,0))
L.plant(-4.65,0,-4.18);L.frame(-5.8,2.05,-4.88,.70,.55)
# Kitchen runs along east wall, open access from center.
L.box('Fridge',(6.05,1.13,-3.38),(1.48,2.26,1.48),'ivory',True,True);L.box('FreezerSeam',(5.295,1.58,-3.38),(.025,.04,1.32),'metal');L.box('FridgeHandle',(5.23,1.04,-3.77),(.10,.52,.10),'metal',rounded=True);L.box('FreezerHandle',(5.23,1.89,-3.77),(.10,.34,.10),'metal',rounded=True)
for zz in (-1.7,-.40,.90,2.20):
 L.box('BaseCabinet',(6.13,.51,zz),(1.42,1.02,1.28),'sage',True,True);L.box('Counter',(6.13,1.06,zz),(1.50,.14,1.29),'ivory',rounded=True);L.box('CabinetFront',(5.405,.53,zz),(.045,.84,1.18),'sageDark',rounded=True);L.box('CabinetHandle',(5.36,.83,zz),(.05,.045,.28),'brass',rounded=True)
# Stove (electric/gas-style top), oven, sink, faucet, prep objects.
L.box('StoveTop',(6.10,1.16,-1.70),(1.20,.09,1.15),'black',rounded=True)
for xx in (5.85,6.35):
 for zz in (-1.97,-1.43):L.cyl('Burner',(xx,1.225,zz),.19,.04,'metal');L.cyl('BurnerCenter',(xx,1.253,zz),.13,.035,'black')
L.box('OvenFace',(5.35,.52,-1.70),(.05,.72,1.05),'black',rounded=True);L.box('OvenGlass',(5.31,.49,-1.70),(.04,.43,.80),'screen',rounded=True)
L.box('SinkRim',(6.10,1.16,.90),(1.05,.08,.86),'metal',rounded=True);L.box('SinkBasin',(6.10,1.205,.90),(.81,.025,.63),'screen',rounded=True);L.cyl('FaucetBase',(6.56,1.36,.90),.045,.35,'metal');L.cyl('FaucetSpout',(6.39,1.53,.90),.045,.34,'metal',rot=(0,0,90))
L.box('CuttingBoard',(6.13,1.17,2.20),(.68,.07,.45),'oak',rounded=True);L.cyl('Kettle',(6.21,1.30,-.40),.23,.28,'ivory',.25);L.cyl('KettleLid',(6.21,1.46,-.40),.18,.045,'black')
# Wall cabinets hung on right hidden wall, high enough to preserve visibility and blocked by base cupboards.
for zz in (-1.7,-.40,.90):
 L.box('WallCabinet',(6.57,2.14,zz),(.72,.93,1.22),'sage',rounded=True);L.box('UpperFront',(6.19,2.14,zz),(.04,.82,1.10),'sageDark',rounded=True);L.box('UpperPull',(6.14,1.91,zz),(.05,.045,.22),'brass',rounded=True)
dining_node_start=len(L.nodes); dining_shape_start=len(L.shapes)
# Dining table and four chairs. Whole silhouettes block player, food remains decorative.
L.box('DiningTable',(2.86,.66,1.55),(2.05,1.32,1.65),'wood',True,True);L.box('DiningTop',(2.86,1.34,1.55),(2.13,.16,1.73),'oak',rounded=True)
# Visual pedestal inset so model looks like a table, not solid cube: replace collider's mesh by invisible body + tabletop/legs.
# change the just-created visual for DiningTable to hidden (collision remains).
for idx,node in enumerate(L.nodes):
 if 'parent="Geometry/DiningTable' in node and 'type="MeshInstance3D"' in node:L.nodes[idx]=node+'visible = false\n'
for xx in (2.07,3.65):
 for zz in (.98,2.12):L.box('TableLeg',(xx,.63,zz),(.14,1.26,.14),'darkwood',rounded=True)
for xx,zz,yaw in [(2.86,.19,0),(2.86,2.91,180),(1.36,1.55,90),(4.36,1.55,-90)]:
 L.box('Chair',(xx,.57,zz),(.65,1.14,.65),'wood',True,True)
 # hide collision proxy visual
 for idx in range(len(L.nodes)-1,-1,-1):
  if 'parent="Geometry/Chair' in L.nodes[idx] and 'type="MeshInstance3D"' in L.nodes[idx]:L.nodes[idx]+='visible = false\n';break
 L.box('Seat',(xx,.57,zz),(.64,.13,.64),'wood',rounded=True);a=math.radians(yaw);dx=math.sin(a)*-.28;dz=math.cos(a)*-.28;L.box('ChairBack',(xx+dx,.99,zz+dz),(.65,.77,.12),'darkwood',rounded=True,rot=(0,yaw,0))
 for dx in (-.25,.25):
  for dz in (-.25,.25):L.box('ChairLeg',(xx+dx,.26,zz+dz),(.09,.52,.09),'darkwood',rounded=True)
for xx,zz in [(2.24,1.22),(3.47,1.22),(2.86,2.04)]:
 L.cyl('Plate',(xx,1.44,zz),.23,.035,'ivory');L.box('Toast',(xx-.07,1.48,zz),(.19,.045,.22),'toast',rounded=True,rot=(0,17,0));L.sphere('EggWhite',(xx+.09,1.48,zz),(.20,.045,.17),'white');L.sphere('Yolk',(xx+.09,1.52,zz),(.10,.075,.10),'egg');L.cyl('Mug',(xx,1.52,zz-.31),.075,.18,'ivory')
L.cyl('Vase',(2.86,1.60,1.39),.13,.36,'clay',.11);L.sphere('Flowers',(2.86,1.86,1.39),(.33,.24,.30),'rose')
# Move dining set 0.65 units left, retaining a wide kitchen aisle.
import re
for i in range(dining_node_start,len(L.nodes)):
 if 'parent="Geometry"' in L.nodes[i]:
  L.nodes[i]=re.sub(r'position = Vector3\(([-.0-9]+),',lambda m: f'position = Vector3({float(m.group(1))-.65:.6g},',L.nodes[i],count=1)
for i in range(dining_shape_start,len(L.shapes)):
 name,p,d,r=L.shapes[i]; L.shapes[i]=(name,(p[0]-.65,p[1],p[2]),d,r)
# Entry genkan and shoe rack.
L.box('EntryMat',(0,.026,4.12),(1.67,.05,.88),'rug',rounded=True);L.box('ShoeCabinet',(-1.78,.54,4.42),(1.12,1.08,.65),'wood',True,True);L.box('ShoeCabinetTop',(-1.78,1.11,4.42),(1.2,.09,.74),'darkwood',rounded=True)
# Accessible interaction points; keep radius away from obstacles.
L.marker('Spawn',(0,0,-3.56));L.marker('Upstairs',(0,0,-4.42));L.marker('Sofa',(-1.24,0,.12));L.marker('TV',(-5.08,0,-1.83));L.marker('Fridge',(4.45,0,-3.38));L.marker('Stove',(4.40,0,-1.7));L.marker('Sink',(4.72,0,.90));L.marker('Table',(2.21,0,-.87));L.marker('Service',(4.25,0,-4.22));L.marker('Exit',(0,0,4.10));L.save('scenes/chapter_01/living_kitchen.tscn')
# Reproducible layout data for tests / later stage
(P/'docs'/'house_layout.json').write_text(json.dumps({'hallway':{'collision_boxes':B.shapes,'markers':B.markers},'living_kitchen':{'collision_boxes':L.shapes,'markers':L.markers}},ensure_ascii=False,indent=2))
print('scene nodes',len(B.nodes),len(L.nodes),'resources',len(B.res),len(L.res))
