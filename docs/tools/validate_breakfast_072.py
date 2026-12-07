"""Checks only static integrity and analytic pose bounds; not a Godot runtime test."""
from pathlib import Path
import re, math, json
root = Path(__file__).resolve().parents[2]
refs=set(); missing=[]
for p in root.rglob('*'):
    if p.suffix in ('.tscn','.tres','.gd','.gdshader','.godot'):
        for ref in re.findall(r'res://[^"\s\)]+', p.read_text(encoding='utf-8')):
            refs.add(ref)
            # Some scripts contain dynamic paths or formatted resource names.
            if '%' not in ref and not (root/ref[6:]).exists() and not ref.endswith('/'):
                missing.append((str(p.relative_to(root)),ref))
assert not missing, missing
for p in root.rglob('*.json'):
    json.loads(p.read_text(encoding='utf-8'))
scene=(root/'scenes/characters/breakfast_preview.tscn').read_text()
ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',scene))
uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',scene))
assert uses <= ids, uses-ids
assert int(re.search(r'load_steps=(\d+)',scene).group(1)) == len(ids)+1
for i in [240,247,254]:
    for name in [f'Seat{i}',f'ChairBack{i+1}']+[f'ChairLeg{x}' for x in range(i+2,i+6)]:
        assert f'name="{name}"' in scene,name
for i in [267,272,277]:
    for n,j in [('Plate',0),('Toast',1),('EggWhite',2),('Yolk',3),('Mug',4)]:
        assert f'name="{n}{i+j}"' in scene
samples=0
for hip,thigh,shin,ankle in [(.76,.36,.28,.12),(.70,.30,.28,.12)]:
    for k in range(1001):
        t=k/1000;s=t*t*(3-2*t)
        angle=-math.acos((.56-ankle-shin)/thigh)*s
        h=ankle+thigh*math.cos(angle)+shin
        assert abs(h-thigh*math.cos(angle)-shin-ankle)<1e-9
        assert .56-1e-9<=h<=hip+1e-9
        samples+=1
# Two-link reach checks across representative segment lengths and distances.
for a,b in [(.177,.185),(.248,.244),(.255,.248)]:
    for k in range(1001):
        d=min(a+b-.002,max(abs(a-b)+.002,k/1000))
        along=(a*a+d*d-b*b)/(2*d)
        h=math.sqrt(max(0,a*a-along*along))
        assert abs(math.hypot(along,h)-a)<1e-9
        assert abs(math.hypot(d-along,h)-b)<1e-9
        samples+=1
print(f'{len(refs)} unique resource references; {len(ids)} scene resources; {samples} analytic samples. OK (static only).')
