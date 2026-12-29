import wave, numpy as np
rng=np.random.default_rng(45)
sr=44100
def wav(name,vol):
    x=s.copy();x*=np.minimum(np.minimum(t*180,(t[-1]-t)*65),1)
    x*=vol/max(abs(x))
    with wave.open('AfterBell/sfx/'+name+'.wav','w') as w:
        w.setparams((1,2,sr,0,'NONE','NONE'));w.writeframes((np.clip(x,-1,1)*32760).astype('<i2').tobytes())
def begin(sec):
    global s,t
    t=np.arange(int(sr*sec))/sr;s=np.zeros(len(t))
def noise(low,high):
    n=len(s); a=rng.normal(size=n);x=np.fft.rfft(a)
    f=np.fft.rfftfreq(n,1/sr);y=np.fft.irfft(x*(f>low)*(f<high),n=n);return y/np.std(y)
def osc(hz):return np.sin(6.2831853*hz*t)
def env(at,fall,attack=.004):return np.clip((t-at)/attack,0,1)*np.exp(-np.maximum(t-at,0)/fall)
def echo(amount):
    for delay,p in [(.057,.42),(.106,.35),(.177,.31),(.25,.23),(.36,.16)]:
        n=int(delay*sr);s[n:]+=s[:-n]*(p*amount)
def loop(name,vol=.36):
 x=np.stack([.74*s+.26*np.roll(s,470),.85*s+.15*np.roll(s,637)],axis=1)
 x*=vol/max(np.max(abs(x)),1.e-7)
 with wave.open('AfterBell/sfx/'+name+'.wav','w') as w:
  w.setparams((2,2,sr,0,'NONE','NONE'));w.writeframes((x*32767).astype('<i2').tobytes())
def strike(at,hz,amp,length=3,voice=0):
 a=np.arange(int(sr*length))/sr;z=np.arange(len(a))+round(at*sr);z%=len(s)
 phase=2*np.pi*hz*a+.16*np.sin(2*np.pi*4.2*a)
 y=0
 for ratio,mix,decay in [(1,.67,1),(1.004,.25,.74),(2.008,.24,.58),(3.017,.145,.36),(5.41,.067,.18)]:
  y+=mix*np.sin(phase*ratio)*np.exp(-a*5/(length*decay))
 s[z]+=amp*y*np.minimum(1,a*124)
def freq(k):return 440*2**((k-69)/12)
for i,name in enumerate(['step','step2','step3','step4','stairs','boot','shut','locker_in','locker_out','breaker','land']):
 begin(1.26);s+=(noise(38,171)*.7+noise(380,1950)*.14+osc(81+i*6)*.34)*env(.01,.052+i*.003)+noise(107,470)*.53*env(.099,.042)
 if i>=4:s+=osc(122+7*i)*env(.04,.14)
 if i in (5,7,8,9):
  for j in range(5):strike(.1+.038*j,1772+151*j,.46,.38)
 echo(.48);wav(name,.36 if i<5 else .52)
for name,hz,cycles in [('bell',932,35),('roll',347,8),('locked',638,4),('click',2213,2),('wire',1440,2),('good',855,3),('strike',91,4)]:
 begin(.076*cycles+.84)
 for j in range(cycles):
  k=.076*j+.014
  s+=.19*noise(122,2411)*env(k,.024)
  for r in [1,1.49,2.73,3.34]:strike(k,hz*r*(1.+.002*sin) if (sin:=np.sin(j)) else hz*r,1./r,.572)
 if name in ['spot','strike','roll']:s+=noise(39,104)*env(.014,.34)
 echo(.66);wav(name,.49)
begin(1.3);s+=osc(55)*env(.025,.09,.018)+.63*osc(63)*env(.227,.059,.017)+noise(32,95)*.19*env(.04,.17);wav('pulse',.59)
begin(1.3);s+=osc(371+32*osc(4))*env(.071,.17)+noise(102,430)*env(.019,.32);wav('open',.4)
begin(1.3);s+=noise(373,821)*env(.055,.3,.22)+noise(1060,3100)*env(.625,.155,.1);wav('gasp',.34)
begin(.8);s+=noise(480,6800)*env(.015,.04)+noise(80,211)*env(.015,.139)+noise(2000,3600)*env(.18,.04);wav('pop',.63)
begin(2);s+=osc(100)*.36+osc(200)*.1+noise(1400,3690)*.016;wav('hum',.15)

# Chapter one foley. Each onset and resonance is synthesized offline.
for name,beats in {
 'shutter_flash':[(0,2000,.013),(.068,3450,.03),(.13,240,.06)],
 'barricade_drop':[(0,144,.12),(.21,95,.14),(.38,54,.23),(.59,167,.11)],
 'barricade_smash':[(0,64,.21),(.035,297,.07),(.09,495,.05),(.16,139,.09),(.24,1090,.11),(.41,144,.07)],
 'drawer_slide':[(0,215,.07),(.35,126,.082)],
 'dial_tick':[(0,1456,.012),(.037,532,.022)],
 'lever':[(0,652,.02),(.042,93,.083),(.079,2710,.032)],
 'door_slam_stun':[(0,71,.25),(.046,97,.19),(.094,380,.08),(.14,2387,.23)],
 'grab_scare':[(0,48,.55),(.014,77,.22),(.18,57,.39)],
 'roll_land':[(0,52,.21),(.12,91,.15),(.31,67,.14)],
 'trip':[(0,76,.24),(.08,254,.1),(.74,784,.24),(1.29,784,.24),(1.97,79,.12),(2.14,2119,.28),(2.66,82,.1),(2.8,2914,.32)]
}.items():
 begin(beats[-1][0]+.94)
 for at,hz,length in beats:
  s+=(noise(hz*.75,hz*2.32)*.52+noise(1200,6900)*.15+osc(hz)*.51)*env(at,length)
 if name=='shutter_flash':s+=.22*osc(1920+240*t)*env(.12,.32)
 if name=='drawer_slide':s+=noise(135,929)*env(.005,.17,.18)
 if name=='grab_scare':s+=osc(1170-323*t)*.36*env(.01,.29)+noise(613,2118)*.44*env(.01,.19)+osc(51-11*t)*env(0,.5)
 if name=='trip':s+=noise(800,3900)*.12*env(.33,.96)
 echo(.55);wav(name,.76 if name in ('grab_scare','trip','door_slam_stun') else .5)
begin(.62);s+=noise(250,1830)*env(.02,.094,.087);wav('jump',.23)
begin(.84);s+=osc(1328+884*t)*env(.018,.23,.27)+noise(790,3891)*env(.025,.19,.23);wav('windup',.48)
# Public-domain source: J. P. Ordway, Dreaming of Home and Mother,
# G. D. Russell & Co., Boston, 1868. Levy 100/068, first vocal phrase.
# Newly synthesized instruments, no recording of a modern arrangement.
scale=np.array([0,261.6256,293.6648,329.6276,349.2282,391.9954,440,493.8833,523.2511])
line=[5,3,5,8,6,8,5,5,1,2,3,2,1,2]
def layer(at,x):
 idx=(round(at*sr)+np.arange(len(x)))%len(s)
 s[idx]+=x
def drift(n,rate):
 step=max(1,int(sr/rate))
 return np.interp(np.arange(n),np.arange(0,n+step,step),rng.normal(size=len(range(0,n+step,step))))
def arc(sec,start,end,amp,formant=False):
 n=round(sr*sec);a=np.arange(n)/sr;u=a/sec
 rasp=drift(n,24)
 bow=drift(n,3)
 air=rng.normal(size=n)
 f=(start+(end-start)*(.5-.5*np.cos(u*np.pi)))*(1+.008*np.sin(34*a+bow)+.009*np.sin(6.2*a)+.006*rasp+.008*bow)
 ph=np.cumsum(f)*np.pi*2/sr
 y=np.zeros_like(a)
 if formant:
  # Air leakage, glottal jitter, shifting vowel resonances and an unsteady throat.
  ph+=np.cumsum(air)*.014+.18*drift(n,83)
  for j in range(1,12):
   hz=j*f
   coef=.34/j**1.7+.14*np.exp(-((hz-560-97*bow)/120)**2)+.12*np.exp(-((hz-1140+103*bow)/190)**2)+.055*np.exp(-((hz-2730)/288)**2)
   y+=np.sin(j*ph+1./j)*coef
  y*=np.clip(.76+.19*bow+.14*rasp,.19,1)
  y+=.11*drift(n,3400)*(.67+.28*rasp)+.043*air
  y=np.tanh(y*1.18)
 else:
  # Inharmonic rods under uneven bow pressure. The tail loses its upper partials first.
  for ratio,w in [(1,.22),(1.013,.18),(2.73,.19),(3.98,.11),(5.17,.13),(8.61,.08),(10.81,.045)]:
   grain=drift(n,73)
   y+=np.sin(ph*ratio+grain*.32+rasp*.34)*(.79+.07*grain+.12*rasp)*w
  y+=.156*drift(n,1300)+.063*air
  y*=np.clip(.61+bow*.23+.14*rasp,.17,1)
 return amp*np.sin(np.pi*u)**1.25*y
def hall(amount):
 # Sparse diffused early reflections using circular delay taps on looped stems.
 dry=s.copy()
 for lag in [36,58,71,83,109,147,211,293,359,421,529,633,829,983,1107]:
  s[:]+=np.roll(dry,int(sr*lag*.001))*rng.choice([-1,1])*amount*.33*np.exp(-lag/606)
def felt(at,n,amp=1,octave=1,length=4.8,detune=1):
 a=np.arange(round(sr*length))/sr
 phase=2*np.pi*scale[n]*octave*detune*(a+.00061*np.sin(3.9*a)+.00009*np.sin(49.2*a))
 y=np.zeros_like(a)
 for j,w in enumerate([.66,.46,.28,.094,.12,.049,.041,.022],1):
  b=phase*j*(1+.00023*j*j)
  y+=w*(np.sin(b)+.41*np.sin(b*1.0031))*np.exp(-(1.12+.37*j)*a)
 y+=rng.normal(size=len(a))*.084*np.exp(-a*103)
 layer(at,amp*y*np.minimum(1,a*282)*np.minimum(1,(length-a)*12))
def finish_loop(name,vol):
 # Periodic FFT beds and modulo-written tails. Ease both sides of seam to midpoint.
 n=int(.012*sr);p=(s[-1]+s[0])*.5
 s[:n]=p+(s[:n]-p)*np.linspace(0,1,n)
 s[-n:]=p+(s[-n:]-p)*np.linspace(1,0,n)
 loop(name,vol)
begin(52)
s+=.054*noise(42,121)+.037*noise(640,4900)+.012*noise(3300,10400)
for at in [4.4,31.8]:s+=noise(28,93)*env(at,2.9,.86)*.34
for at in rng.uniform(0,52,44):
 a=np.arange(7500)/sr
 layer(at,.075*np.sin(6.283*a*(rng.uniform(510,862)+a*2200))*np.exp(-44*a))
for j,n in enumerate(line):
 at=[.92,3.88,5.14,9.4,13.6,16.5,19.28,26.4,30.3,32.4,35.9,39.3,42.4,46.9][j]
 felt(at,n,.78,.5,6.1,.989 if j%4 else .972)
 if j%3==0:strike(at+.085,scale[n]*.35355,.167,6.2)
for at in [16.,39.]:layer(at,arc(7,293,221,.148,True))
hall(.73);finish_loop('bgm_menu',.54)
begin(64)
s+=(.49*osc(29)+.33*osc(43.5))*(.72+.23*osc(3/64)+.09*osc(7/64))
s+=noise(61,98)*.082+noise(137,373)*.029+noise(725,4200)*.017
for at in [2,18,36,54]:
 layer(at,arc(10,108+at*.18,74,.26))
for at in [12.7,42.6,56.2]:
 for k in range(4):layer(at+k*.23,arc(2.9,326,174,.093/(1+k),True))
hall(.73);finish_loop('bgm_explore',.44)
begin(36)
s+=noise(88,113)*.047+noise(520,1520)*.017
for j in range(15):
 h=[146.83,155.56,207.65,415.3,440,622.25][j%6]
 layer(j*2.26,arc(rng.uniform(6,13),h,h*rng.uniform(.97,1.09),.43))
hall(.73);finish_loop('bgm_suspense',.46)
begin(30)
at=.12
while at<29.6:
 for gap,amp in [(0,1.),(.163,.62)]:
  a=np.arange(round(.34*sr))/sr
  layer(at+gap,amp*(np.sin((76-55*a)*a*6.283)+.35*np.sin(784*a)+drift(len(a),330)*.41)*np.exp(-a*16)*np.minimum(1,a*84))
 at+=rng.uniform(.39,.6)
s+=noise(49,96)*.083+noise(980,3350)*.018
for i in range(28):
 h=rng.uniform(150,467)
 layer(i*1.065,arc(rng.uniform(2.5,5.1),h,h*rng.uniform(.72,1.75),.4))
for at in [.4,8.65,19.2,27.9]:
 for r in [1,2.39,3.12,5.392,8.6]:strike(at,83*r,.34/r**.6,4.8)
hall(.73);finish_loop('bgm_chase',.58)
for i in range(1,9):
 begin(5);felt(.011,i);echo(.56);wav('piano_note_'+str(i),.57)
begin(7)
for at,n,dur in [(0,6,1.64),(1.21,8,1.56),(2.3,5,3.1)]:
 layer(at,arc(dur,scale[n]*.989,scale[n]*.963,.53,True))
hall(.6);echo(.93);wav('ghost_hum_tail',.44)
begin(17)
for j,n in enumerate(line):
 at=.31+[0,1,1.5,2,4,5,6,8,9,9.5,10,11.5,12,13][j]*.94
 strike(at,scale[n]*2*rng.uniform(.976,1.009),.54,2.43)
 strike(at,scale[n]*4.021,.094,1)
 strike(at-.06,100,.062,.052)
echo(.56);wav('music_box_lullaby',.56)
for name in ['interference','radio_tune_static']:
 begin(5)
 s+=noise(420,6700)*(.31+.09*osc(4)+.06*osc(97))+noise(43,312)*.11+osc(100)*.21+osc(3073)*(.07+.047*osc(7))+osc(1927)*.09
 finish_loop(name,.49)
begin(5.8)
for at,h,k,dur in [(.09,321,219,1.36),(1.35,283,336,.31),(1.63,318,249,.64),(3.23,352,231,1.93)]:
 layer(at,arc(dur,h,k,.67,True))
 s+=noise(385,3811)*env(at,.19,.13)*.106
echo(.97);wav('weep',.45)
begin(7)
s+=noise(426,3650)*(.41+osc(12)*.045)*env(.44,3.7,1.2)+noise(90,347)*env(.2,2.)
for at in rng.uniform(.18,5.6,245):
  a=np.arange(1800)/sr
  layer(at,.22*np.sin(6.283*a*(rng.uniform(380,1691)+a*12423))*np.exp(-77*a))
for j in range(6):s+=osc(128-8*t)*env(.17+j*.19,.081)
echo(.55);wav('faucet_blood',.52)
# Restore the existing call on a narrowband tape. New dialogue is timed in drawing.gd.
with wave.open('AfterBell/sfx/wait.wav','rb') as w:
 v=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels()).mean(axis=1)/32768
 v=np.interp(np.arange(0,len(v),w.getframerate()/sr),np.arange(len(v)),v)
begin(15.6)
s+=noise(242,3200)*(.019+.023*np.cos(t*1.6)**8)+osc(100)*.017
a=np.fft.rfftfreq(len(v),1/sr)
layer(8.13,np.fft.irfft(np.fft.rfft(np.tanh(v*3))*(a<3090)*(a>318),n=len(v)))
for at in [.17,3.4,5.9,12.19,13.07,14.55]:s+=noise(110,3222)*env(at,.049)*.28
echo(.21);wav('radio_voice_994',.8)
for name in ['glass_crunch','blink_glitch','bone_sprain','talisman_burn','spot']:
 begin(2.8)
 if name=='glass_crunch':
  for j in range(33):
   at=rng.uniform(.02,.51)
   strike(at,rng.uniform(1950,8150),.34,.31)
   s+=noise(880,7500)*env(at,.019)*.41
 elif name=='blink_glitch':
  s+=noise(400,7100)*env(.006,.19)+noise(135,1400)*env(.78,.19)
  s+=osc(3840-38*t)*env(.02,.53)*.26+osc(60)*env(.76,.29)
  layer(.05,arc(.75,890,1330,.7,True))
 elif name=='bone_sprain':
  s+=noise(36,121)*env(.01,.34)*1.3
  for at in [.01,.034,.09,.225]:s+=noise(235,5600)*env(at,.019)*1.31
 elif name=='talisman_burn':
  s+=noise(53,402)*env(.02,.34,.092)+noise(1240,8330)*env(.05,.45)*.43
  for j in range(35):s+=noise(750,6700)*env(rng.uniform(.1,1.23),.008)*.38
 else:
  s+=noise(49,148)*env(.005,.31)+noise(920,5600)*env(.007,.48)*.32
  for i in range(5):
   layer(.022*i,arc(1.02+i*.14,671+i*62,1283-i*181,.75,True))
   layer(.015*i,arc(1.39,457+i*15,2048-i*417,.48))
  s+=noise(1050,3770)*env(.026,.35,.09)*.37
  s=np.tanh(1.73*s)
 echo(.54);wav(name,.78)
