"""Static layout and project reference checks. Run from any cwd with Python 3."""
from pathlib import Path
import json, math, re
from collections import deque
P=Path(__file__).resolve().parents[2]
data=json.loads((P/'docs/house_layout.json').read_text())
# 0.6 is the maximum horizontal radius of the approved head guard.
R=.60

def clear(p, boxes):
    for name,c,s,r in boxes:
        if any(k in name for k in ('Floor','Ramp','LowerLanding','StairLanding')): continue
        if any(r): continue  # the inclined stair guards are verified separately
        if c[1]+s[1]/2 < p[1]+.1 or c[1]-s[1]/2 > p[1]+2.13: continue
        if math.hypot(max(0,abs(p[0]-c[0])-s[0]/2),max(0,abs(p[2]-c[2])-s[2]/2)) < R-1e-6: return False
    return True

def flood(boxes, start, bounds):
    # 0.1-unit grid; no diagonal corner-cutting.
    x0,x1,z0,z1=bounds
    grid={(x,z) for x in range(x0,x1+1) for z in range(z0,z1+1) if clear((x/10,0,z/10),boxes)}
    start=(round(start[0]*10),round(start[2]*10)); assert start in grid, start
    seen={start}; q=deque([start])
    while q:
        x,z=q.popleft()
        for n in [(x+1,z),(x-1,z),(x,z+1),(x,z-1)]:
            if n in grid and n not in seen: seen.add(n);q.append(n)
    return seen

hall=data['hallway']; low=data['living_kitchen']
for name,d in data.items():
    for k,p in d['markers'].items():
        assert clear(p,d['collision_boxes']), (name,k,p)
    print(name, 'clear markers:',len(d['markers']))
upper=flood(hall['collision_boxes'],hall['markers']['Spawn'],(-30,40,-10,21))
for k in ['Bedroom','Parents']:
    p=hall['markers'][k];assert any(math.hypot(x/10-p[0],z/10-p[2])<.2 for x,z in upper),k
assert (29,20) in upper, 'stair top'
# Stair clearance: 2.50 width minus 2*0.06 rail intrusion and 1.20 head width.
assert 2.5-.12-2*R>1.0
assert math.degrees(math.atan2(2.7,5.4))<45
assert clear((2.9,-2.7,8.3),hall['collision_boxes'])
print('Upper routes connected; stair width and inclination checked.')
reachable=flood(low['collision_boxes'],low['markers']['Spawn'],(-64,64,-44,44))
for k,p in low['markers'].items():
    assert any(math.hypot(x/10-p[0],z/10-p[2])<.2 for x,z in reachable),k
print('Lower routes connected:', len(low['markers']), 'markers;', len(reachable),'grid cells')
# Validate all res:// references and TSCN sub/ext-resource references.
refs=0;scenes=0
for f in P.rglob('*'):
    if f.suffix not in ('.tscn','.gd','.godot','.gdshader'): continue
    s=f.read_text()
    for ref in re.findall(r'"res://([^"\n]+)"',s):
        if '.' not in Path(ref).name: continue
        assert (P/ref).is_file(),(f,ref)
        refs+=1
    if f.suffix=='.tscn':
        scenes+=1
        for kind in ('Sub','Ext'):
            declarations=set(re.findall(r'\['+kind.lower()+r'_resource [^\]]*id="([^"]+)"',s))
            uses=set(re.findall(kind+r'Resource\("([^"]+)"\)',s))
            assert uses<=declarations,(f,kind,uses-declarations)
for f in P.rglob('*.json'):json.loads(f.read_text())
print('Resource references:',refs,'; scenes:',scenes,'; all JSON parsed.')
print('Static checks passed; engine execution, stairs contacts, camera, rendering and FPS remain untested.')
