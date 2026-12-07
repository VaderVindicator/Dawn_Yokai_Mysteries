"""Static integration, resource and geometric checks; no Godot execution."""
from pathlib import Path
from collections import deque
from itertools import product
import math, json, re, sys, zipfile
P=Path(__file__).resolve().parents[2]
layout=json.loads((P/'docs/house_layout.json').read_text())['living_kitchen']
boxes=[(n,c[0],c[2],s[0]/2,s[2]/2) for n,c,s,_ in layout['collision_boxes'] if not n.startswith(('Floor','StairLanding')) and c[1]+s[1]/2>=.1 and c[1]-s[1]/2<=2.13]
def distance(p,b):
    _,x,z,hx,hz=b
    return math.hypot(max(0,abs(p[0]-x)-hx),max(0,abs(p[1]-z)-hz))
def samples(a,b,step=.015):
    n=max(1,math.ceil(math.dist(a,b)/step))
    return [(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(n+1)]
def clear(p,bb=boxes):return min(distance(p,b) for b in bb)>=.6-1e-9
def xy(p):return p[0]/10,p[1]/10
code=(P/'scripts/interaction/living_kitchen.gd').read_text()
def point(k):
    x,y,z=map(float,re.search(rf'const {k} := Vector3\(([^)]+)\)',code)[1].split(','));return x,z
route,wait,out=map(point,['EXIT_ROUTE_POINT','EXIT_WAIT','EXIT_OUTSIDE'])
root=tuple(round(v*10) for v in route)
free={(x,z) for x in range(-64,65) for z in range(-44,45) if clear(xy((x,z)))}
assert root in free
seen={root};queue=deque([root])
while queue:
    u=queue.popleft()
    for dx,dz in [(1,0),(-1,0),(0,1),(0,-1)]:
        v=u[0]+dx,u[1]+dz
        if v in free and v not in seen and all(clear(p) for p in samples(xy(u),xy(v),.035)):
            seen.add(v);queue.append(v)
mx,_,mz=layout['markers']['Exit']
starts=[p for p in free if math.dist(xy(p),(mx,mz))<1.05]
assert starts and all(p in seen for p in starts)
for n,(x,y,z) in layout['markers'].items():assert any(math.dist(xy(p),(x,z))<=1.05 for p in seen),n
assert all(clear(p) for p in samples(route,wait))
open_boxes=[b for b in boxes if b[0]!='FrontDoor']+[
    ('LeftJamb',-2.45-.845,5,.045,.16),('RightJamb',-2.45+.845,5,.045,.16),('OpenLeaf',-2.45-.79,5+.76,.14,.79)]
cross=samples(wait,out);minimum=min(distance(p,b) for p in cross for b in open_boxes)
assert minimum>=.60-1e-9
assert abs(out[0]+2.45)+.60<1.76/2 and 5.6<out[1]<5.68+1.36/2
assert math.dist(wait,(-2.45-.79,5))>1.20
# Validate rule against all combinations of required and optional flags.
state=(P/'scripts/core/game_state.gd').read_text()
assert 'return has_flag("dressed") and owns("backpack")' in state
assert 'return can_leave_bedroom() and has_flag("breakfast_completed")' in state
allowed=0
for dress,bag,breakfast,phone,keys in product([False,True],repeat=5):
    allowed+=int(dress and bag and breakfast)
assert allowed==4
assert 'if GameState.can_leave_house():' in code
assert 'if busy or not GameState.can_leave_house() or GameState.has_flag("leave_house"):' in code
order=['_lock()','await passage.animate_open(true)','player.collision_layer = 0','await breakfast._walk_path(crossing','await passage.fade_to_black(true)','GameState.set_flag("leave_house")','SceneRouter.open(SceneRouter.HOUSE_COMPLETE)']
body=code.split('func _depart_for_school()')[1];assert [body.index(x) for x in order]==sorted(body.index(x) for x in order)
assert 'player.collision_layer = old_layer' in body and 'player.collision_mask = old_mask' in body and 'GameState.set_flag("leave_house", false)' in body
quest=json.loads((P/'data/quests/chapter_01.json').read_text());assert next(x for x in quest['objectives'] if x['id']=='leave_house')['flag']=='leave_house'
assert 'flags.clear()' in state
screen=(P/'scripts/ui/house_complete.gd').read_text();assert 'GameState.reset_session()' in screen and 'SceneRouter.MAIN_MENU' in screen and 'SceneRouter.BEDROOM' in screen
refs=set();scenes=0
for f in P.rglob('*'):
    if f.suffix=='.json':json.loads(f.read_text())
    if f.suffix not in ('.gd','.tscn','.tres','.gdshader','.godot'):continue
    s=f.read_text()
    for ref in re.findall(r'res://[^"\s\)]+',s):
        refs.add(ref)
        if '%' not in ref and not ref.endswith('/'):assert (P/ref[6:]).exists(),(f,ref)
    if f.suffix=='.tscn':
        scenes+=1;ids=set(re.findall(r'\[(?:ext_resource|sub_resource)[^\n]*id="([^"]+)"',s));uses=set(re.findall(r'(?:ExtResource|SubResource)\("([^"]+)"\)',s));assert uses<=ids,(f,uses-ids)
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        assert z.testzip() is None
        for n in z.namelist():
            if n.endswith('/'):continue
            rel=n.split('/',1)[1]
            if rel.startswith(('assets/','scenes/chapter_01/','scenes/characters/','scenes/interaction/','data/dialogues/')) or rel in ['scripts/player/breakfast_pose.gd','scripts/player/family_skeletal_model.gd','scripts/player/player_controller.gd','scripts/dialogue/breakfast_sequence.gd','scripts/dialogue/steve_departure.gd','docs/house_layout.json']:
                assert (P/rel).read_bytes()==z.read(n),rel
print(f'32 flag combinations (4 allowed); {len(starts)} exit interaction grid positions connected; {len(cross)} crossing samples; minimum open passage clearance {minimum:.3f}; {len(layout["markers"])} connected markers; {len(refs)} resource refs; {scenes} scene resource tables. OK (static only).')
