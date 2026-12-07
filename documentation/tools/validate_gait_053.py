import math, re, pathlib, zipfile
root=pathlib.Path(__file__).resolve().parents[2]; L1=.230625; L2=.215; A=.094375; H=.54
err=0; maxk=0; n=0; support_err=0; max_pitch=0
for rb in [i/20 for i in range(21)]:
 stance=.56-.20*rb; distcycle=.96+.60*rb; span=distcycle*stance; lift=.055+.065*rb
 def target(c):
  if c<stance:return (span*(.5-c/stance),0)
  t=(c-stance)/(1-stance); tangent=-span*(1-stance)/stance
  return (-span*.5+span*t*t*(3-2*t)+tangent*(2*t*t*t-3*t*t+t),lift*math.sin(math.pi*t)**1.5)
 for i in range(360):
  c=i/360; c2=(c+.5)%1; l=target(c);r=target(c2);reach=L1+L2-.003
  y=min(H-(.018+.022*rb),*(A+h+math.sqrt(max(0,reach**2-z**2)) for z,h in (l,r)))
  if c>=stance and c2>=stance:y=min(y+min(l[1],r[1])*.12*rb,*(A+h+math.sqrt(max(0,reach**2-z**2)) for z,h in (l,r)))
  for z,h in (l,r):
   down=y-A-h; d=max(.035,min(math.hypot(z,down),L1+L2-.00001)); direction=math.atan2(-z,down)
   bend=math.acos(max(-1,min(1,(d*d-L1*L1-L2*L2)/(2*L1*L2))))
   angle=direction-math.acos(max(-1,min(1,(L1*L1+d*d-L2*L2)/(2*L1*d))))
   pz=-L1*math.sin(angle)-L2*math.sin(angle+bend); py=y-L1*math.cos(angle)-L2*math.cos(angle+bend)
   err=max(err,math.hypot(pz-z,py-A-h));maxk=max(maxk,bend);n+=1
   if h==0:support_err=max(support_err,abs(py-A))
refs=set()
for p in root.rglob('*'):
 if p.suffix in ['.gd','.tscn','.godot','.tres','.gdshader']:
  refs.update(re.findall(r'res://[^"\s\]\)]+',p.read_text()))
missing=[r for r in refs if not (root/r[6:]).is_file()]
print('poses',n,'max_error',err,'support_err',support_err,'max_knee_deg',math.degrees(maxk),'refs',len(refs),'missing',missing)
