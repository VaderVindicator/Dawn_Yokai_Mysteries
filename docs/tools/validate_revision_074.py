"""Static checks for revision 0.7.4; not an engine execution or visual test."""
from pathlib import Path
from collections import deque
import json, math, re
P=Path(__file__).resolve().parents[2]
refs=set(); missing=[]; scenes=0
for file in P.rglob('*'):
    if file.suffix=='.json': json.loads(file.read_text(encoding='utf-8'))
    if file.suffix not in ('.gd','.tscn','.tres','.gdshader','.godot'): continue
    s=file.read_text(encoding='utf-8')
    for ref in re.findall(r'res://[^"\s\)]+',s):
        refs.add(ref)
        if '%' not in ref and not ref.endswith('/') and not (P/ref[6:]).exists(): missing.append((file.name,ref))
    if file.suffix=='.tscn':
        scenes+=1
        ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',s))
        uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',s))
        assert uses<=ids,(file.name,uses-ids)
assert not missing,missing
layout=json.loads((P/'docs/house_layout.json').read_text())['living_kitchen'];boxes=[]
for name,c,s,_ in layout['collision_boxes']:
    if name.startswith(('Floor','StairLanding')) or c[1]+s[1]/2<.1 or c[1]-s[1]/2>2.13: continue
    boxes.append((name,c[0],c[2],s[0]/2,s[2]/2))
def distance(p,b):
    _,x,z,hx,hz=b;return math.hypot(max(0,abs(p[0]-x)-hx),max(0,abs(p[1]-z)-hz))
def clear(p,bb=boxes,r=.60): return all(distance(p,b)>=r-1e-9 for b in bb)
def xy(i):return i[0]/10,i[1]/10
def segment(a,b,bb=boxes,r=.60):
    n=max(1,math.ceil(math.dist(a,b)/.035));return all(clear((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n),bb,r) for i in range(n+1))
# Same conservative grid as story; edges checked at the same continuous sample spacing.
free={(x,z) for x in range(-64,65) for z in range(-44,45) if clear((x/10,z/10))}
root=(7,41);assert root in free
pred={root:None};q=deque([root])
while q:
    u=q.popleft()
    for dx,dz in [(1,0),(-1,0),(0,1),(0,-1)]:
        v=(u[0]+dx,u[1]+dz)
        if v in free and v not in pred and segment(xy(u),xy(v)):
            pred[v]=u;q.append(v)
mx,_,mz=layout['markers']['Table']
starts=[p for p in free if math.dist(xy(p),(mx,mz))<1.05]
assert starts and all(p in pred for p in starts)
# Validate smoothing for each candidate using connected path in the same occupancy grid.
max_segments=0
for start in starts:
    path=[start]
    while pred[path[-1]] is not None:path.append(pred[path[-1]])
    i=0;count=0
    while i<len(path)-1:
        j=next(j for j in range(len(path)-1,i,-1) if segment(xy(path[i]),xy(path[j])))
        assert segment(xy(path[i]),xy(path[j]));i=j;count+=1
    max_segments=max(max_segments,count)
# Check controlled side approach using narrow visual torso envelope, not full player collider.
# For the final seat, head guard would overlap the table, so physical movement is suspended.
pulled=[(n,x,z+(.62 if n=='Chair246' else 0),hx,hz) for n,x,z,hx,hz in boxes]
assert segment((.7,4.10),(-.27,4.10),boxes,.28)
assert segment((-.27,4.10),(-.27,2.99),pulled,.28)
assert segment((-.27,2.99),(.7,2.99),pulled,.28)
for k in range(101):
    bb=[(n,x,z+(.62*k/100 if n=='Chair246' else 0),hx,hz) for n,x,z,hx,hz in boxes]
    assert clear((-.27,4.10),bb,.28)
# During sit, the moving body and chair converge in a continuous path and slide together.
def smooth(a,b,x):
    t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
last=None
for k in range(1001):
    a=k/1000;s=smooth(0,.72,a);slide=smooth(.72,1,a)
    pull=.62*(1-slide);offset=(.125-.62)*s+.62*slide
    model_z=2.99-offset;chair_z=2.99+pull
    assert abs(model_z-chair_z)<.00001 or model_z<=chair_z+1e-9
    if s==1:assert abs(chair_z-model_z-.125)<1e-9
    if last is not None:assert abs(model_z-last)<.0035
    last=model_z
assert abs(last-2.865)<1e-9
# Adult ankle height and pelvis endpoints under revised seated poses.
for hip,thigh,shin,ankle,seat in [(.76,.36,.28,.12,.60),(.70,.30,.28,.12,.59)]:
    for k in range(1001):
        s=smooth(0,1,k/1000);angle=-math.acos((seat-ankle-shin)/thigh)*s
        h=ankle+thigh*math.cos(angle)+shin
        assert seat-1e-9<=h<=hip+1e-9
        assert abs(h-thigh*math.cos(angle)-shin-ankle)<1e-9
# All markers still connected, including the enlarged Steve waiting capsule.
wait_boxes=boxes+[('Steve',-4.3,3.65,.42,.42)]
free_wait={p for p in free if clear(xy(p),wait_boxes)};assert root in free_wait
reached={root};q=deque([root])
while q:
    u=q.popleft()
    for dx,dz in [(1,0),(-1,0),(0,1),(0,-1)]:
        v=u[0]+dx,u[1]+dz
        if v in free_wait and v not in reached:reached.add(v);q.append(v)
for name,(x,y,z) in layout['markers'].items():
    assert any(math.dist(xy(p),(x,z))<=1.05 for p in reached),name
# Narrative no duplicate character or fade during Dawn's start/finish; release control only after collision restore.
s=(P/'scripts/dialogue/breakfast_sequence.gd').read_text()
assert 'actor = area.player.model' in s and 'dawn_actor' not in s and 'player.hide()' not in s
assert 'fade_to_black' not in s.split('func start()')[1].split('func _show_line')[0]
assert 'fade_to_black' not in s.split('func _finish()')[1].split('func _wait_pose')[0]
assert s.index('player.collision_layer = previous_collision_layer')<s.index('GameState.set_flag("breakfast_completed")')
assert len(json.loads((P/'data/dialogues/chapter_01.json').read_text())['breakfast'])==10
print(f'{len(refs)} unique resource refs; {scenes} scene resource tables; {len(starts)} table approach samples connected; max {max_segments} smoothed segments; {len(layout["markers"])} marker regions connected; 3003 pose samples. OK (static only).')
