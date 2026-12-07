import numpy as np, math
from pathlib import Path
p=Path(__file__).resolve().parents[2]/'assets/characters/dawn/meshes'
def obj(n): return np.array([[float(x) for x in l.split()[1:]] for l in (p/(n+'.obj')).read_text().splitlines() if l.startswith('v ')])
base=obj('skirt')[:1248].reshape(13,96,3); ys=base[:,0,1][::-1]; br=np.linalg.norm(base[:,:, [0,2]],axis=2)[::-1]; theta=np.arange(96)*2*np.pi/96; rays=np.stack([np.cos(theta),np.sin(theta)],-1); dtheta=np.arange(24)*2*np.pi/24; dirs=np.stack([np.cos(dtheta),np.sin(dtheta)],-1)
dense=obj('skirt_adaptive054').reshape(-1,96,3)[::-1]
Y=dense[:,0,1]; R=np.linalg.norm(dense[:,:,[0,2]],axis=2)
thigh=.230625; shin=.215

def support(y,a,b,r):
    y=np.asarray(y)[:,None]; v=b-a; py=dirs@v[[0,2]]; pa=dirs@a[[0,2]]; dy=v[1]; e=y-a[1];
    if abs(dy)<1e-6: return np.where(abs(e)<=r,pa+np.maximum(py,0)+np.sqrt(np.maximum(0,r*r-e*e)),-1000)
    lo=np.maximum(0,np.minimum((e-r)/dy,(e+r)/dy)); hi=np.minimum(1,np.maximum((e-r)/dy,(e+r)/dy)); crit=(e+py*np.sign(dy)*r/np.sqrt(py*py+dy*dy))/dy; t=np.clip(crit,lo,hi); rem=e-dy*t; return np.where(lo<=hi,pa+py*t+np.sqrt(np.maximum(0,r*r-rem*rem)),-1000)

def limits(angles):
    S=[]
    for x,(a,b,_) in zip([-.126,.126],angles):
        hip=np.array([x,.54-.06,0]); v=np.array([0,-np.cos(a),-np.sin(a)]); knee=hip+thigh*v; w=np.array([0,-np.cos(a+b),-np.sin(a+b)]); ankle=knee+shin*w
        S.extend([support(Y,hip-v*.025,knee+v*.025,.124),support(Y,knee,ankle,.108)])
    H=np.maximum(0,np.max(S,axis=0)); dot=dirs@rays.T; need=np.min(np.where(dot[None,:,:]>1e-5,H[:,:,None]/np.maximum(dot[None,:,:],1e-5),np.inf),axis=1); 
    need+=.006*(.5+.5*np.cos(16*theta)); amount=np.clip(max(abs(a) for ab in angles for a in ab[:2])/0.12,0,1); amount=amount*amount*(3-2*amount); return R+(np.maximum(R,need)-R)*amount

def gait(t,run,strength):
    stance=.56+(.36-.56)*run; span=(.96+(1.56-.96)*run)*stance; lift=.055+(.12-.055)*run
    def foot(c):
        if c<stance:return np.array([span*(.5-c/stance),0])*strength
        u=(c-stance)/(1-stance); tang=-span*(1-stance)/stance; return np.array([-span*.5+span*u*u*(3-2*u)+tang*(2*u*u*u-3*u*u+u),lift*np.sin(np.pi*u)**1.5])*strength
    f=[foot(t),foot((t+.5)%1)]; hip=min(.54-(.018+.022*run)*strength,*[.094375+p[1]+np.sqrt(max(0,.442625**2-p[0]**2)) for p in f]);
    if t>=stance and (t+.5)%1>=stance:
        hip=min(hip+min(f[0][1],f[1][1])*.12*run*strength,*[.094375+p[1]+np.sqrt(max(0,.442625**2-p[0]**2)) for p in f])
    angles=[]
    if strength<.001:return [(0,0,0),(0,0,0)]
    for z,y in f:
        down=hip-.094375-y; dist=np.clip(np.hypot(z,down),.035,thigh+shin-.00001); bend=np.arccos(np.clip((dist*dist-thigh**2-shin**2)/(2*thigh*shin),-1,1)); angle=np.arctan2(-z,down)-np.arccos(np.clip((thigh**2+dist**2-shin**2)/(2*thigh*dist),-1,1));pitch=.13*np.clip(-z/.3,-1,1)*np.clip(y/.08,0,1); angles.append((angle,bend,pitch))
    return angles

def rot(a): return np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
T=obj('trouser_leg052'); phi=np.linspace(0,np.pi,25); az=np.arange(48)*np.pi/24; sph=np.stack(np.broadcast_arrays(np.sin(phi)[:,None]*np.cos(az)[None,:],np.cos(phi)[:,None],np.sin(phi)[:,None]*np.sin(az)[None,:]),axis=-1).reshape(-1,3)*np.array([.088,.1164375,.088])+np.array([0,-.079875-thigh,0]); verts=np.concatenate([T,sph]); x=np.clip((verts[:,1]-(-thigh-.065))/.13,0,1); w=1-x*x*(3-2*x); K=np.array([0,-thigh,0]);
sock=np.stack(np.broadcast_arrays(np.sin(phi)[:,None]*np.cos(az)[None,:],np.cos(phi)[:,None],np.sin(phi)[:,None]*np.sin(az)[None,:]),axis=-1).reshape(-1,3)*np.array([.094,.11475,.093])+np.array([0,-.097875,0])
sock_u=np.clip((sock[:,1]-(-shin-.05))/.1,0,1); sock_w=1-sock_u*sock_u*(3-2*sock_u); A=np.array([0,-shin,0])
def points(angles):
    result=[]
    for x,(a,b,pitch) in zip([-.126,.126],angles):
        knee=K@rot(a).T; offset=np.array([x,.48,0]); shin_basis=rot(a+b)
        result.append(verts@rot(a).T*(1-w[:,None])+((verts-K)@shin_basis.T+knee)*w[:,None]+offset)
        result.append((sock@shin_basis.T*(1-sock_w[:,None])+((sock-A)@rot(pitch).T+A@shin_basis.T)*sock_w[:,None])+knee+offset)
    return np.concatenate(result)

def cross(a,b):return a[:,0]*b[:,1]-a[:,1]*b[:,0]
def check(angles):
    rad=limits(angles); P=points(angles); P=P[(P[:,1]>=Y[0])&(P[:,1]<=Y[-1])]
    angle=np.arctan2(P[:,2],P[:,0])%(2*np.pi); j=np.floor(angle/(2*np.pi)*96).astype(int)%96; j1=(j+1)%96
    k=np.clip(np.searchsorted(Y,P[:,1])-1,0,len(Y)-2); t=((P[:,1]-Y[k])/(Y[k+1]-Y[k]))[:,None]
    # Exact intersection with the two triangular sides of the deformed ring cell.
    lo=rad[k,j,None]*rays[j]; hi=rad[k+1,j,None]*rays[j]
    lo1=rad[k,j1,None]*rays[j1]; hi1=rad[k+1,j1,None]*rays[j1]
    a=lo*(1-t)+hi*t; b=lo*(1-t)+hi1*t; c=lo1*(1-t)+hi1*t
    length=np.linalg.norm(P[:,[0,2]],axis=1); ray=P[:,[0,2]]/np.maximum(length[:,None],1e-9)
    first=cross(ray,b)>=0; start=np.where(first[:,None],a,b); end=np.where(first[:,None],b,c)
    diff=length-cross(start,end-start)/cross(ray,end-start)
    return diff.max(), (rad-R).max(),diff
if __name__=='__main__':
    print('rest (outside, expansion)',check([(0,0,0),(0,0,0)])[:2]); worst=-1; expand=0; misses=0; total=0; poses=0
    for run in np.linspace(0,1,5):
      for strength in [.05,.2,.5,.8,1]:
        for t in np.arange(0,1,1/120):
          v,e,d=check(gait(t,run,strength));worst=max(worst,v);expand=max(expand,e);misses+=np.count_nonzero(d>0);total+=len(d);poses+=1
    print('poses',poses,'worst signed penetration',worst,'max radial expansion',expand,'outside samples',misses,'sample count',total)
    assert misses==0
