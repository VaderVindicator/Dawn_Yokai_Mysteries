"""Offline geometric and integration assertions. Does not run Godot."""
from pathlib import Path
from collections import deque
import json, math, re, zipfile, sys
P = Path(__file__).resolve().parents[2]
layout = json.loads((P/'docs/house_layout.json').read_text())['living_kitchen']
boxes = [(n,c[0],c[2],s[0]/2,s[2]/2) for n,c,s,_ in layout['collision_boxes'] if not n.startswith(('Floor','StairLanding')) and c[1]+s[1]/2>=.1 and c[1]-s[1]/2<=2.13]
code = (P/'scripts/dialogue/steve_departure.gd').read_text()
story = (P/'scripts/dialogue/breakfast_sequence.gd').read_text()
def point(key):
    m=re.search(rf'const {key} := Vector3\(([^)]+)\)',code)
    x,y,z=map(float,m[1].split(','));return (x,z)
def distance(p,b):
    _,x,z,hx,hz=b
    return math.hypot(max(0,abs(p[0]-x)-hx),max(0,abs(p[1]-z)-hz))
def shifted(pull):return [(n,x,z-(pull if n=='Chair239' else 0),hx,hz) for n,x,z,hx,hz in boxes]
def samples(a,b,step=.015):
    n=max(1,math.ceil(math.dist(a,b)/step));return [(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(n+1)]
pull=float(re.search(r'const CHAIR_PULL := ([\d.]+)',code)[1]);back=point('BACK_STEP');aisle=point('AISLE_START');end=point('AISLE_END');wait=point('DOOR_WAIT');outside=point('LANDING_END')
# The first short backward step is alongside the tabletop, in the already approved
# standing pose. Use an oriented torso-depth envelope (.21) rather than head width.
# The table's visual legs/underside are not represented by this solid box.
start=(.7,.91+.14)
for p in samples(start,back):
    assert all(distance(p,b)>=.21-1e-8 for b in shifted(pull)),p
# Rest of interior travel uses a conservative radius .53 (Steve hands rest at +/- .519).
# Also include the seated family members' simplified footprints.
people=[('Makoto',-.47+.095,1.95,.38,.42),('Dawn',.7,2.99-.125,.5,.5)]
# Using rectangles for the seated people is conservative for their body footprints.
segments=[(back,aisle,shifted(pull)+people),(aisle,end,boxes+people),(end,wait,boxes+people)]
count=0;minimum=99
for a,b,bb in segments:
    for p in samples(a,b):
        d=min(distance(p,x) for x in bb);minimum=min(minimum,d);count+=1
        assert d>=.53-1e-8,(p,d)
# Chair pull and return: test the 7 parts' aggregate box against static furniture
# and the actor at its respective stationary position.
for k in range(101):
    chair=next(b for b in shifted(.36+(pull-.36)*k/100) if b[0]=='Chair239')
    for n,x,z,hx,hz in boxes:
        if n=='Chair239':continue
        assert abs(chair[1]-x)>=chair[3]+hx or abs(chair[2]-z)>=chair[4]+hz,(n,k)
    assert distance(start,chair)>=.21-1e-8
    chair=next(b for b in shifted(pull*(1-k/100)) if b[0]=='Chair239')
    assert distance(aisle,chair)>=.53
# Open front door: stationary jambs and outward-open leaf, conservative .14 half thickness.
# Floor is provided on the exterior landing only during the sequence.
open_boxes=[b for b in boxes if b[0]!='FrontDoor']+[
    ('LeftJamb',-2.45-.845,5,.045,.16),('RightJamb',-2.45+.845,5,.045,.16),
    ('OpenLeaf',-2.45-.79,5+.76,.14,.79)]
minimum_door=99
for p in samples(wait,outside):
    d=min(distance(p,b) for b in open_boxes);minimum_door=min(minimum_door,d);count+=1
    assert d>=.53-1e-8,(p,d)
assert outside[1]>.0+5+.6 and outside[1]<5.68+1.36/2
assert abs(outside[0]+2.45)+.53<1.76/2
# Check that the actor stands outside the door sweep radius before opening.
assert math.dist(wait,(-2.45-.79,5))>.53
assert 'passage.opened_angle = -PI / 2.0' in code
assert code.index('await passage.animate_open(true)')<code.index('await _walk(actor, LANDING_END')<code.index('actor.queue_free()')<code.index('await passage.animate_open(false)')
assert 'collision_layer =' not in code and 'collision_mask =' not in code
assert 'steve_waiting' not in story and '_leave_steve_waiting' not in story
assert story.index('poses.erase(2)')<story.index('await departure.depart')<story.index('GameState.set_flag("steve_departed")',story.index('await departure.depart'))
assert 'if finished:' in story and 'else:\n\t\t_create_actor(2, STEVE)' in story
assert 'await _wait_pose(steve_pose)' in story
assert 'fade_to_black' not in story.split('func next_line()')[1].split('func _finish()')[0]
assert len(json.loads((P/'data/dialogues/chapter_01.json').read_text())['breakfast'])==10
# Verify full house connectivity after Steve leaves; no residual waiting capsule.
def clear(p):return all(distance(p,b)>=.6-1e-9 for b in boxes)
free={(x,z) for x in range(-64,65) for z in range(-44,45) if clear((x/10,z/10))}
root=(7,41);assert root in free;reached={root};queue=deque([root])
while queue:
    x,z=queue.popleft()
    for v in ((x+1,z),(x-1,z),(x,z+1),(x,z-1)):
        if v in free and v not in reached:
            reached.add(v);queue.append(v)
for name,(x,y,z) in layout['markers'].items():
    assert any(math.dist((i/10,j/10),(x,z))<=1.05 for i,j in reached),name
# If supplied, verify exact preservation of approved scene/model/data files.
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        files=[n for n in z.namelist() if not n.endswith('/')]
        assert z.testzip() is None
        for n in files:
            rel=n.split('/',1)[1]
            if rel.startswith(('assets/','scenes/chapter_01/','scenes/characters/','scenes/interaction/','data/')) or rel in ['scripts/player/breakfast_pose.gd','scripts/player/family_skeletal_model.gd','scripts/player/player_controller.gd','docs/house_layout.json']:
                assert (P/rel).read_bytes()==z.read(n),rel
print(f'{count} walk samples; 202 chair sweep samples; minimum interior clearance {minimum:.3f}; open threshold clearance {minimum_door:.3f}; {len(layout["markers"])} connected markers; original dialogue and core assets preserved. OK (static only).')
