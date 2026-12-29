"""After Bell. Deterministic offline PBR maps and rigged glTF mesh builder."""
from pathlib import Path
import numpy as np,struct,zlib,json,math,collections
from math import sin,cos,pi
base=Path('AfterBell/assets')
tex=base/'tex';models=base/'models'
tex.mkdir(parents=True,exist_ok=True);models.mkdir(exist_ok=True)
def png(path,data):
 a=np.ascontiguousarray(np.clip(data,0,255),dtype=np.uint8);h,w=a.shape[:2]
 def chunk(s,b):
  return struct.pack('>I',len(b))+s+b+struct.pack('>I',zlib.crc32(s+b)&0xffffffff)
 path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2 if a.ndim==3 else 0,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\x00'+r.tobytes() for r in a),6))+chunk(b'IEND',b''))
rng=np.random.default_rng(934)
N=512
y,x=np.mgrid[0:N,0:N]/N
def noise(k,j=None):
 j=j or k
 a=rng.standard_normal((j,k)); X=x*k;Y=y*j
 u=X.astype(int);v=Y.astype(int);X-=u;Y-=v
 X=X*X*(3-2*X);Y=Y*Y*(3-2*Y)
 return ((1-X)*a[v,u]+X*a[v,(u+1)%k])*(1-Y)+Y*((1-X)*a[(v+1)%j,u]+X*a[(v+1)%j,(u+1)%k])
def maps(name,c,h,r):
 h=np.stack([np.roll(h,1,1)-np.roll(h,-1,1),np.roll(h,-1,0)-np.roll(h,1,0),np.ones_like(h)],-1)
 png(tex/(name+'.png'),c);png(tex/(name+'_n.png'),127.5+127.5*h/np.linalg.norm(h,axis=-1,keepdims=True));png(tex/(name+'_r.png'),r)
def paint(rgb,k):
 return np.array(rgb)+k[...,None]
g=noise(N);d=noise(6)*.52+noise(31)*.31+noise(130)*.17
fleck=noise(147)+.29*g
stone=(fleck>.81)*36-(fleck<-.86)*59
grid=(np.minimum(x%0.5,y%0.5)<.005)
c=paint([76,84,86],stone+g*6+d*21);c[grid]=[39,44,46]
maps("terrazzo",c,.004*stone+.035*g-.29*grid,116+24*d-86*(noise(6)+d*.35>.3))
age=noise(5,9)*.5+noise(23,18)*.45+noise(92)*.27+g*.08
edge=np.minimum(x,1-x)
damage=(age+np.exp(-edge*45)*1.25>1.12)
rot_patch=noise(39,5)*.17+noise(123,13)*.08
mold=np.clip((y-.62+age*.17+rot_patch*.54)*2.85,0,1)
painted=(y>.665+age*.012)&~damage
c=paint([148,161,158],age*15+d*14+g*4-20*y-26*np.exp(-y*8))
c[painted]=paint([57,82,76],age*12+d*17+g*5)[painted]
c[damage]*=.55
c*=1-.85*mold[...,None]
maps('school_wall',c,.076*g+age*.46-.84*damage+mold*.22,185+age*25-75*mold)
grain=noise(6,180)+.45*noise(9,365)+.3*g+np.sin(240*y+noise(6)*4)*.51
scuff=noise(18,356)>1.7
maps('aged_wood',paint([84,73,69],grain*14+scuff*36+d*12),grain*.08-.21*scuff,132+16*d+grain*11)
c=paint([84,109,102],d*14+g*5)
rust=age+np.exp(-edge*24)*1.32>1.
c[rust]=paint([92,51,39],g*13)[rust]
maps('painted_metal',c,g*.035+.33*rust,112+d*26+rust*75)

class GLB:
 def __init__(self):
  self.root={'asset':{'version':'2.0','generator':'Wuling Workshop'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[],'bufferViews':[],'accessors':[],'materials':[],'meshes':[]}
  self.blob=bytearray();self.groups=collections.defaultdict(lambda:collections.defaultdict(lambda:[[],[],[],[]]))
  self.mat={};self.node('Model',parent=None)
 def node(self,name,pos=(0,0,0),parent=0):
  n=len(self.root['nodes']);self.root['nodes'].append(dict(name=name,translation=list(pos)))
  if parent!=None:self.root['nodes'][parent].setdefault('children',[]).append(n)
  return n
 def layer(self,c):
  if c not in self.mat:
   col=np.array(list(bytes.fromhex(c[:6])))/255
   kind=c[6:]
   m={'name':'pigment_'+c,'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':list(col**2.15)+[1.],'metallicFactor':.72 if kind=='m' else 0.,'roughnessFactor':.34 if kind=='m' else .82}}
   if kind=='e':m['emissiveFactor']=list(col)
   self.mat[c]=len(self.root['materials']);self.root['materials'].append(m)
  return self.mat[c]
 def add(self,p,c,v,n,u,faces):
  data=self.groups[p][c];index=len(data[0]);data[0].extend(v);data[1].extend(n);data[2].extend(u);data[3].extend(np.array(faces).reshape(-1)+index)
 def acc(self,a,sz):
  typ='<I' if sz==1 else '<f';a=np.array(a,dtype=typ)
  d=a.tobytes();views=self.root['bufferViews'];acc=self.root['accessors']
  views.append(dict(buffer=0,byteLength=len(d),byteOffset=len(self.blob)))
  self.blob.extend(d)
  item=dict(bufferView=len(views)-1,componentType=5125 if sz==1 else 5126,count=len(a),type='SCALAR' if sz==1 else 'VEC'+str(sz))
  if sz==3:item.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
  acc.append(item);return len(acc)-1
 def save(self,name):
  for node,by_mat in self.groups.items():
   prim=[]
   for c,(v,n,u,f) in by_mat.items():
    prim.append(dict(attributes=dict(POSITION=self.acc(v,3),NORMAL=self.acc(n,3),TEXCOORD_0=self.acc(u,2)),indices=self.acc(f,1),material=self.layer(c)))
   self.root['nodes'][node]['mesh']=len(self.root['meshes']);self.root['meshes'].append(dict(primitives=prim))
  self.root['buffers']=[dict(byteLength=len(self.blob))]
  js=json.dumps(self.root,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
  (models/(name+'.glb')).write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(js)+len(self.blob),len(js),0x4E4F534A)+js+struct.pack('<II',len(self.blob),0x004E4942)+self.blob)
def rot(a):
 i,j,k=a;return np.array([[cos(k),-sin(k),0],[sin(k),cos(k),0],[0,0,1]])@np.array([[cos(j),0,sin(j)],[0,1,0],[-sin(j),0,cos(j)]])@np.array([[1,0,0],[0,cos(i),-sin(i)],[0,sin(i),cos(i)]])
def sheet(v,c,p=0,n=None):
 h,w,_=v.shape
 if n is None:
  a,b=np.gradient(v,axis=(0,1));n=np.cross(b,a);n/=np.maximum(1e-12,np.linalg.norm(n,axis=2,keepdims=True))
 idx=np.arange(w*h).reshape(h,w)[:-1,:-1].reshape(-1,1)
 m.add(p,c,v.reshape(-1,3),n.reshape(-1,3),np.stack(np.meshgrid(np.linspace(0,1,w),np.linspace(0,1,h)),-1).reshape(-1,2),idx+[0,1,1+w,0,1+w,w])
def box(x,y,z,w,h,d,c,p=0,a=(0,0,0),b=.012):
 half=np.array([w,h,d])*.5;b=min(b,min(half)*.68);r=rot(a)
 for k in range(3):
  for s in [-1,1]:
   i=(k+1)%3;j=(k+2)%3
   def axis(t):return np.array([-t,-t+b,t-b,t]) if b else np.array([-t,t])
   u,v=np.meshgrid(axis(half[i]),axis(half[j]))
   q=np.zeros((*u.shape,3));q[:,:,k]=half[k]*s;q[:,:,i]=s*u;q[:,:,j]=v
   l=q.clip(-half+b,half-b);n=q-l
   if b:n/=np.maximum(1e-8,np.linalg.norm(n,axis=-1,keepdims=True))
   else:n[:,:,k]=s
   sheet((l+b*n)@r.T+[x,y,z],c,p,n@r.T)
def loft(rings,c,p=0,z=0,x=0,N=24,fold=0,cut=None,span=(0,2*pi),a=(0,0,0),pos=(0,0,0)):
 arr=[]
 for i,row in enumerate(rings):
  y,r,d,*extra=row
  t=np.linspace(*span,N+1)
  F=1+fold*(.6*np.sin(t*13+y*2)+.42*np.cos(23*t-y*6))
  Y=t*0+y
  if cut and i==0:Y+=cut*(.32*np.cos(t*12)+.45*np.sin(21*t)+.18*np.sin(t*35))
  arr.append(np.stack([x+np.sin(t)*r*F,Y,z+(extra[0] if extra else 0)+np.cos(t)*d*F],-1))
 sheet(np.array(arr)@rot(a).T+pos,c,p)
def egg(x,y,z,w,h,d,c,p=0,a=(0,0,0)):
 loft([(h*sin(t),w*cos(t),d*cos(t)) for t in np.linspace(-1.562,1.562,13)],c,p,N=18,a=a,pos=(x,y,z))
def tube(x,y,z,r,h,c,p=0,a=(0,0,0),N=16):
 loft([(-h*.5,.0001,.0001),(-h*.5,r,r),(-h*.43,r,r),(h*.43,r,r),(h*.5,r,r),(h*.5,.0001,.0001)],c,p,N=N,a=a,pos=(x,y,z))
def ring(x,y,z,r,s,c,p=0,a=(0,0,0)):
 loft([(s*sin(t),r+s*cos(t),r+s*cos(t)) for t in np.linspace(0,2*pi,9)],c,p,a=a,pos=(x,y,z))
navy='1c365b';blue='2e5d8e';white='dedccb';skin='b48467';dark='171b1b';iron='626860m';light='a8a68cm';wood='895332';black='181416';red='a42617'
X=(pi*.5,0,0)
# Cloth, cracked skin and ribbing use the same UV coordinates as the sculpt.
weave=np.cos(x*2*pi*143)*np.cos(y*2*pi*129)+.55*np.sin(2*pi*(x+y)*77)
seam=np.exp(-((edge-.035)*231)**2)+np.exp(-((y-.138)*240)**2)
stitch=seam*(np.sin(2*pi*(x+y)*57)>.1)
worn=np.maximum(0,noise(18)+d-.66)
maps('uniform_fabric',paint([236,242,243],weave*11+age*8-worn*28-seam*42+stitch*51),.14*weave-.73*seam+.87*stitch+noise(19,5)*.41,185+12*g+18*age)
ribs=np.cos(x*2*pi*67)
maps('cuff',paint([212,222,228],ribs*28+g*4),ribs*.45+weave*.15,204+g*14)
ripples=noise(24,5)+noise(52,7)*.41
water=np.maximum(0,noise(118,6)+.36*noise(42,25)-.56)
mud=np.clip((.24-y+.053*age+g*.008)*6,0,1)
stain=np.clip((.16-y+.083*d+noise(42,6)*.039)*9,0,1)
cloth=paint([217,222,216],ripples*14+d*10+water*6+g*3-seam*17+stitch*21)
cloth=cloth*(1-stain[...,None])+stain[...,None]*paint([73,42,34],g*10+age*21)
maps('wraith_dress',cloth,ripples*.91+water*.47+weave*.113-seam*.74+stitch*.55+mud*d,142-water*44+mud*61+age*12)
maps('glove',paint([48,53,57],weave*7+g*4-seam*19+stitch*32),weave*.24+stitch*.89-seam*.65,189+g*12)
crease=np.exp(-(np.sin(2*pi*(y*2.5+.052*np.cos(x*11)+d*.014))*10)**2)
maps('skin_hand',paint([208,154,124],d*8+age*7+g*3-crease*23+np.sin(y*3.14)*16),age*.23+g*.049-crease*.32,151+d*16-23*crease)
maps('nail',paint([232,178,158],noise(72,4)*4+27*(y>.84)),noise(65,6)*.057,84+g*7)
maps('hair',paint([49,41,39],noise(143,3)*14+g*5),noise(116,3)*.24,121+noise(69,6)*38)
maps('hardware',paint([204,201,186],age*23+g*9-worn*43),g*.08+age*.64,122+age*39+worn*43)

# Sweep shaped sections along an articulated centreline. Points are x,y,z,radius[,depth].
def sweep(path,c,p=0,n=16,axis=(0,0,1),pleat=0,profile=1):
 q=np.array([v[:3] for v in path]);t=np.linspace(0,2*pi,n+1)
 tangent=np.gradient(q,axis=0);tangent/=np.linalg.norm(tangent,axis=-1,keepdims=True)
 u=np.cross(tangent,axis);u/=np.maximum(.00001,np.linalg.norm(u,axis=-1,keepdims=True))
 v=np.cross(tangent,u)
 def power(k):return (np.sign(k)*np.abs(k)**profile)[:,None]
 a=power(np.cos(t));b=power(np.sin(t));rows=[]
 for j,row in enumerate(path):
  rr=row[3];rd=row[4] if len(row)>4 else rr
  scale=1+pleat*(np.cos(t*9+.46*j)+.51*np.sin(13*t-1.3*j))[:,None]
  rows.append(q[j]+(a*u[j]*rr+b*v[j]*rd)*scale)
 sheet(np.array(rows),c,p)
def seamline(path,r,c,p):
 sweep([(*q,r) for q in path],c,p,9,(.17,.69,.31))
def section(rows,c,p,fold=.035,profile=.92):
 sweep([(0,h,z,w,d) for h,w,d,z in rows],c,p,40,pleat=fold,profile=profile)
def face_mesh(p):
 rows=[(-.163,.038,.055,-.057),(-.144,.072,.087,-.038),(-.11,.091,.101,-.028),(-.08,.104,.112,-.02),(-.051,.116,.118,-.012),(-.025,.126,.128,0),(.0,.125,.126,0),(.026,.127,.137,.001),(.062,.128,.132,.006),(.094,.126,.12,.012),(.13,.102,.096,.013),(.158,.056,.06,.01),(.17,.004,.004,0)]
 t=np.linspace(0,2*pi,81);arr=[]
 for h,w,d,z in rows:
  a=np.sin(t)*w;depth=z+np.cos(t)*d
  front=np.maximum(0,-np.cos(t))
  eye=np.exp(-((abs(a)-.05)/.031)**2-(h/.022)**2)*front
  nose=np.exp(-(a/.018)**2-((h+.034)/.048)**2)*front
  hollows=np.exp(-((abs(a)-.073)/.032)**2-((h+.084)/.033)**2)*front
  depth+=eye*(.014)+hollows*(.003)-nose*.044
  arr.append(np.stack([a,t*0+h,depth],-1))
 sheet(np.array(arr),'efdfdaS',p)
 for s in [-1,1]:
  sweep([(s*.114,-.064,0,.008),(s*.129,-.045,.005,.014,.019),(s*.128,-.006,.007,.02,.024),(s*.121,.017,0,.004)],'f7dfdaS',p)
  sweep([(s*.021,0,-.117,.002),(s*.036,-.003,-.108,.005,.005),(s*.052,-.005,-.106,.006,.006),(s*.07,-.003,-.102,.005,.005),(s*.079,.001,-.098,.001)],'090807',p)
  seamline([(s*.012,.018,-.145),(s*.046,.032,-.134),(s*.095,.024,-.098)],.006,'2f2420',p)
  seamline([(0,-.059,-.161),(s*.016,-.058,-.146),(s*.019,-.052,-.138)],.003,'47352c',p)
 sweep([(-.052,-.106,-.115,.001),(-.032,-.099,-.129,.001),(0,-.097,-.134,.002),(.021,-.098,-.132,.003),(.043,-.111,-.121,.002)],'753c32',p)
 # Layered locks, with a swept part, temples and individually tapered ends.
 for j in range(52):
  a=2*pi*j/52;depth=cos(a);long=(depth+1)/2
  tip=.065-long*.167-.038*sin(31*a)-(0)*long
  line=[]
  for i,(r,h,w) in enumerate([(.08,.155,.016),(.54,.144,.035),(.87,.103,.034),(1.03,.076,.026),(1.04,tip+.034,.019),(.979,tip,.0015)]):
   b=a+.39*(1-i/5)+.025*sin(7*a+i)
   line.append((sin(b)*r*.139,h+.016*sin(a*8)*(1-i/5),cos(b)*r*.15+.009,w,.013 if i!=5 else .002))
  sweep(line,('817976H','bdaea1H','948e8eH')[j%3],p,10,(sin(a),.12,cos(a)))
def small_hand(p):
 c='fffafaS'
 section([(-.38,.027,.031,0),(-.34,.039,.054,0),(-.291,.041,.052,0),(-.257,.031,.043,0)],c,p,0)
 for j in range(4):
  z=j*.023-.035
  sweep([(.014,-.325,z,.012),(.017,-.363,z,.013),(-.006,-.385,z,.011),(-.032,-.367,z,.009),(-.034,-.35,z,.004)],c,p,10)
 sweep([(-.012,-.291,-.028,.021),(-.041,-.318,-.045,.015),(-.042,-.35,-.013,.009)],c,p)
def student():
 global m,ivory,navy,blue
 m=GLB()
 hip=m.node('Hips',(0,.904,0));ch=m.node('Torso',(0,0,0),hip)
 navy='22334aU';blue='364b69U';ivory='dddedeU'
 section([(-.041,.182,.134,0),(.02,.193,.138,0),(.101,.179,.13,0),(.245,.192,.137,0),(.39,.221,.139,0),(.469,.223,.116,0),(.53,.122,.098,0)],ivory,ch)
 section([(-.042,.196,.15,0),(.035,.199,.145,0),(.103,.188,.138,0),(.226,.199,.144,0),(.27,.203,.147,0)],navy,ch)
 section([(.417,.233,.143,0),(.493,.233,.129,0),(.551,.139,.111,0)],blue,ch)
 box(0,.155,-.151,.014,.395,.012,iron,ch)
 for j in range(25):box(0,.015*j-.037,-.158,.019,.003,.003,light,ch,b=0)
 box(0,.344,-.169,.017,.05,.008,light,ch)
 box(0,.458,-.137,.107,.167,.026,ivory,ch)
 box(.123,.39,-.127,.079,.039,.013,'a2322a',ch)
 box(0,.27,.174,.361,.473,.189,'292e36U',ch,b=.06)
 box(0,.232,.264,.309,.204,.089,navy,ch,b=.03)
 for s in [-1,1]:
  seamline([(s*.117,.038,.199),(s*.185,.167,.01),(s*.157,.319,-.132),(s*.158,.481,-.114),(s*.142,.523,.001),(s*.109,.469,.195)],.026,'302d2dU',ch)
  box(s*.161,.314,-.156,.045,.055,.013,'85766am',ch)
 head=m.node('Head',(0,.682,-.024),ch)
 section([(-.201,.075,.076,.022),(-.061,.067,.074,.014)],'ffeedeS',head,0)
 face_mesh(head)
 for s,K in [(-1,'R'),(1,'L')]:
  box(.077*s,.514,-.139,.087,.208,.029,ivory,ch,(.18,0,-s*.554))
  arm=m.node('Arm'+K,(s*(.23),.453,-.032),ch)
  wrist=m.node('Forearm'+K,(0,-.292,0),arm)
  section([(-.312,.07,.078,0),(-.24,.079,.09,0),(-.19,.084,.084,0),(-.124,.089,.091,0),(-.034,.099,.101,0),(.046,.073,.082,0),(.073,.009,.01,0)],blue,arm,.064)
  section([(-.277,.057,.059,0),(-.224,.073,.071,0),(-.16,.067,.07,0),(-.109,.077,.084,0),(-.03,.081,.088,0),(.036,.069,.072,0)],navy,wrist,.07)
  section([(-.292,.048,.051,0),(-.236,.062,.066,0)],'30528dC',wrist,0)
  small_hand(wrist)
  leg=m.node('Leg'+K,(s*(.098),0,0),hip)
  calf=m.node('Calf'+K,(0,-.422,0),leg)
  foot=m.node('Foot'+K,(0,-.404,0),calf)
  for joint in [leg,calf]:
   section([(-.419,.078,.086,0),(-.381,.081,.093,0),(-.313,.072,.091,0),(-.23,.087,.089,0),(-.13,.089,.11,0),(.033,.103,.101,0)],navy,joint,.057)
  for joint in [leg,calf,arm,wrist]:
   box((.09 if joint!=wrist else .076)*s,-.118 if joint in [arm,wrist] else -.19,0,.013,.228 if joint in [arm,wrist] else .36,.041,ivory,joint)
  box(0,-.047,-.052,.176,.065,.314,ivory,foot,b=.027)
  sweep([(0,.013,.087,.068,.052),(0,.031,.024,.082,.081),(0,.019,-.067,.086,.058),(0,.002,-.156,.08,.041),(0,-.001,-.198,.045,.026)],'454e5cU',foot,20,(0,1,0),profile=.74)
  for j in range(4):box(0,.093-.012*j,-.039-.022*j,.098,.009,.009,ivory,foot,(0,.19*(-1)**j,0))
 m.save('student')
student()

# Suspended figure. The lowest toe sits 1.05 metres below the pelvis.
m=GLB()
hip=m.node("Hips",(0,1.38,0))
ch=m.node("Torso",(0,0,0),hip)
dress="fafbffD";flesh="a9b9bcU"
section([(-.081,.195,.135,.018),(.07,.181,.127,0),(.19,.145,.106,0),(.314,.172,.129,-.015),(.423,.194,.117,-.009),(.484,.214,.097,0),(.546,.11,.082,0)],dress,ch,.069)
for j in range(6):
 egg(.005,.09+j*.066,-.128-.011*cos(j),.009,.009,.006,"8a887d",ch)
for side in [-1,1]:
 box(side*.07,.481,-.107,.076,.165,.016,"d6d7ccU",ch,(0,0,-side*.52))
for layer in range(3):
 skirt=m.node("Hem"+str(layer),(0,.071,0),hip)
 t=np.linspace(0,2*pi,145)
 rows=[]
 for f in np.linspace(0,1,25):
  q=t+.086*f+.026*np.sin(13*t+4*f)
  pleat=1+.08*np.sin(15*q+f)+.049*np.sin(28*q-3*f)+.026*np.sin(46*t)
  length=.833-.039*layer+.071*np.sin(5*t+layer)+.036*np.sin(27*q+1)+.079*(np.cos(17*q+layer)>.94)
  rad=(.174+.009*layer+.133*f**1.34)*pleat
  rows.append(np.stack([rad*np.sin(q),-length*f,.077*f*f+.78*rad*np.cos(q)],-1))
 sheet(np.array(rows)[::-1],dress,skirt)
for side,k in [(-1,'R'),(1,'L')]:
 arm=m.node('Arm'+k,(side*.195,.464,0),ch)
 wrist=m.node('Forearm'+k,(0,-.32,0),arm)
 loft([(-.272,.083,.077),(-.193,.073,.075),(-.06,.086,.088),(.012,.075,.083),(.051,.047,.05),(.056,.001,.001)],dress,arm,N=48,fold=.09,cut=.054)
 section([(-.343,.038,.042,0),(-.22,.046,.05,0)],flesh,arm,0)
 section([(-.386,.028,.038,0),(-.309,.024,.027,0),(-.19,.034,.037,0),(-.082,.041,.044,0),(.018,.038,.04,0)],flesh,wrist,.015)
 for j in range(5):
  z=(j-2)*.015;h=.405+.068*sin(.78*j)
  sweep([(0,-.35,z,.011),(0,-.391,z,.0085),(side*.007,-h+.014,z*1.42,.006)],flesh,wrist,9)
  sweep([(side*.007,-h+.014,z*1.42,.006),(-side*.003,-h-.022,z*1.59,.005),(-side*.009,-h-.028,z*1.62,.0005)],"29212a",wrist,9)
 leg=m.node("Leg"+k,(.072*side,0,.043*side),hip)
 calf=m.node("Calf"+k,(0,-.43,0),leg)
 foot=m.node("Foot"+k,(0,-.412,0),calf)
 section([(-.44,.055,.057,0),(0,.079,.078,0)],flesh,leg,0)
 section([(-.435,.033,.038,0),(-.34,.036,.042,0),(-.21,.053,.058,.013),(-.102,.061,.066,.017),(.024,.053,.056,0)],flesh,calf,0)
 section([(-.184,.046,.023,-.072),(-.141,.044,.032,-.068),(-.063,.032,.045,-.014),(-.027,.035,.048,0),(.014,.032,.036,0)],flesh,foot,0)
 for j in range(5):egg(side*(.018*j-.036),-.184+.004*j,-.079,.011,.024,.013,flesh,foot)
head=m.node("Head",(0,.655,-.049),ch)
egg(0,-.133,0,.057,.096,.063,flesh,head)
egg(0,-.012,-.004,.122,.162,.128,"6d7270F",head)
egg(0,.028,.012,.132,.152,.135,"060809",head)
egg(.046,-.006,-.119,.028,.020,.015,"070304",head)
egg(-.044,-.008,-.117,.025,.018,.014,"060304",head)
egg(0,-.082,-.111,.026,.016,.014,"0a0405",head)
seamline([(.046,-.018,-.125),(.044,-.044,-.121),(.048,-.074,-.113),(.045,-.102,-.101)],.0019,"2a0507",head)
hair=m.node("Tresses",(0,0,0),head)
for j in range(153):
 a=j*2*pi/153
 end=rng.uniform(.42,.81)
 strip=[]
 for i,(r,h) in enumerate([(.016,.172),(.065,.164),(.118,.13),(.148,.061),(.157,-.012),(.164,-.105),(.167,-.196),(.198,-end*.66),(.192,-end*.89),(.188,-end)]):
  w=.023 if i<6 else .014*(9.16-i)/3.16
  if j%4==0:w*=.21;r+=.017
  az=a+.073*sin(2*a+i*.71)+.04*cos(j*6.13+i*.51)
  # Offset the lower locks against the tilt of the skull.
  u=sin(az)*r+.44*max(-h-.018,0)
  v=cos(az)*r-.065*max(-h,0)
  if cos(az)<-.65 and abs(h)<.055 and abs(u-.046)<.033:
   u=.046+(.033 if u>.046 else -.033)
  strip.append((u,h,v,w,.010 if i<7 else .003))
 sweep(strip,["23272cH","2e3236H","181b20H","3b4046H"][j%4],hair,8,(sin(a),.08,cos(a)))
eye=m.node("DeadEye",(.046,-.006,-.125),head)
egg(0,0,0,.019,.0115,.010,"260708",eye)
egg(0,.001,-.0025,.0148,.0092,.0085,"c5cfcae",eye)
egg(.0018,.0026,-.0098,.0050,.0054,.0022,"221113",eye)
egg(.0018,.0026,-.0112,.0020,.0022,.0014,"040406",eye)
egg(-.0008,.0038,-.0116,.0010,.0010,.0008,"eef6f3e",eye)
m.save("watchman")

m=GLB()
section([(-.92,.313,.153,0),(-.69,.294,.161,0),(-.31,.27,.15,0),(-.12,.31,.127,0),(-.045,.15,.09,0)],"eceeeeD",0,.111)
for k in [-1,1]:
 sweep([(.244*k,-.117,0,.094),(.328*k,-.235,.032,.101),(.378*k,-.49,.013,.092),(.406*k,-.853,.104,.071)],"e6edeeD",0,32,pleat=.1)
 box(k*.087,-.118,-.117,.088,.16,.019,'eff2eaU',0,(0,0,-k*.51))
for j in range(6):egg(0,-.22-.103*j,-.154,.009,.01,.006,'848781')
m.save('wet_shirt')

# First person hand in cylindrical power grip around the torch's local Z axis.
m=GLB()
palm=m.node('Palm')
sweep([(.142,-.11,.247,.065,.064),(.106,-.072,.173,.054,.051),(.082,-.032,.115,.059,.062),(.078,-.011,.076,.058,.055),(.079,-.003,.028,.049,.046),(.079,-.009,-.024,.043,.04),(.078,-.011,-.057,.029,.028),(.079,-.017,-.073,.008,.008)],'ffffffG',palm,32,(0,1,0),profile=.79)
for j,K in enumerate(['Index','Middle','Ring','Little']):
 z=-.05+j*.042;r=.0215-j*.00085
 finger=m.node(K,(.075,-.029,z),palm)
 # Enlarged knuckles at both flexion creases. Distal phalanges shorten toward the little finger.
 path=[(.008,.017,0,1.26),(-.006,-.013,0,1.12),(-.024,-.032,0,.99),(-.052,-.046,0,.93),(-.068,-.047,0,1.04),(-.086,-.045,0,.89),(-.112,-.036,.001,.83),(-.132,-.021,.002,.92),(-.141,-.006,.003,.81),(-.149,.012-j*.003,.004,.77),(-.15,.03-j*.006,.004,.71),(-.148,.039-j*.007,.004,.39),(-.146,.041-j*.007,.004,.08)]
 sweep([(a,b,c,r*w) for a,b,c,w in path],'ffffffG',finger,22,profile=.87)
 box(-.164+j*.0007,.024-j*.005,.004,.004,.023,.022-j*.001,'393e45C',finger,(0,0,.064),.0016)
 for n in [4,7]:
  a,b,c,w=path[n]
  seamline([(a-.004,b-.017,-.009),(a,b-.019,0),(a+.002,b-.017,.01)],.00086,'999999G',finger)
thumb=m.node('Thumb',(.085,.015,.094),palm)
sweep([(.008,-.018,.011,.04),(-.006,.011,-.018,.04),(-.032,.035,-.04,.033),(-.045,.046,-.067,.026),(-.064,.055,-.096,.024),(-.084,.057,-.119,.025),(-.105,.055,-.144,.022),(-.119,.051,-.158,.014),(-.122,.048,-.161,.002)],'ffffffG',thumb,24,(0,1,0))
box(-.099,.077,-.137,.028,.006,.033,'393e45C',thumb,(.072,.704,0),.002)
sweep([(.34,-.316,.56,.116),(.249,-.241,.432,.119),(.225,-.208,.399,.12),(.189,-.151,.304,.105),(.16,-.115,.252,.098),(.141,-.115,.232,.075)],'142335U',0,40,(0,1,0),.073)
for i in range(9):
 v=np.array([.115,-.084,.181])+np.array([.004,-.004,.007])*i
 sweep([(*v,.079),(*(v+[.004,-.004,.007]),.08)],'383f47C' if i in [2,3,6] else '152334C',0,56,(0,1,0),.035)
m.save('glove')
m=GLB()
tube(0,0,0,.054,.36,'616966m',a=X,N=32)
for j in range(26):
 tube(0,0,-.138+.0108*j,.0558,.0042,'93988dm',a=X,N=28)
loft([(-.225,.085,.085),(-.191,.083,.083),(-.181,.069,.069),(-.126,.056,.056)],'9c9c8em',a=X)
for z in [-.227,-.206,-.187,-.139,.152,.177]:ring(0,0,z,.083 if z<-.17 else .055,.005,iron,a=X)
loft([(-.228,.073,.073),(-.224,.066,.066),(-.2,.026,.026)],'bebfbam',a=X,N=48)
egg(0,0,-.211,.028,.028,.028,'faeacfe')
for j in range(42):
 a=2*pi*j/42
 box(.082*sin(a),.082*cos(a),-.203,.004,.009,.031,'695347m',0,(0,0,-a),.001)
for j in range(10):ring(0,0,.18+j*.002,.054-.002*j,.0016,'7a6752m',a=X)
box(0,.054,.009,.039,.013,.067,'6e221a')
m.save('torch')
m=GLB()
box(0,.025,0,.26,.15,.104,'262629',b=.025)
box(0,.064,.001,.257,.043,.11,'b5a887m')
box(.087,.106,0,.041,.019,.043,red)
box(-.071,.059,-.06,.089,.038,.01,'fff8d2e')
box(-.05,.034,.057,.079,.042,.009,'162629')
for j in range(4):tube(-.018,.014,-.057-j*.014,.061-j*.005,.018,['89877am',dark,iron,'1b3139'][j],a=X,N=32)
box(.011,.126,0,.175,.081,.067,'202629')
box(.011,.126,.035,.153,.057,.008,'e9e1c8')
for j in range(23):
 box(-.058+j*.006,.126,.04,.0014,.052,.002,'a89c7cm')
for side in [-1,1]:
 tube(side*.093,.092,0,.025,.026,'9fa29dm',N=32)
 for j in range(5):ring(side*.093,.082+j*.004,0,.024,.0012,dark)
box(-.051,.035,.062,.055,.024,.006,'6e8d93m')
for j in range(14):box(.086,-.032+j*.005,.055,.051,.002,.003,'595951')
m.save('camera')
m=GLB()
box(0,.095,0,.127,.336,.004,'ddaf55',b=.001)
for k in [-1,1]:
 for x0 in [-.054,.054]:box(x0,.097,.0025*k,.002,.318,.001,'892717')
 for j in range(3):
  for side in [-1,1]:box(side*.013,.236-j*.014,.003*k,.037,.004,.001,'891f13',a=(0,0,-side*.62))
 for j in range(7):
  h=.174-.029*j
  box(0,h,.003*k,.073 if j%3 else .092,.005,.001,'81170f',a=(0,0,.2*cos(j)))
  for side in [-1,1]:box(.024*side,h-.009,.003*k,.004,.037,.001,'951c11',a=(0,0,side*.54*cos(2*j)))
 box(.003,.079,.003*k,.005,.217,.001,'9a1c11',a=(0,0,.054))
 ring(0,-.015,.004*k,.026,.003,'911d10',a=X)
m.save('talisman')
m=GLB()
box(0,.03,0,.247,.094,.172,'482c23')
for h in [-.011,.079]:box(0,h,0,.256,.012,.18,'ac8747m')
box(0,.09,0,.231,.013,.155,'352f25')
for u,v,r in [(-.063,-.015,.043),(.018,.001,.035),(.075,.011,.021)]:
 ring(u,.103,v,r,.005,'b99250m')
 tube(u,.105,v,.009,.01,'d6b978m')
 for j in range(18):
  a=j*pi/9
  box(u+r*sin(a),.104,v+r*cos(a),.007,.009,.016,'bda465m',a=(0,a,0))
  if j%3==0:box(u+.5*r*sin(a),.102,v+.5*r*cos(a),.005,.007,r,'cca15am',a=(0,a,0))
for j in range(13):box(-.06+.01*j,.106,.059,.006,.006,.054-.001*j,'b3aea2m')
for k in [-1,1]:ring(.155,.033,.022*k,.02,.004,'b29566m',a=(0,pi/2,0))
tube(.134,.033,0,.005,.05,'bb9253m',a=(0,0,pi/2))
m.save('music_box')
m=GLB()
box(0,0,0,.166,.112,.006,'e4ded1')
box(0,.029,.004,.164,.017,.004,'3b6276')
box(-.048,-.011,.004,.046,.052,.004,'87634b')
for j in range(3):box(.029,-.037+.015*j,.004,.066,.004,.003,'493f33')
m.save('passcard')
m=GLB()
box(0,.018,0,.728,.035,.456,red)
for s in [-1,1]:
 box(s*.35,.104,0,.026,.196,.45,red)
 box(0,.102,s*.218,.72,.19,.023,'aa2617')
lid=m.node('Lid',(0,.2,-.228))
box(0,0,.228,.733,.045,.464,'b82319',lid)
box(0,.024,.228,.408,.01,.138,'ecd4a1',lid)
box(0,.119,.24,.345,.129,.033,iron)
for j in [-1,0,1]:
 tube(.087*j,.122,.266,.046,.076,light,a=(0,0,pi/2))
m.save('lockbox')
m=GLB()
box(0,0,0,1.36,1.32,.166,'39433cm')
for s in [-1,1]:
 box(.65*s,0,.123,.051,1.32,.217,iron)
 box(0,.637*s,.123,1.36,.054,.217,iron)
box(-.09,.31,.124,.871,.463,.111,'20221d')
box(-.09,.31,.19,.808,.391,.041,'e4d8af')
needle=m.node('Needle',(-.09,.159,.23))
box(0,.152,0,.008,.308,.009,'8f160f',needle)
tube(0,0,0,.032,.026,iron,needle,X)
for i,col in enumerate(['d39c35','378fca','bf5641','b3231d']):
 x0=-.44+.303*i
 box(x0,-.202,.139,.224,.395,.122,'292c27')
 box(x0,-.213,.2,.129,.287,.02,'141414')
 j=m.node('Lever'+str(i),(x0,-.207,.224))
 for a in [-1,1]:box(.043*a,0,.071,.013,.019,.15,light,j)
 tube(0,0,.14,.038,.186,col,j,(0,0,pi/2))
 for a in [-1,1]:tube(x0+.083*a,-.056,.215,.011,.012,light,a=X)
flap=m.node('Flap',(-.676,0,.239))
box(.674,0,0,1.34,1.29,.053,'607261m',flap)
box(.67,.14,.04,.704,.326,.021,'dccca2',flap)
box(.645,.11,-.031,.932,.532,.01,'e5cf9b',flap)
for j in range(5):box(.657,-.39+.045*j,.044,.59,.019,.034,dark,flap)
m.save('fuse_box')
for name in ['drawer','lectern']:
 m=GLB()
 h=.89 if name=='drawer' else 1.04
 color=wood if name=='drawer' else '41504bm'
 box(0,h-.034,0,1.72,.068,.85,'986137')
 box(0,(h-.33)/2,0,1.68,h-.33,.78,color)
 for s in [-1,1]:
  box(s*.796,h/2,0,.084,h,.81,color)
  box(s*.366,(h-.33)/2,.398,.689,h-.413,.024,'906041')
 box(0,h-.19,-.38,1.54,.286,.07,color)
 slide=m.node('Slide',(0,h-.26,0))
 box(0,-.022,0,1.514,.032,.731,wood,slide)
 box(0,.057,.387,1.516,.227,.064,'a46d45',slide)
 for s in [-1,1]:
  box(.731*s,.041,0,.03,.153,.717,wood,slide)
  box(.453*s,.037,.455,.249,.032,.076,light,slide)
 if name=='lectern':
  box(0,.047,.432,.45,.174,.045,'342c26',slide)
  for j in [-1,0,1]:tube(j*.12,.05,.47,.064,.102,light,slide,(0,0,pi/2))
 m.save(name)
m=GLB()
for s in [-1,1]:
 for j in [-1,1]:
  tube(.249*s,.232,.188*j,.022,.47,iron)
 tube(.247*s,.683,.206,.021,.526,iron)
box(0,.456,0,.592,.054,.481,wood)
box(0,.842,.215,.582,.201,.038,wood)
m.save('chair')
m=GLB()
for s in [-1,1]:
 for j in [-1,1]:box(s*1.01,.389,.394*j,.057,.78,.057,iron)
 box(s*.968,.57,0,.198,.37,.872,wood)
box(0,.779,0,2.18,.082,.994,'986137')
box(0,.579,-.431,1.962,.326,.065,wood)
for k in [-1,1]:
 stack=m.node('BooksL' if k<0 else 'BooksR',(k*.748,.823,.111))
 for j in range(9):
  angle=.14*cos(j)
  box(.015*sin(j),.019+j*.036,0,.421,.035,.348,'dad2bf' if j%3 else '3f5d60',stack,(0,angle,0),b=.002)
  box(.015*sin(j),.034+j*.036,0,.425,.003,.349,['724739','456154','29445b','c7b692'][j%4],stack,(0,angle,0),b=0)
 for j in range(6):
  box(.396*k+j*.039,1.013,-.263,.034,.376,.242,['937043','9e4931','466568'][j%3],a=(0,0,.08),b=.003)
box(0,.824,.074,.518,.005,.344,'d3c6aa',a=(0,.15,0),b=0)
for j in range(8):box(0,.828,.073+.015*j,.32,.001,.003,'6a7074',b=0)
m.save('study_desk')
m=GLB()
section([(.196,.395,.326,0),(.634,.35,.288,.018),(.908,.343,.251,0),(1.09,.391,.209,0),(1.176,.187,.163,0),(1.348,.161,.174,0),(1.511,.137,.152,0),(1.61,.084,.097,0),(1.627,.003,.003,0)],ivory,0,.106)
box(0,.168,0,.718,.332,.619,'a69c83')
m.save('shrouded')
m=GLB()
tube(0,1.,.065,.018,1.97,iron)
box(0,.04,0,.598,.084,.47,iron)
bone='d2c8ac'
section([(1.465,.069,.079,-.047),(1.522,.103,.089,-.02),(1.596,.123,.133,0),(1.707,.116,.114,0),(1.763,.05,.068,0),(1.78,.002,.002,0)],bone,0,0)
for s in [-1,1]:
 box(.047*s,1.595,-.12,.046,.05,.021,dark)
 seamline([(.021*s,1.382,0),(.231*s,1.359,0),(.296*s,1.06,-.052),(.288*s,.828,-.113)],.02,bone,0)
 seamline([(.026*s,.902,0),(.154*s,.848,0),(.114*s,.478,-.053),(.136*s,.105,0),(.138*s,.066,-.133)],.029,bone,0)
 for j in range(8):
  seamline([(0,1.373-j*.046,.055),(.174*s,1.343-j*.046,0),(.11*s,1.306-j*.04,-.112),(0,1.309-j*.041,-.128)],.011,bone,0)
for j in range(19):tube(0,.876+.032*j,.046,.035,.027,bone)
m.save('skeleton')
m=GLB()
for i in range(28):
 box(0,.055+.109*i,0,.11,.113,3.82,'465552m')
 box(.068,.064+.109*i,0,.028,.018,3.8,'747c72m',b=.004)
box(.127,.129,0,.1,.062,1.2,iron)
m.save('shutter_gate')
m=GLB()
T,U=np.meshgrid(np.linspace(-1,1,57),np.linspace(-.47,.47,11))
sheet(np.stack([T*4.,U+.228*T*T,np.sin(T*29+U)*.018+.028*np.cos(T*12)],-1),'992316')
m.save('banner_cloth')
for name in ['desk','shelf','bed','screen','console','crt','piano','easel','relay','locker','stall']:
 m=GLB()
 if name in ['shelf','relay','drawer','locker','stall']:
  w,h={'shelf':(3.5,2.35),'relay':(2.67,2.25),'drawer':(1.68,.87),'locker':(1.73,2.22),'stall':(1.73,2.08)}[name]
  color=wood if name in ['drawer','shelf','stall'] else '41504bm'
  box(0,h/2,0,w,h,.74,color,b=.024)
  if name=='shelf':
   for s in [-1,1]:
    for j in range(5):
     box(0,.084+j*.45,.423*s,w,.052,.31,'a46d45')
     off=-1.6
     for k in range(24):
      height=rng.uniform(.22,.372)
      box(off,.12+height/2+j*.45,.454*s,.111,height,.214,rng.choice(['91704b','725849','425451','702c1d','beb196','353e45']),b=0)
      off+=.136
  else:
   for s in [-1,1]:
    box(s*w*.248,h/2,.384,w*.47,h*.938,.046,'906041' if name in ['drawer','stall'] else '5b6961m')
    box(s*.113,.475*h,.445,.148,.06,.086,light)
    if name=='locker':
     for j in range(6):box(s*.439,1.606+j*.047,.413,.45,.015,.02,dark)
     box(s*.439,1.349,.415,.27,.12,.017,white)
    if name=='relay':
     for j in range(5):
      box(.635*s,.47+.324*j,.439,.76,.197,.066,dark)
      egg(.67*s,.47+.324*j,.482,.026,.026,.018,'465449')
 elif name in ['bed','screen']:
  for s in [-1,1]:
   for a in [-1,1]:tube(s*1.2,.474,a*.506,.024,.94,light)
  if name=='bed':
   box(0,.649,0,2.56,.21,1.14,white,b=.078)
   box(-.936,.79,0,.49,.12,.866,'d1ccaf',b=.05)
   box(.64,.775,0,.812,.067,1.14,'969d91')
   tube(1.14,1.,.477,.018,2.,iron)
   box(1.04,1.79,.477,.152,.245,.061,'b1b996')
  else:
   for s in [-1,0,1]:
    box(.86*s,1.21,-.23*abs(s),.956,1.673,.068,'b1c4ac',a=(0,s*.51,0))
    for k in [-1,1]:tube(s*.86+.418*k,.998,-.23*abs(s)-k*s*.22,.028,2.12,iron)
 elif name=='piano':
  box(0,.655,-.217,2.514,1.31,.646,'291e16')
  box(0,.721,.288,2.51,.195,.511,'352622')
  for j in range(38):
   box(-1.144+.062*j,.82,.319,.058,.05,.33,'c9bfa0',b=0)
   if j%7 not in (2,6):box(-1.116+.062*j,.862,.26,.044,.043,.23,dark,b=0)
 elif name=='easel':
  for s in [-1,1]:
   box(s*.45,.948,0,.081,1.98,.084,wood,a=(.18,0,.22*s))
   box(s*.446,.935,-.272,.06,1.98,.063,wood,a=(-.34,0,.22*s))
  box(0,1.32,.23,1.21,1.01,.084,'cabd9b',a=(.18,0,0))
  section([(.909,.188,.132,0),(.981,.291,.146,0),(1.059,.126,.105,0),(1.15,.108,.099,0),(1.239,.121,.129,0),(1.422,.106,.112,0),(1.479,.001,.001,0)],'d3d2bd',m.node('Cast',(.85,0,.23)),.028)
  box(.85,.458,.25,.374,.923,.366,'b8b4a4')
 else:
  for s in [-1,1]:
   for a in [-1,1]:box(s*1.21,.41,a*.467,.054,.81,.054,iron)
  box(0,.789,0,2.658,.086,1.01,'986137')
  box(0,.557,-.118,2.503,.36,.7,'6c4734')
  if name=='desk':
   for k in [-1,1]:
    for j in range(7):
     box(.872*k,.865+j*.04,.111,.504,.039,.365,white if j%3 else '3f5d60',a=(0,.14*cos(j),0),b=.003)
    for j in range(5):
     box(.452*k+j*.049,.99,-.263,.044,.354,.258,'937043' if j%2 else '587674',b=.003)
    box(k*.637,.452,.495,.587,.06,.42,'744326')
    for a in [-1,1]:tube(k*.637+a*.249,.471,.584,.018,.93,iron)
    box(k*.637,.856,.584,.575,.22,.026,'81482c')
  if name=='crt':
   box(.357,1.179,-.103,.792,.663,.672,'aea78d',b=.063)
   box(.357,1.2,.236,.704,.542,.046,dark)
   box(.357,1.2,.26,.647,.462,.029,'19312e')
   box(.324,.854,.407,.794,.043,.216,'a19b7f')
   box(-.292,1.11,-.1,.353,.564,.624,'a49d83')
  if name=='console':
   box(0,.922,.008,1.8,.179,.79,dark)
   for j in range(17):
    box(-.793+j*.099,1.023,0,.012,.011,.41,'909980')
    box(-.793+j*.099,1.061,cos(j)*.125,.061,.05,.059,red if j%4 else white)
    tube(-.793+j*.099,1.038,-.317,.034,.057,'455152')
   tube(-1.11,1.113,-.142,.021,.571,iron)
   tube(-1.11,1.437,.01,.025,.394,iron,a=(1.26,0,0))
   egg(-1.11,1.503,.222,.064,.062,.124,dark)
 m.save(name)
for i,name in enumerate(['clock','cell','chalk','tape','gauze','key','ceramic']):
 m=GLB()
 if i in [0,2,6]:continue
 if i==3:
  box(0,0,0,.197,.127,.031,'332e29')
  box(0,.013,.016,.17,.072,.005,'d9c185')
  for s in [-1,1]:
   tube(s*.046,.014,.021,.024,.009,dark,a=X)
   tube(s*.046,.014,.026,.014,.009,white,a=X)
 elif i==5:
  ring(0,.067,0,.039,.009,'ae8542m',a=X)
  box(0,-.029,0,.017,.139,.011,'b58b4cm')
  for j in range(3):box(.012,-.081+.018*j,0,.035,.013,.012,'b58b4cm')
 else:
  r=[0,.027,.014,0,.059,0,.034][i]
  tube(0,0,0,r,.152,white if i!=1 else 'a9371b')
  for s in [-1,1]:tube(0,.067*s,0,r+.001,.021,light if i in [1,6] else 'e8d8bd')
  if i==4:box(0,.012,.059,.066,.017,.013,red);box(0,.012,.059,.017,.067,.014,red)
 m.save(name)
