"""Reproduz cenário e áudio originais do plano 01 (stdlib + numpy para áudio)."""
from pathlib import Path
import math, random, wave
ROOT=Path(__file__).resolve().parents[2]
random.seed(80)
resources=[]; nodes=[]
def resource(typ,id,props):
    resources.append(f'[sub_resource type="{typ}" id="{id}"]\n'+ '\n'.join(f'{k} = {v}' for k,v in props.items())+'\n')
def vec(v): return 'Vector3('+', '.join(f'{x:.5f}' for x in v)+')'
def color(h): return 'Color('+', '.join(str(round(int(h[i:i+2],16)/255,5)) for i in (0,2,4))+', 1)'
colors={'grass':'97b878','path':'d8bf92','edge':'bfac83','bark':'78513e','leaf1':'6f9c62','leaf2':'8ab76e','leaf3':'a9c77b','wood':'a8754e','metal':'505e55','stone':'b0b8a5','pink':'eb9eb2','cream':'fff1c7','yellow':'f3d17a','water':'7ab6c9','hill':'a3bd83','cloud':'fff8e6'}
for n,h in colors.items(): resource('StandardMaterial3D','mat_'+n,{'albedo_color':color(h),'roughness':'0.92'})
for mat in colors:
    for kind,typ,props in [('box','BoxMesh',{'size':'Vector3(1, 1, 1)'}),('sphere','SphereMesh',{'radius':'0.5','height':'1.0','radial_segments':'12','rings':'8'}),('cylinder','CylinderMesh',{'top_radius':'0.5','bottom_radius':'0.5','height':'1.0','radial_segments':'12'})]:
        resource(typ,kind+'_'+mat,{'material':f'SubResource("mat_{mat}")',**props})
def obj(name,kind,mat,pos,scale,rot=0):
    nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="Park"]\nposition = {vec(pos)}\nrotation = {vec((0,rot,0))}\nscale = {vec(scale)}\nmesh = SubResource("{kind}_{mat}")\n')
obj('Ground','box','grass',(0,-.16,0),(48,.30,48))
obj('Path','box','path',(0,-.025,0),(2.85,.05,27))
for side in [-1,1]:
    obj(f'PathBorder{side+1}','box','edge',(side*1.48,-.019,0),(.12,.035,27))
# Pond to the left, seen from the camera along the path.
obj('PondBorder','cylinder','stone',(-5.8,-.01,2),(6.3,.14,8.3))
obj('Pond','cylinder','water',(-5.8,.061,2),(5.95,.035,7.95))
for i in range(7):
    obj(f'PondRipple{i}','sphere','cloud',(-5.8+random.uniform(-2.1,2.1),.088,2+random.uniform(-3,3)),(.65,.012,.04))
for i,(x,z) in enumerate([(-3.3,-7),(-4.7,-3.8),(-4.0,7.7),(-7.7,-6.5),(-8.3,5.5),(-9.5,10.8),(3.9,-7.4),(5.3,-3.8),(5.8,7.9),(9.4,-1),(10.3,9.2),(-13,0),(-13,-10),(4.5,-12),(0,-14),(-5,-14),(12,-9)]):
    h=random.uniform(2.0,2.9)
    obj(f'Tree{i}Trunk','cylinder','bark',(x,h/2,z),(.32,h,.32))
    for j,(dx,dz,dy,k) in enumerate([(0,0,0,1.0),(-.65,.1,-.18,.78),(.62,.24,-.12,.82),(.1,-.62,.22,.70)]):
        obj(f'Tree{i}Crown{j}','sphere',f'leaf{j%3+1}',(x+dx,h+dy,z+dz),(2.0*k,1.8*k,2.0*k))
for i,z in enumerate([-5.4,5.4]):
    x=-2.3
    obj(f'Bench{i}Seat','box','wood',(x,.52,z),(.46,.10,1.35))
    obj(f'Bench{i}Back','box','wood',(x-.25,.87,z),(.10,.35,1.35))
    for j,d in enumerate([-.49,.49]):
        obj(f'Bench{i}Leg{j}','box','metal',(x,.25,z+d),(.31,.48,.12))
        obj(f'Bench{i}Support{j}','box','metal',(x-.24,.65,z+d),(.08,.68,.08))
for i,z in enumerate([-8,1,9]):
    x=-2.15
    obj(f'Lamp{i}Pole','cylinder','metal',(x,1.03,z),(.08,2.06,.08))
    obj(f'Lamp{i}Globe','sphere','cream',(x,2.15,z),(.29,.35,.29))
    obj(f'Lamp{i}Cap','cylinder','metal',(x,2.33,z),(.34,.10,.34))
for i in range(36):
    side=1 if i%2 else -1
    x=side*random.uniform(1.72,2.05); z=random.uniform(-10,10)
    obj(f'Flower{i}Stem','cylinder','leaf1',(x,.11,z),(.036,.22,.036))
    obj(f'Flower{i}Bloom','sphere',['pink','cream','yellow'][i%3],(x,.26,z),(.15,.105,.15))
for i in range(8):
    x=-15+4*i; z=-17+random.uniform(-2,2)
    obj(f'Hill{i}','sphere','hill',(x,-.7,z),(8,4.1,6))
# Only keep referenced mesh/materials (no redundant resources).
used={n.split('mesh = SubResource("')[1].split('"')[0] for n in nodes}
materials={'mat_'+n.split('_',1)[1] for n in used}
resources=[r for r in resources if r.split('id="')[1].split('"')[0] in used|materials]
resources.append('''[sub_resource type="Environment" id="SummerEnvironment"]
background_mode = 1
background_color = Color(0.69, 0.84, 0.93, 1)
ambient_light_source = 2
ambient_light_color = Color(1, 0.95, 0.83, 1)
ambient_light_energy = 0.78
''')
header=f'''[gd_scene load_steps={len(resources)+4} format=3]

[ext_resource type="Script" path="res://scripts/cinematics/summer_preview.gd" id="1"]
[ext_resource type="PackedScene" path="res://scenes/characters/dawn_final_model.tscn" id="2"]
[ext_resource type="AudioStream" path="res://assets/audio/cinematics/summer_01.wav" id="3"]

'''
root='''[node name="SummerPreview" type="Node3D"]
script = ExtResource("1")

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("SummerEnvironment")

[node name="Sun" type="DirectionalLight3D" parent="."]
rotation = Vector3(-0.94, -0.62, 0)
light_color = Color(1, 0.91, 0.76, 1)
light_energy = 1.15
shadow_enabled = true

[node name="Park" type="Node3D" parent="."]

[node name="Dawn" parent="." instance=ExtResource("2")]
position = Vector3(0, 0, -2.875)

[node name="Camera3D" type="Camera3D" parent="."]
projection = 1
size = 5.7
current = true
near = 0.05
far = 75.0

[node name="AudioStreamPlayer" type="AudioStreamPlayer" parent="."]
stream = ExtResource("3")
volume_db = -7.0

[node name="Interface" type="CanvasLayer" parent="."]
layer = 10

'''
(ROOT/'scenes/cinematics/summer_preview.tscn').write_text(header+'\n'.join(resources)+'\n'+root+'\n'.join(nodes),encoding='utf-8')
# Original 5-second synthesized cue; no third-party audio. Soft bell motif, wind, bird chirps.
import numpy as np
sr=44100;t=np.arange(sr*5)/sr; rng=np.random.default_rng(80)
noise=rng.normal(0,1,len(t)); smooth=np.convolve(noise,np.ones(160)/160,mode='same'); smooth/=max(abs(smooth))
y=.055*smooth*(.65+.35*np.sin(2*np.pi*.36*t))
for start,freq in [(0.1,523.25),(.65,659.25),(1.2,783.99),(1.8,880),(2.4,783.99),(3.0,659.25),(3.6,587.33),(4.1,523.25)]:
    d=t-start; mask=d>=0; x=d[mask]; env=(1-np.exp(-x*35))*np.exp(-x*3.4)
    y[mask]+=.07*env*(np.sin(2*np.pi*freq*x)+.19*np.sin(2*np.pi*freq*2*x))
for start in [.34,.51,2.1,2.27,3.5]:
    d=t-start; m=(d>=0)&(d<.13); x=d[m]; y[m]+=.045*np.sin(np.pi*x/.13)**2*np.sin(2*np.pi*(2400*x+3600*x*x))
y*=np.minimum(1,t/.18)*np.minimum(1,(5-t)/.40)
with wave.open(str(ROOT/'assets/audio/cinematics/summer_01.wav'),'wb') as w:
    w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
print('Generated',len(nodes),'mesh instances',len(resources),'subresources')
