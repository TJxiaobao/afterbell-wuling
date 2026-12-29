extends "res://plan.gd"
const ROUND=1800.
const BOT=-1
const TRUE_END="迟到十年的回眸"
const BAD_END="无尽夜自习"
# Only the server advances cues. Clients use the same remaining times for lights,
# sound and animation. A glimpse has no actor, attack, collision or noise target.
enum Vision { NONE, CROSSING, MIRROR, WINDOW, PIANO }
const HUNT_SECONDS=20.
const REST_SECONDS=75.
const GLASS_WINDOW=10.
const ESCAPE_SECONDS=90.
var vision=Vision.NONE
var manifest=0.
var rest=0.
var glass_chain=0.
var crossed=false
var slammed=false
var closing_door=-1
var mirror_at=Vector2.ZERO
var listener=0
var window_wait=0.
const SYS_FIELDS=["vision","manifest","clock","chapter","transition","water","washed","record","tape","frequency","listened","art","score","letter","tuned","tune_time","reconciled","lure","watch","phantom","reveal","scare","shatter","inserted","start_gap","power","main","gate","latch","side","broadcast","blackout","sense","roll","rail","east_count","noise_time","unlocked","tripped","read_book","class_key","drawer_open","box_open","card","coop","swiped"]
var actors={}
var transition=0.
var water=0.
var washed=false
var record=false
var tape=false
var frequency=880
var listened=false
var art=false
var score=false
var letter=false
var tuned=false
var tune_time=0.
var reconciled=false
var inserted=false
var watch=0.
var phantom=0.
var reveal=0.
var scare=0.
var shatter=0.
var phantom_pos=Vector3.ZERO
var exposed=0
var motif=[]
var year=0
var seat=0
var confession=false
var direction=Vector2.ZERO
var lure_pos=Vector3.ZERO
var lure_id=0
var seen_rooms=0
var glass_mask=0
var telegraph=0.
var spook_id=0
var aim_id=0
var clock=ROUND
var result=""
var start_gap=0.
var notes=[]
var stamp=0
var tripped=false
var codes=[]
var known=[]
var wheels=[]
var slides=[]
var switches=[]
var volts=[]
var read_book=false
var class_key=false
var drawer_open=false
var box_open=false
var card=false
var swiped=false
var boxes=[]
var stock=[]
var loot=[]
var marks=[]
var power=false
var main=0.
var gate=0.
var latch=0.
var side=0.
var east_count=0
var broadcast=0.
var blackout=0.
var dark_loc=Vector3.ZERO
var sense=0.
var roll=0.
var roll_taken=false
var roll_target=0
var roll_time=0.
var roll_echo=0.
var roll_pos=Vector3.ZERO
var answered_by=0
var noise_time=0.
var noise_loc=Vector3.ZERO
var alarms=[]
var raising=0
var final_score=0
var revision=0
var cooldowns=["blink","burn","fracture","safe","cd","bell","fake","gasp","call","flash","reach","land","slow","boost","stun","swing","lock","mist","piano"]
var path=PackedVector2Array()
var brain=0.
var memory=0.
var wander=0
var goal=Vector2.ZERO
var goal_f=0
var lure=0.
var search=0.

func create_actor(n,v,g):
	return {"name":n,"v":v,"f":0,"g":g,"yaw":PI/2 if g else PI,"run":false,"move":false,"low":false,"light":false,"stowed":false,"stalk":0.,"stalk_yaw":0.,"stalk_cd":19.,"down":0.,"hits":0,"safe":0.,"hide":-1,"cd":0.,"out":false,"stamina":1.,"saved":0,"got":0,"caught":0,"closings":0,"hiding":0.,"slots":[0,0,0,0,0],"slot":0,"cells":2,"sprain":false,"fracture":0.,"patch":0.,"burn":0.,"blink":0.,"chase":false,"keys_played":0,"last_key":0,"dir":Vector2.ZERO,"parts":0,"panic":0.,"battery":1.,"breath":1.,"hold":false,"gasp":0.,"hurt":false,"bell":0.,"fake":0.,"call":0.,"keys":0,"flash":0.,"jh":0.,"vy":0.,"fall":false,"slow":0.,"land":0.,"pitch":0.,"panel":-1,"motion":0,"target_switch":-1,"has_lamp":false,"reach":0.,"boost":0.,"rescue":0.,"wind":0.,"swing":0.,"stun":0.,"smash":0.,"rack":-1,"struggle":0.,"grabbed":0.,"attacker":0,"lock":0.,"film":0,"inspect":-1,"mist":0.,"piano":0.,"assist":false,"west":false}

func start(names,practice=false,team=false,first=1):
	actors={}
	notes=[]
	stamp=0
	revision=1
	clock=ROUND
	start_gap=ROUND
	vision=Vision.NONE
	manifest=0.
	rest=0.
	glass_chain=0.
	crossed=false
	slammed=false
	closing_door=-1
	listener=0
	window_wait=3.
	chapter=clampi(first,1,3)
	for key in ["washed","record","tape","listened","art","score","letter","tuned","reconciled","inserted","confession"]:set(key,false)
	for key in ["water","watch","phantom","reveal","scare","shatter","transition","tune_time","telegraph"]:set(key,0.)
	frequency=880
	seen_rooms=0
	glass_mask=0
	exposed=0
	spook_id=0
	lure_id=0
	aim_id=0
	lure_pos=Vector3.ZERO
	dark_loc=Vector3.ZERO
	phantom_pos=Vector3.ZERO
	coop=team
	unlocked=false
	tripped=false
	read_book=false
	drawer_open=false
	class_key=false
	box_open=false
	card=false
	swiped=false
	barricades.fill(0)
	seat=randi_range(1,4)
	year=randi_range(1981,1999)
	var filing=year-1
	# Allow time between the fall, the second entry at 21:40 and the fire.
	codes=[seat*2,randi_range(1,7),randi_range(1,9),1,int(filing/10.)%10,filing%10]
	var melody=[5,3,5,8,6,8,5,5,1,2,3,2,1,2]
	var start_note=randi_range(0,melody.size()-4)
	motif=melody.slice(start_note,start_note+4)
	wheels=[0,0,0,0,0,0]
	known=[-1,-1,-1,-1,-1,-1]
	switches=[0,0,0,0,0,0,0]
	volts=[]
	for i in 7:
		var values=[[110,165,110],[55,165,-55],[110,165,-55],[55,55,110],[165,55,110],[275,-55,110]].pick_random().duplicate()
		values.shuffle()
		volts.append(values)
	slides=[]
	slides.resize(caches.size())
	slides.fill(false)
	result=""
	solo=practice
	tour=false
	marks=[]
	alarms=[]
	power=false
	rail=false
	main=0.
	gate=0.
	latch=0.
	side=0.
	east_count=0
	broadcast=0.
	blackout=0.
	sense=0.
	roll=0.
	roll_taken=false
	roll_target=0
	roll_time=0.
	roll_echo=0.
	roll_pos=Vector3.ZERO
	answered_by=0
	noise_time=0.
	raising=0
	brain=0.
	memory=0.
	wander=0
	search=0.
	lure=0.
	path.clear()
	boxes=[-1.,-1.,-1.,-1.,0.,0.,-1.]
	stock=[0,0,0,0,1,1,0]
	loot=[3,4,5,2,2,3,4,5,2,3,4,4,5,2,3,5,2,4,3,5,4,2]
	for i in range(9):
		for j in [2*i,2*i+1]:
			opened[j]=i>0 and j%2==1
			angles[j]=0. if i==0 else (95. if opened[j] else 30.)
			speeds[j]=0.
	var ghost=BOT if solo or coop else names.keys().pick_random()
	var k=0
	for id in names:
		var v=Vector2(-14.+[0.,1.58,-1.58,2.67,-2.67,1.79][k],-12.41 if k<5 else -14.71)
		actors[id]=create_actor(names[id],Vector2(25.,-11.75) if id==ghost else v,id==ghost)
		k+=1
	if solo or coop:actors[BOT]=create_actor("林晓薇",Vector2(25.,-11.75),true)
	final_score=actors.size()-1
	if chapter>1:
		unlocked=true
		class_key=true
		read_book=true
		drawer_open=true
		washed=true
		opened[1]=true
		angles[1]=95.
		trip()
		if chapter==3:
			boxes[4]=6.
			boxes[5]=6.
			frequency=994
			listened=true
			tuned=true
			tune_time=16.
			record=true
			tape=true
			card=true
			rail=true
			box_open=true
		k=0
		for a in actors.values():
			if a.g:continue
			a.v=Vector2(18.9+(k%2)*.91,6.1+floorf(k/2.)*.97) if chapter==2 else Vector2(-20.+k*.88,-6.7)
			a.f=chapter-2
			a.yaw=PI/2 if chapter==2 else -PI/2
			a.safe=8.
			if chapter==3:
				a.film=3
				a.slots[1]=3
				a.slots[4]=1
			k+=1
	transition=3.

func return_parts(_p):
	revision+=1

func advance(next):
	if directed():
		if manifest>0:withdraw()
		clear_vision()
		glass_chain=0.
		window_wait=3.
		start_gap=ROUND
	chapter=next
	rail=next>=3
	transition=3.
	for a in actors.values():
		if not a.g:
			a.safe=maxf(a.safe,5.)
			a.stalk=0.
			a.stalk_cd=23.
	path.clear()
	memory=0.
	brain=0.
	notice("","open",FIRE if next==2 else Vector2(-26.5,-6))
	revision+=1

func directed():
	return actors.has(BOT) and not tour

func ghost_active():
	if tour or not tripped or start_gap>0:return false
	if not directed():return true
	return (chapter==2 and manifest>0) or (chapter==3 and power)

func ghost_actor():
	if not ghost_active():return null
	for a in actors.values():
		if a.g and a.hits<3:return a
	return null

func repaired():
	var count=0
	for b in boxes:
		if b>=6.:count+=1
	return count
func alive():
	var count=0
	for p in actors.values():
		if not p.g and not p.out:count+=1
	return count
func escaped():
	var count=0
	for p in actors.values():
		if p.out:count+=1
	return count
func required():return mini(final_score,maxi(1,actors.size()-1))
func active(p):return not p.g and not p.out and p.down<=0 and p.grabbed<=0 and p.hide<0
func notice(msg,k="note",v=Vector2.ZERO,f=0):
	stamp+=1
	notes.append([stamp,msg,k,v,f])
	if notes.size()>8:notes.pop_front()
func noise(v,f,d=4.):
	noise_loc=Vector3(v.x,f,v.y)
	noise_time=d
	if not directed() or not ghost_active():return
	if lure<=0.:
		goal=v
		goal_f=f
		memory=8.
		brain=0.
func check():
	if result!="" or tour:return
	if not directed() and not actors.values().any(func(a):return a.g and a.hits<3):result="林晓薇离开了学校"
	elif clock<=0. or alive()==0:result=BAD_END

func leave_school(p,west):
	p.out=true
	p.light=false
	p.west=west
	if not west or not card or not letter or (solo and not reconciled):
		result=BAD_END
		return
	for a in actors.values():
		if a.hits>=3 or (not a.g and not a.out and (a.down>0 or a.grabbed>0 or a.f!=0 or a.v.distance_to(WEST)>3.25)):
			result=BAD_END
			return
	if alive()==0:result=TRUE_END

func revive(p):
	p.down=0.
	p.safe=5.
	p.light=p.has_lamp and p.battery>.02
	p.struggle=0.

# One volunteer can divert the call. Only the position at the time of answering is revealed.
func start_rollcall():
	if solo or tour or roll_taken:return
	roll_taken=true
	var students=[]
	for id in actors:
		var p=actors[id]
		if not p.g and not p.out and p.down<=0.:students.append(id)
	if students.size()<2:return
	roll_target=students.pick_random()
	roll_time=12.
	notice("晚点名  ·  "+actors[roll_target].name,"bell")

func resolve_rollcall(id):
	var p=actors[id]
	var volunteer=id!=roll_target
	if volunteer:answered_by=id
	roll_pos=Vector3(p.v.x,p.f,p.v.y)
	roll_echo=4. if volunteer else 8.
	roll_time=0.
	var line=p.name+" 替 "+actors[roll_target].name+" 答了到" if volunteer else "无人应答  ·  "+p.name+" 的位置暴露了"
	notice(line,"here" if volunteer else "alarm",p.v,p.f)
	roll_target=0

func rollcall_tick(dt):
	roll_echo=maxf(0.,roll_echo-dt)
	if not roll_target:return
	var p=actors.get(roll_target)
	if p==null or p.g or p.out:
		roll_time=0.
		roll_target=0
		return
	roll_time=maxf(0.,roll_time-dt)
	if roll_time==0.:resolve_rollcall(roll_target)

func student_tick(p,dt):
	var pair=false
	var near=100.
	for a in actors.values():
		if a.f!=p.f or a==p or a.out:continue
		var d=a.v.distance_to(p.v)
		if not a.g and d<=8:pair=true
		if a.g and ghost_active():near=minf(near,d)
	p.panic=clampf(p.panic+dt*(-.24 if pair else (.21 if near<8. else (-.043 if p.light or power else .024))),0.,1.)
	p.battery=clampf(p.battery+dt*(-.003 if p.light else .00045),0.,1.)
	if p.battery<=0:p.light=false
	p.hold=p.hide>=0 and p.keys&8 and p.breath>0. and p.gasp<=0
	p.breath=clampf(p.breath+dt*(-.143 if p.hold else .09),0.,1.)
	if manifest>0 and p.hold and not p.light and p.breath>0:
		p.hiding+=dt
		if p.hiding>=4.-.000001:withdraw()
	else:p.hiding=0.
	if tour:p.battery=1.;p.panic=0.
	if p.hold and p.breath<=0.:
		p.gasp=4.
		p.hold=false
		notice("","gasp",p.v,p.f)
		noise(p.v,p.f)
func work_tick(dt):
	if raising>0 and power:
		gate=minf(1.,gate+dt/3.2)
		if gate>=1.:latch=90.
		if roll<=0. and broadcast<=0. and gate<1.:
			roll=.82
			notice("","roll",WEST,0)
			noise(WEST,0)
	elif latch<=0 and gate>0:
		gate=maxf(0.,gate-dt*.156)

func trip():
	if tripped:return
	tripped=true
	if not directed():start_gap=0.
	for a in actors.values():
		if a.g:
			if directed():continue
			a.v=Vector2(10.1,-7.)
			a.bell=8.
			a.fake=5.
			continue
		a.has_lamp=true
		a.slot=0
		a.stowed=false
		a.light=a.hide<0
		a.safe=4.
		a.stalk=0.
		a.stalk_cd=19.
	notice("","trip",DESK)
	noise(Vector2(-14,-7),0,6.)

func clear_vision():
	vision=Vision.NONE
	phantom=0.
	scare=0.

func glimpse(kind,at,f,seconds,cue):
	vision=kind
	phantom=seconds
	phantom_pos=Vector3(at.x,f,at.y)
	notice("",cue,at,f)

func in_beam(p,at):
	var ray=at-p.v
	return p.light and p.panel<0 and absf(p.pitch)<.39 and ray.normalized().dot(Vector2.UP.rotated(-p.yaw))>.94 and visible(p.v,at,p.f)

func surroundings(p):
	if not directed() or not tripped or p.f or p.panel>=0 or ghost_active():return
	if chapter==1 and p.v.y>=-8.94 and p.v.y<=-5.3:
		var at=Vector2(p.v.x+16.6,-7.)
		if not crossed and not washed and p.v.x<2. and in_beam(p,at):
			crossed=true
			glimpse(Vision.CROSSING,Vector2(at.x,-8.55),0,1.1,"white_drift")
		if not slammed and p.v.x> -2.:
			slammed=true
			for i in [2,1,0]:
				if angles[i]<1.:continue
				closing_door=i
				opened[i]=false
				speeds[i]=angles[i]/.43
				notice("","open",doors[i][1].get_center())
				break
	elif chapter==2 and not listened and rest<=0 and window_wait<=0 and phantom<=0 and absf(p.v.x)<21. and p.v.y> -5. and p.v.y<9.:
		for at in [Vector2(-14,8.48),Vector2(14,8.48),Vector2(.9,8.48),Vector2(-8.,-4.5),Vector2(8.,-4.5)]:
			var d=p.v.distance_to(at)
			if d<7. or d>19. or not in_beam(p,at):continue
			window_wait=26.
			glimpse(Vision.WINDOW,at,0,.5,"window_weep")
			break

# Favor a clear approach and keep away from teammates. The final pursuit
# begins upstairs and gets its first intercept after the bell.
func emerge(target,finale=false):
	if not directed() or ghost_active() or target==null:return
	if finale:
		if chapter!=3 or not power:return
		clock=ESCAPE_SECONDS
		rest=0.
	elif chapter!=2 or rest>0:return
	clear_vision()
	var b=actors[BOT]
	var best=-INF
	var z=-7. if finale or target.v.y< -5. else 7.
	for x in [-20.,-14.,-7.,0.,7.,14.,20.]:
		var at=Vector2(x,z)
		if not walkable(at,target.f):continue
		var distance=at.distance_to(target.v)
		var nearest=distance
		for player in actors.values():
			if not player.g and not player.out and player.f==target.f:
				nearest=minf(nearest,at.distance_to(player.v))
		var rank=-absf(distance-16.)-maxf(0.,7.-nearest)*6.
		if visible(at,target.v,target.f):rank+=2.
		if rank>best:
			best=rank
			b.v=at
	start_gap=0.
	b.f=target.f
	b.jh=0.
	b.yaw=atan2(b.v.x-target.v.x,b.v.y-target.v.y)
	b.chase=true
	b.bell=2.6 if finale else HUNT_SECONDS
	b.fake=9. if finale else HUNT_SECONDS
	b.mist=0.
	b.cd=.6
	path.clear()
	search=0.
	brain=0.
	goal=target.v
	goal_f=target.f
	memory=8.
	glass_chain=0.
	if not finale:
		manifest=HUNT_SECONDS
		for a in actors.values():
			if a.panel==10:a.panel=-1
			a.hiding=0.
		notice("","radio_burst",RADIO)
	notice("","emerge",b.v,b.f)

func withdraw():
	if not directed() or manifest<=0:return
	var b=actors[BOT]
	notice("","long_sigh",b.v,b.f)
	manifest=0.
	start_gap=ROUND
	rest=REST_SECONDS
	glass_chain=0.
	b.mist=.75
	b.chase=false
	b.run=false
	b.move=false
	b.inspect=-1
	for key in ["blink","wind","lock","swing","smash","stun","cd"]:b[key]=0.
	for a in actors.values():
		a.hiding=0.
		if a.grabbed>0 and a.attacker==BOT:
			a.grabbed=0.
			a.attacker=0
			a.safe=3.
	search=0.
	memory=0.
	brain=0.
	path.clear()
	noise_time=0.

func director_tick(dt):
	rest=maxf(0.,rest-dt)
	window_wait=maxf(0.,window_wait-dt)
	glass_chain=maxf(0.,glass_chain-dt)
	if manifest>0:
		if manifest<=dt+.000001 or chapter!=2:withdraw()
		else:manifest-=dt
	if phantom<=.000001 and vision!=Vision.NONE:clear_vision()
	if vision==Vision.CROSSING:
		var u=(1.1-phantom)/1.1
		phantom_pos.z=lerpf(-8.55,-5.48,u)
	if chapter==1 and water>0 and water<=5.200001 and water+dt>5.200001:
		glimpse(Vision.MIRROR,mirror_at,0,.75,"mirror_pulse")

func mirror_dark():
	return vision==Vision.MIRROR and phantom>.40

func systems(dt):
	for name in ["transition","water","phantom","reveal","scare","shatter","telegraph"]:
		set(name,maxf(0.,get(name)-dt))
	if directed():director_tick(dt)
	if reveal>0 and actors.has(exposed):
		var a=actors[exposed]
		noise_loc=Vector3(a.v.x,a.f,a.v.y)
		noise_time=reveal
	if tuned and tune_time<15.6:
		tune_time+=dt
		if tune_time>=15.6-.000001:
			tune_time=15.6
			var first_play=not listened
			listened=true
			if first_play and directed():
				var target=actors.get(listener)
				if target==null or target.out:target=quarry(actors[BOT])
				emerge(target)
			notice("磁带到头了。盘芯里夹着一张封条。","drawer_slide",RADIO)
	var b=ghost_actor()
	if b==null:return
	if b.blink>0 and b.blink<=dt+.000001:
		b.blink=0.
		b.v=Vector2(dark_loc.x,dark_loc.z)
		b.f=int(dark_loc.y)
		b.jh=ground(b.v,b.f)
		b.vy=0.
		b.cd=.26
		path.clear()
		brain=0.
		if actors.has(aim_id):
			var a=actors[aim_id]
			b.yaw=atan2(b.v.x-a.v.x,b.v.y-a.v.y)
			goal=a.v
			goal_f=a.f
			memory=6.
		notice("","strike",b.v,b.f)
	if lure>0:
		lure=maxf(0.,lure-dt)
		var to=Vector2(lure_pos.x,lure_pos.z)
		if lure<=0:
			b.v=to
			b.f=int(lure_pos.y)
			b.jh=ground(to,b.f)
		if b.f==int(lure_pos.y) and b.v.distance_to(to)<.72:
			lure=0.
			watch=7.
			b.move=false
			b.yaw=atan2(b.v.x-to.x,b.v.y-to.y)
			if gate>=1. and actors.has(lure_id) and actors[lure_id].v.distance_to(WEST)<4.:reconciled=true
	elif watch>0:watch=maxf(0.,watch-dt)
	if watch<=0 and lure<=0 and not alarms.is_empty():
		alarms.clear()
		revision+=1

func restore_torch(p):
	if p.slot>0 and p.slots[p.slot]<=0:
		p.slot=0
		if p.stowed:
			p.light=p.has_lamp and p.battery>.008
			p.stowed=false

func trigger_stalk(p):
	p.stalk=3.2
	p.stalk_yaw=p.yaw
	p.stalk_cd=36.
	var behind=p.v-Vector2.UP.rotated(-p.yaw)*1.35
	notice("","stalk_whisper",behind,p.f)

func taboo_tick(id,p,dt):
	if not directed() or not tripped or power or ghost_active() or tour:
		p.stalk=0.
		return
	if p.stalk>0.:
		if p.hide>=0:
			p.stalk=0.
			p.stalk_cd=34.
			notice("","long_sigh",p.v-Vector2.UP.rotated(-p.stalk_yaw)*1.1,p.f)
			return
		if p.panel>=0 or not active(p) or water>0:
			p.stalk=0.
			return
		var prev=p.stalk
		var rate=1.85 if not p.light and not p.move else 1.
		p.stalk=maxf(0.,p.stalk-dt*rate)
		if prev>1.75 and p.stalk<=1.75:
			notice("","step4",p.v-Vector2.UP.rotated(-p.stalk_yaw)*.95,p.f)
		if p.stalk<.15 or p.stalk>2.55:
			if p.stalk==0.:
				p.stalk_cd=randf_range(30.,42.)
				p.panic=maxf(0.,p.panic-.24)
				notice("","sigh",p.v-Vector2.UP.rotated(-p.stalk_yaw)*1.1,p.f)
			return
		if absf(wrapf(p.yaw-p.stalk_yaw,-PI,PI))>1.98:
			p.stalk=0.
			p.stalk_cd=40.
			if p.slots[2]>0:
				p.slots[2]-=1
				restore_torch(p)
				p.burn=.96
				p.safe=5.
				notice("护身符在背后烧成了灰。","talisman_burn",p.v,p.f)
				return
			var back=p.v+Vector2.UP.rotated(-p.yaw)*.88
			vision=Vision.PIANO
			phantom=.82
			phantom_pos=Vector3(back.x,p.f,back.y)
			scare=.72
			spook_id=id
			p.light=false
			p.stowed=false
			p.panic=1.
			p.land=.65
			notice("……叫你别回头。","grab_scare",back,p.f)
			if p.hurt:injure(p)
			else:
				p.hurt=true
				p.hits=maxi(1,p.hits)
		return
	if water>0 or broadcast>0 or phantom>0 or scare>0 or p.panel>=0 or p.hide>=0 or p.safe>0:return
	p.stalk_cd=maxf(0.,p.stalk_cd-dt*(1.35 if p.run and p.light else (.65 if p.low else 1.)))
	if p.stalk_cd<=0. and (absf(p.v.y)<9.2 or absf(p.v.x)>20.5) and p.move and p.dir.length_squared()>.01 and Vector2.UP.rotated(-p.yaw).dot(p.dir.normalized())>.45:
		if not actors.values().any(func(a):return a.stalk>0.):trigger_stalk(p)

func hazard(id,p):
	if p.fall or p.vy!=0:return
	for i in SHARDS.size():
		var q=SHARDS[i]
		if glass_mask&(1<<i) or p.f!=int(q.y) or p.v.distance_to(Vector2(q.x,q.z))>.92:continue
		glass_mask|=1<<i
		revision+=1
		notice("","glass_crunch",p.v,p.f)
		if directed() and chapter==2:
			var at=Vector2(p.v.x+(-13. if p.v.x>0 else 13.),p.v.y)
			notice("","glass_echo",at,0)
			if glass_chain>0:emerge(p)
			elif rest<=0 and manifest<=0:glass_chain=GLASS_WINDOW
		else:summon(p)
	surroundings(p)
	if vision!=Vision.NONE or phantom<=0 or p.f!=int(phantom_pos.y):return
	var at=Vector2(phantom_pos.x,phantom_pos.z)
	var ray=at-p.v
	if not visible(p.v,at,p.f):return
	if ray.length()<2.6 or (p.light and ray.length()<19 and absf(p.pitch)<.41 and ray.normalized().dot(Vector2.UP.rotated(-p.yaw))>.967):
		phantom=0.
		scare=.68
		p.panic=1.
		p.panel=-1
		exposed=id
		spook_id=id
		reveal=5.
		noise(p.v,p.f,5.)
		notice("","spot",p.v,p.f)

func summon(p):
	noise(p.v,p.f,6.)
	var b=ghost_actor()
	if b!=null:blink(b,p,true)

func blink(b,a,forced=false):
	if not ghost_active() or (directed() and not power) or a==null or b.stun>0 or b.lock>0 or b.blink>0 or lure>0 or watch>0 or (not forced and b.bell>0):return
	var dir=a.dir.normalized() if a.dir.length_squared()>.01 else Vector2.UP.rotated(-a.yaw)
	for angle in [0.,.18,-.18,2.36,-2.36,PI,PI/2,-PI/2]:
		for dist in [7.5,6.5,8.5]:
			var pos=a.v+dir.rotated(angle)*dist
			if stair(pos) or not walkable(pos,a.f):continue
			if angle==0. and not visible(a.v,pos,a.f):continue
			dark_loc=Vector3(pos.x,a.f,pos.y)
			aim_id=actors.find_key(a)
			b.bell=7. if power and actors.has(BOT) else 14.
			b.blink=.8
			b.wind=0.
			b.move=false
			blackout=.18
			notice("","blink_glitch",pos,a.f)
			return

func haunt(b,a):
	if not ghost_active() or (directed() and not power) or a==null or b.stun>0 or b.fake>0 or watch>0 or lure>0:return
	b.fake=22.
	sense=3.5
	phantom=21.
	var v=a.v
	var at=Vector2(clampf(v.x+(7. if v.x<0 else -7.),-18.,18.),7.96 if v.y>0 else -8.06)
	if v.x>16 and v.y< -7 and not a.f:at=Vector2(25,-19.87)
	if not walkable(at,a.f):at.y+=-.93 if at.y>0 else .93
	phantom_pos=Vector3(at.x,a.f,at.y)
	notice("","weep",at,a.f)

func quarry(b):
	var h=null
	var best=INF
	for a in actors.values():
		if a.g or a.out or a.down>0 or a.grabbed>0 or a.safe>2.:continue
		var d=a.v.distance_to(b.v)+12*abs(a.f-b.f)+(40 if a.hide>=0 else 0)
		if reveal>0 and actors.get(exposed)==a:d=-1
		if d<best:
			h=a
			best=d
	return h

func step(dt,commands):
	if result!="":return
	if not tour:clock=maxf(0.,clock-dt)
	
	systems(dt)
	for i in doors.size():
		var old=angles[i]
		angles[i]=move_toward(old,95. if opened[i] else 0.,speeds[i]*dt)
		if angles[i]==old or angles[i] not in [0.,95.]:continue
		if closing_door==i:
			closing_door=-1
			if angles[i]==0.:
				notice("","shut",doors[i][1].get_center())
				notice("","chalk",Vector2(0,-9.26))
		for a in actors.values():
			if a.out or a.f!=doors[i][0] or (a.g and not ghost_active()):continue
			var q=Geometry2D.get_closest_point_to_segment(a.v,hinge(i),leaf_end(i,angles[i]))
			if a.v.distance_to(q)<.345:
				var n=(a.v-q).normalized()
				if n==Vector2.ZERO:n=Vector2.UP
				if ground(q+n*.352,a.f)<=a.jh+.01:a.v=q+n*.352
	for field in ["latch","side","broadcast","blackout","sense","roll","noise_time"]:
		set(field,maxf(0.,get(field)-dt))
	raising=0
	for id in actors:
		var p=actors[id]
		for key in cooldowns:p[key]=maxf(0.,p[key]-dt)
		if p.g and not ghost_active():continue
		if p.patch>0:
			p.patch=maxf(0.,p.patch-dt)
			if p.patch==0.:
				p.sprain=false
				p.hurt=false
				p.hits=0
				p.panic=0.
				p.slots[4]-=1
				restore_torch(p)
				notice("","good",p.v,p.f)
			continue
		if p.fracture>0:continue
		if p.grabbed>0.:
			p.grabbed=maxf(0.,p.grabbed-dt)
			if p.grabbed<=0.:injure(p)
			continue
		if p.down>0.:
			p.down=maxf(0.,p.down-dt)
			if p.down==0 or (p.down<=12.5 and p.struggle>=1.):revive(p)
			continue
		if p.g and (p.mist>0 or p.blink>0 or watch>0 or combat_tick(p,dt)):continue
		if p.g and lure>0:
			navigate(p,Vector2(lure_pos.x,lure_pos.z),int(lure_pos.y),dt)
			continue
		if id==BOT:continue
		var c=commands.get(id,[Vector2.ZERO,p.yaw,0,0.])
		p.keys=c[2]
		p.pitch=c[3] if c.size()>3 else 0.
		p.assist=false
		if p.out:
			if p.west and p.keys&4:
				raising+=1
				p.assist=true
			continue
		if not p.g:student_tick(p,dt)
		if c[0].length_squared()>.01:p.panel=-1
		move_actor(p,c[0].rotated(-c[1]),c[1],c[2],dt)
		if not active(p):continue
		if not tripped and unlocked and (p.v.y>=-8.97 or p.v.x> -6.65):trip()
		taboo_tick(id,p,dt)
		if not active(p):continue
		hazard(id,p)
		if p.panel<0:scan_clues(p)
		if p.panel>=0 or p.fracture>0:continue
		var pick=interaction(id) if p.keys&4 and p.panel<0 else []
		if not pick.is_empty() and pick[0]=="save":
			p.rescue+=dt
			if p.rescue>=1.2:
				var friend=actors[pick[1]]
				revive(friend)
				p.saved+=1
				friend.boost=2.5
				p.boost=2.5
				p.rescue=0.
				notice("","wire",p.v,p.f)
		else:p.rescue=0.
		if not pick.is_empty() and pick[0]=="lift":
			raising+=1
			p.assist=true
	work_tick(dt)
	rollcall_tick(dt)
	if directed() and ghost_active():think(dt)
	check()

func scan_clues(p):
	var room=ROOMS.find(where(p.v,p.f))
	if room>=0 and not (seen_rooms&(1<<room)):
		seen_rooms|=1<<room
		revision+=1
	if room!=0:return
	var origin=Vector3(p.v.x,p.jh+(1.09 if p.low else 1.61),p.v.y)
	var look=Vector3.FORWARD.rotated(Vector3.RIGHT,p.pitch).rotated(Vector3.UP,p.yaw)
	for i in 2:
		if known[i]>=0:continue
		var ray=CLUES[i]-origin
		if ray.dot(look)<0 or (ray-look*ray.dot(look)).length()>(1.58 if i==0 else .62):continue
		known[i]=seat if i==0 else codes[1]*5
		revision+=1
		notice("","wire",p.v,p.f)

func combat_tick(p,dt):
	if p.stun>0 or p.lock>0:
		p.move=false
		return true
	if p.smash>0.:
		p.smash=maxf(0.,p.smash-dt)
		if p.smash==0.:
			barricades[p.rack]=2
			notice("","barricade_smash",rack_rect(p.rack).get_center(),p.f)
			revision+=1
		return true
	if p.wind>0.:
		p.wind=maxf(0.,p.wind-dt)
		if p.wind==0.:
			p.swing=.29
			p.cd=1.55
			if p.inspect>=0:
				for b in actors.values():
					if b.hide==p.inspect and b.safe<=0 and not b.hold:grab(p,b)
				p.inspect=-1
			else:
				move_actor(p,Vector2.UP.rotated(-p.yaw),p.yaw,0,.065)
				hit(p)
			notice("","strike",p.v,p.f)
		return true
	return p.swing>0

func windup(p,inspect=-1):
	if p.cd>0 or p.wind>0 or p.lock>0 or p.smash>0 or p.stun>0 or not ghost_active():return
	p.wind=.45
	p.inspect=inspect
	p.move=false
	notice("","windup",p.v,p.f)

func stun(p,seconds):
	p.stun=seconds
	p.lock=0.
	p.wind=0.
	p.smash=0.
	p.swing=0.
	p.cd=seconds
	p.move=false
	var to=p.v-Vector2.UP.rotated(-p.yaw)*.54
	if walkable(to,p.f,false,p.jh):p.v=to

func jump(p):
	if p.g or p.sprain or p.fracture>0 or p.patch>0 or not active(p) or p.panel>=0 or p.vy!=0. or p.jh>ground(p.v,p.f)+.02:return
	p.vy=6.9
	notice("","jump",p.v,p.f)

func move_actor(p,dir,yaw,buttons,dt,preview=false):
	if p.fracture>0 or p.patch>0 or p.blink>0:return
	p.yaw=yaw
	p.low=(buttons&2)!=0 and not p.g
	p.move=false
	p.run=false
	if p.out or p.hide>=0 or p.down>0 or p.grabbed>0 or (p.g and (not ghost_active() or p.stun>0)):return
	p.dir=dir
	var vel=3.9 if p.g else 3.5
	p.run=(buttons&1)!=0 and p.stamina>0 and not p.low and dir.length_squared()>.01
	if p.g:
		p.run=p.chase or p.run or power or (not actors.has(BOT) and tripped)
		if p.run:vel=(6.1 if directed() else 6.3) if power else 5.75
	elif p.run:
		vel=6.5
		p.stamina-=dt*.19
		if p.stamina<0:p.stamina=-.22
	else:p.stamina=minf(1.,p.stamina+dt*.16)
	if p.low:vel=1.9
	if p.sprain:vel*=.62
	if p.boost>0:vel*=1.32
	var d=dir.limit_length()*vel*dt
	var old=p.v
	var feet=p.jh
	if p.vy==0:feet=maxf(feet,.25)
	for offset in [Vector2(d.x,0),Vector2(0,d.y)]:
		var v=p.v+offset
		var f=p.f
		if stair(v) and v.y>1.:f=int(abs(v.x)<STAIR)
		if f and abs(v.x)<21.1 and v.y> -4.62 and p.jh>=.995:
			p.f=0
			f=0
			p.jh+=H
			feet+=H
			p.fall=true
		if walkable(v,f,false,feet):
			p.v=v
			p.f=f
	p.move=old.distance_squared_to(p.v)>.000001
	var base=ground(p.v,p.f)
	if p.jh>base+.001 or p.vy!=0:
		p.jh+=p.vy*dt-9.75*dt*dt
		p.vy-=19.5*dt
		if p.jh<=base and p.vy<0:
			if p.vy< -3.5 and not preview:
				p.land=.7 if p.fall else .235
				if p.fall:
					p.land=1.35
					p.fracture=1.35
					p.sprain=true
					p.hurt=true
					p.panic=1.
					p.move=false
					p.panel=-1
					if p.hits>=2:p.down=16.
					summon(p)
				notice("","bone_sprain" if p.fall else "land",p.v,p.f)
				if not p.g:noise(p.v,p.f,1.2)
			p.jh=base
			p.vy=0.
			p.fall=false
	else:p.jh=base
	if p.g:
		for i in RACKS.size():
			if barricades[i]==1 and RACKS[i].y==p.f and rack_rect(i).grow(.55).has_point(p.v+dir*.14):
				p.smash=2.3
				p.rack=i
				p.move=false
				return

func hit(p):
	var best=null
	var d0=1.64
	for b in actors.values():
		if not active(b) or b.safe>0 or abs(height_at(b.v,b.f)+b.jh-height_at(p.v,p.f)-p.jh)>.95:continue
		var dv=b.v-p.v
		if dv.length()>d0 or (dv.length()>.6 and Vector2.UP.rotated(-p.yaw).dot(dv.normalized())<.36):continue
		if p.f==b.f and visible(p.v,b.v,p.f,1.06):
			d0=dv.length()
			best=b
	if best!=null:grab(p,best)

func grab(p,b):
	if not ghost_active():return
	b.patch=0.
	if b.slots[2]>0:
		burn(b,p)
		return
	p.cd=2.3
	p.lock=1.1
	p.caught+=1
	p.move=false
	b.light=false
	b.vy=0.
	b.jh=ground(b.v,b.f)
	b.low=false
	b.hide=-1
	b.panel=-1
	b.move=false
	b.grabbed=1.0
	b.attacker=actors.find_key(p)
	b.struggle=0.
	notice("","grab_scare",b.v,b.f)

func injure(p):
	p.hits+=1
	p.hurt=true
	if p.hits>=3:
		p.out=true
		p.west=false
		p.cd=3.
		p.mist=1.62
		return_parts(p)
		notice(p.name+" 又回到了留堂室","strike",p.v,p.f)
	else:
		p.down=16.
		notice("" if solo else p.name+" 倒在"+where(p.v,p.f),"land",p.v,p.f)

func flash_camera(p,counter=false):
	if p.film<=0:return
	p.film-=1
	p.slots[1]=p.film
	if not counter:restore_torch(p)
	p.flash=.47
	p.motion=6
	p.reach=.48
	notice("","shutter_flash",p.v,p.f)
	var b=actors.get(p.attacker) if counter else ghost_actor()
	if counter:
		p.grabbed=0.
		p.safe=3.
		p.slot=0
		p.stowed=false
		p.light=p.has_lamp and p.battery>0
	if b==null or b.blink>0 or b.f!=p.f:return
	var diff=b.v-p.v
	if counter or (diff.length()<=10. and Vector2.UP.rotated(-p.yaw).dot(diff.normalized())>.69 and visible(p.v,b.v,p.f)):
		stun(b,3.8)
		withdraw()
		notice("","spot",b.v,b.f)
		if gate>=1. and p.v.distance_to(WEST)<3.5:
			reconciled=true
			notice("快门落下。照片上有两个人。","good",p.v,p.f)

func burn(p,b):
	if p.slots[2]<=0 or (directed() and not ghost_active()):return
	p.slots[2]-=1
	restore_torch(p)
	p.burn=.96
	p.safe=5.
	notice("","talisman_burn",p.v,p.f)
	if b==null or b.f!=p.f or b.v.distance_to(p.v)>9.:return
	if manifest>0:
		withdraw()
		return
	var dir=(b.v-p.v).normalized()
	if dir==Vector2.ZERO:dir=Vector2.UP.rotated(-p.yaw)
	var start_at=b.v
	stun(b,5.)
	b.v=start_at
	for j in 40:
		var to=b.v+dir*.1
		if not walkable(to,b.f):break
		b.v=to
	memory=0.
	path.clear()

func story_pick(p,look):
	var v=p.v
	if not p.f:
		if v.distance_to(SINK)<2.45 and not washed:return ["wash",0,"拧开水龙头，冲洗校牌"] if class_key else ["no",0,"生锈的龙头"]
		if chapter==1 and v.distance_to(FIRE)<2.55:return ["fire",0,"摸到下沿的暗销"] if washed else ["no",0,"没有把手的防火门"]
		if chapter==2 and absf(absf(v.x)-26.5)<1.83 and absf(v.y+6.)<2.:
			return ["stairs",0,"转动铜钥匙"] if card else ["no",0,"铁栅门挂了锁"]
		if v.distance_to(CONFESSION)<1.85 and look.dot((CONFESSION-v).normalized())>.63 and p.pitch<-.23 and v.y< -12.65:return ["read",12,"拼起检讨书"]
		if chapter>=2:
			if v.distance_to(MED)<2.24 and look.dot((MED-v).normalized())>.28:
				if not record:return ["read",13,"翻急诊记录"]
				if not tape:return ["tape",0,"按病历上的床号拨开暗袋"]
				return ["read",13,"重读病历"]
			if v.distance_to(HONOR)<2.5:return ["read",14,"校庆表彰栏"]
			if v.distance_to(RADIO)<2.36:
				if not tape:return ["no",0,"空着的磁带仓"]
				if repaired()<2:return ["no",0,"两路电都得通"]
				return ["radio",0,"插带，调频" if not inserted else "听磁带"]
	elif chapter==3:
		if v.distance_to(ART)<2.4:return ["read",15,"掀起画架上的白布"]
		if v.distance_to(SCORE)<2.4:return ["read",16,"谱架下的剪报"]
		if v.distance_to(PIANO)<2.45:
			if letter:return ["read",17,"重读举报信"]
			if not art or not score:return ["no",0,"谱架和画室各有半张谱"]
			return ["piano",0,"打开琴盖"]
	return []

func interaction(id):
	if not actors.has(id):return []
	var p=actors[id]
	if p.out:return ["assist",0,"门外接应"] if p.west else []
	if p.fracture>0 or p.patch>0 or p.blink>0 or p.down>0 or p.grabbed>0 or p.stun>0 or p.wind>0 or p.smash>0 or p.lock>0 or (p.g and start_gap>0):return []
	if p.hide>=0:return ["leave",p.hide,"离开"]
	if p.fall or p.vy!=0:return []
	if p.panel>=0:return []
	var v=p.v
	var look=Vector2.UP.rotated(-p.yaw)
	var picks=[]
	if not p.g:
		for j in actors:
			var a=actors[j]
			if not a.g and a.f==p.f and a.down>0 and a.v.distance_to(v)<2.15 and visible(v,a.v,p.f):
				return ["save",j,"扶起同学"]
		var story=story_pick(p,look)
		if not story.is_empty():return story
		if not p.f and v.distance_to(WEST)<2.75:
			if not power:return ["no",0,"链条纹丝不动"]
			if gate>=1.:return ["exit",0,"跨出西门"]
			return ["lift",0,"拉起卷帘门"]
		if not p.f and v.distance_to(EAST)<2.5:
			return ["east",0,"独自挤出去"] if repaired()==2 else ["no",0,"侧门没电"]
		if p.f and v.distance_to(MAIN)<2.5 and look.dot((MAIN-v).normalized())>.47:
			if power:return ["no",0,"已通电"]
			if not letter:return ["no",0,"少了主保险栓"]
			return ["master",7,"拉下总闸"] if swiped else ["swipe",7,"装入保险栓"]
		if not p.f and v.distance_to(DESK)<2.23 and not class_key:
			var facing=look.dot((DESK-v).normalized())
			if facing>.53 and p.pitch<.065:
				if drawer_open:return ["take",0,"拿钥匙"]
				if (p.pitch>-.36 and p.pitch<.06) or v.y>DESK.y:return ["book",0,"翻留堂簿"]
				return ["dial",0,"拨转铁盒"]
		if not p.f and v.distance_to(OFFICE)<2.25 and look.dot((OFFICE-v).normalized())>.42 and not card:
			if not listened or known[5]<0:return ["no",0,"封条上画着磁带和旗杆"]
			return ["card",0,"取卷宗、相机和铜钥匙"] if box_open else ["dial",1,"拨转铁盒"]
		for i in range(7):
			if chapter<2 or p.f!=panels[i][0] or v.distance_to(panels[i][1])>2.42 or boxes[i]!=0 or not tripped:continue
			if look.dot((panels[i][1]-v).normalized())<.62:continue
			return ["fix",i,"打开配电箱"]
		for i in caches.size():
			var c=caches[i]
			if c[0]!=p.f or loot[i]<=0:continue
			picks.append([c[1],"pick" if slides[i] else "drawer",i,ITEMS[loot[i]] if slides[i] else "拉开抽屉"])
		
	for i in lockers.size():
		var l=lockers[i]
		if p.f==l[0]:
			var kind={"screen":"屏风","stall":"隔间","locker":"铁柜","table":"桌底"}[l[2]]
			picks.append([l[1],"look",i,("搜查" if p.g else ("钻入" if l[2]=="table" else "躲入"))+kind])
	for i in RACKS.size():
		if p.f!=RACKS[i].y:continue
		if not p.g and barricades[i]==0:picks.append([rack_rect(i).get_center(),"push",i,"推倒封路"])
		if p.g and barricades[i]==1:
			var r=rack_rect(i)
			picks.append([v.clamp(r.position,r.end),"smash",i,"劈碎课桌"])
	for i in doors.size():
		if p.f!=doors[i][0]:continue
		var word="关门" if opened[i] else "开门"
		if i<2 and not unlocked:word="拧钥匙" if class_key else "已上锁"
		picks.append([doors[i][1].get_center(),"door",i,word])
		picks.append([hinge(i).lerp(leaf_end(i,angles[i]),.83),"door",i,word])
	var score=9.
	var pick=[]
	for q in picks:
		var dv=q[0]-v
		var d=dv.length()
		var dot=look.dot(dv.normalized())
		if d>2.1 or (dot<.56 and not (q[1]=="door" and p.run)):continue
		if q[1]!="door" and not visible(v,q[0],p.f,2.45):continue
		var value=d+.93*(1.-dot)
		if value<score:
			score=value
			pick=q.slice(1)
	return pick

func voltage(i,mask=-1):
	var v=0
	if mask<0:mask=switches[i]
	for k in 3:
		if mask&(1<<k):v+=volts[i][k]
	return v

func helper(i):
	var count=0
	for a in actors.values():
		if a.panel==i and active(a):count+=1
	if count<2:return -1
	for mask in range(1,8):
		if voltage(i,mask)==220:
			for j in 3:
				if mask&(1<<j):return j
	return -1

func panel_action(p,what):
	var i=p.panel
	if what in ["use","close"]:
		p.panel=-1
	elif i>=9 and what=="confirm":
		p.panel=-1
	elif i==10 and not tuned and what.begins_with("tune") and what.substr(4).is_valid_int():
		frequency=clampi(int(what.substr(4)),880,1080)
		if frequency==994 and not tuned:
			tuned=true
			listener=actors.find_key(p)
			tune_time=0.
			broadcast=15.6
			notice("","radio_voice_994",RADIO)
	elif i==11 and what in ["key1","key2","key3","key4","key5","key6","key7","key8"]:
		var n=int(what[-1])
		p.last_key=n
		p.reach=.26
		notice("","piano_note_"+str(n),PIANO,1)
		if n==motif[p.keys_played]:p.keys_played+=1
		else:
			p.keys_played=0
			noise(PIANO,1)
			notice("","locked",PIANO,1)
		if p.keys_played==4:
			letter=true
			if directed() and chapter==3 and not power:
				glimpse(Vision.PIANO,Vector2(2.75,-7.93),1,1.,"window_gaze")
			for a in actors.values():
				if a.panel==11:a.panel=17
			notice("","drawer_slide",PIANO,1)
			notice("","ghost_hum_tail",p.v-Vector2.UP.rotated(-p.yaw)*1.45,1)
	elif i in [7,8] and what in ["up0","up1","up2","dn0","dn1","dn2"]:
		var n=(i-7)*3
		var j=n+int(what[-1])
		wheels[j]=posmod(wheels[j]+(1 if what.begins_with("up") else -1),10)
		notice("","dial_tick",p.v,p.f)
		revision+=1
		if wheels.slice(n,n+3)==codes.slice(n,n+3):
			if i==7:drawer_open=true
			else:box_open=true
			notice("","drawer_slide" if i==7 else "open",p.v,p.f)
			for a in actors.values():
				if a.panel==i:a.panel=-1
	elif i in range(7) and boxes[i]==0 and stock[i]>0:
		if what in ["flip0","flip1","flip2"]:
			switches[i]^=1<<int(what[-1])
			notice("","lever",p.v,p.f)
			p.target_switch=int(what[-1])
			p.motion=5
			p.reach=.42
		elif what=="confirm":
			p.motion=5
			p.target_switch=3
			p.reach=.45
			if voltage(i)!=220:
				notice("","pop",panels[i][1],p.f)
				noise(p.v,p.f,7.)
				return
			boxes[i]=6.
			p.got+=1
			notice(ROOMS[i]+" 来电了","breaker",p.v,p.f)
			for a in actors.values():
				if a.panel==i:a.panel=-1
			if repaired()==2:notice("两只电表的针都稳了。","wire",RADIO)

func door_action(p,i,slam):
	if i<2 and not unlocked:
		if not class_key or p.g:
			notice("","locked",p.v,p.f)
			return
		unlocked=true
	opened[i]=not opened[i]
	speeds[i]=480. if slam else 240.
	if not opened[i]:p.closings+=1
	if slam:
		noise(p.v,p.f)
		p.land=.22
		var c=doors[i][1].get_center()
		for a in actors.values():
			if not ghost_active() or not a.g or a.f!=p.f or a.v.distance_to(c)>1.65:continue
			for deg in range(0,96,5):
				var q=Geometry2D.get_closest_point_to_segment(a.v,hinge(i),leaf_end(i,deg))
				if q.distance_to(a.v)<.64:
					stun(a,2.2)
					break
	notice("","door_slam_stun" if slam else ("open" if opened[i] else "shut"),p.v,p.f)

func action(id,what):
	if not actors.has(id) or result!="":return
	var p=actors[id]
	if p.fracture>0 or p.patch>0 or p.blink>0 or (p.g and (watch>0 or lure>0)):return
	if p.grabbed>0:
		if what=="counter":flash_camera(p,true)
		return
	if p.down>0 and what=="jump":
		p.struggle=minf(1.,p.struggle+.102)
		p.reach=.19
		return
	if p.panel>=0:
		panel_action(p,what)
		return
	if p.mist>0 or p.stun>0 or p.wind>0 or p.smash>0 or p.lock>0:return

	if what=="call" and roll_target and roll_target!=id and not p.g and not p.out and p.down<=0.:
		rollcall_tick(0.)
		if roll_target:
			p.call=5.
			resolve_rollcall(id)
			return
	if what=="call" and not p.g and not p.out and p.call<=0.:
		p.call=5.
		var danger=p.down>0 or p.hurt
		for a in actors.values():
			if a.g and ghost_active() and a.f==p.f and a.v.distance_to(p.v)<10:danger=true
		notice("","wait" if danger else "here",p.v,p.f)
		noise(p.v,p.f,1.5)
		return
	if p.out or p.down>0 or (p.g and start_gap>0.):return
	if p.g:
		if what=="attack" and p.cd<=0:windup(p);return
		if what=="ring":haunt(p,quarry(p));return
		if what=="fake":blink(p,quarry(p));return
	elif p.hide<0:
		if what=="reload":
			if p.cells>0 and p.has_lamp and p.battery<.999:
				p.battery=1.
				p.cells-=1
				p.slot=0
				p.stowed=false
				p.light=true
				notice("","lever",p.v,p.f)
			return
		if what=="lamp":
			if not p.has_lamp:return
			if p.slot>0 and p.slots[p.slot]>0:
				p.slot=0
				p.stowed=false
				p.light=p.battery>.008
			else:
				p.slot=0
				p.stowed=false
				p.light=not p.light and p.battery>.008
			notice("","click",p.v,p.f)
			return
		if what in ["one","two","three","four","torch"]:
			var n=["torch","one","two","three","four"].find(what)
			if n==0 or p.slot==n:
				p.slot=0
				if p.stowed:
					p.light=p.has_lamp and p.battery>.008
					p.stowed=false
				notice("","click",p.v,p.f)
			elif p.slots[n]>0:
				if p.slot==0:p.stowed=p.light
				p.slot=n
				p.light=false
				notice("","click",p.v,p.f)
			else:
				notice("","click",p.v,p.f)
			return
		if what=="item":use_item(p);return
		if what=="jump":jump(p);return
		if what=="flash":flash_camera(p);return
	if what not in ["use","slam"]:return
	var target=interaction(id)
	if target.is_empty():return
	var i=target[1]
	p.reach=.46
	p.motion=1 if target[0] in ["pick","take","card","drawer","door","push","fix"] else 0
	if target[0]=="door" and i<2 and not unlocked and class_key:p.motion=2
	match target[0]:
		"door":door_action(p,i,not p.g and (what=="slam" or p.run))
		"book":
			read_book=true
			known[2]=45-codes[2]
			revision+=1
			p.panel=9
			notice("","click",p.v,p.f)
		"dial":p.panel=7+i
		"take":
			class_key=true
			for a in actors.values():
				if not a.g:
					a.has_lamp=true
					a.battery=1.
			notice("钥匙下压着一块校牌，泥把名字糊住了。","click",p.v,p.f)
		"wash":
			washed=true
			water=7.
			var side=-1. if p.v.x>25. else 1.
			mirror_at=p.v+Vector2(.8*side,sqrt(3.5*3.5-.64))
			notice("","faucet_blood",SINK)
		"fire":advance(2)
		"stairs":advance(3)
		"read":
			p.panel=i
			match i:
				12:confession=true
				13:
					if not record:
						for a in actors.values():
							if not a.g:a.slots[4]+=1
					record=true
				14:known[5]=year
				15:art=true
				16:score=true
			revision+=1
			notice("","click",p.v,p.f)
		"tape":
			tape=true
			notice("磁带上没写名字。背面刻着 99.4。","drawer_slide",p.v,p.f)
		"radio":
			inserted=true
			p.panel=10
			if listened:
				tune_time=0.
				broadcast=15.6
				notice("","radio_voice_994",RADIO)
		"piano":
			p.panel=11
			p.keys_played=0
		"card":
			card=true
			p.panel=18
			for a in actors.values():
				if not a.g:
					a.film=3
					a.slots[1]=3
					if not a.light:a.slot=1
			notice("","good",p.v,p.f)
		"fix":
			p.panel=i
			notice("","open",p.v,p.f)
		"swipe":
			swiped=true
			p.motion=3
			notice("","wire",MAIN,1)
		"master":
			p.motion=4
			power=true
			if directed():emerge(p,true)
			main=1.
			notice("","breaker",MAIN,1)
			notice("","bell",MAIN,1)
			noise(MAIN,1,6.)
		"drawer":
			slides[i]=true
			revision+=1
			notice("","drawer_slide",p.v,p.f)
		"push":
			barricades[i]=1
			revision+=1
			noise(p.v,p.f)
			notice("","barricade_drop",rack_rect(i).get_center(),p.f)
			for a in actors.values():
				if a.f==p.f and rack_rect(i).grow(.29).has_point(a.v):
					a.v.x=RACKS[i].x+(.82 if a.v.x>RACKS[i].x else -.82)
		"smash":
			p.smash=2.3
			p.move=false
			p.rack=i
		"east","exit":leave_school(p,target[0]=="exit")
		"pick":
			var k=loot[i]
			if k==5:p.cells+=1
			else:
				p.slots[k]+=1
				if not p.light:p.slot=k
			loot[i]=0
			revision+=1
			notice("收好了"+ITEMS[k]+"。","click",p.v,p.f)
		"look":
			for a in actors.values():
				if a.hide!=i:continue
				if p.g and p.cd<=0 and a.safe<=0.:windup(p,i)
				else:notice("","locked",p.v,p.f)
				return
			if not p.g:
				p.hide=i
				p.stowed=false
				p.light=false
			notice("","locker_in",p.v,p.f)
		"leave":
			p.hide=-1
			p.hiding=0.
			notice("","locker_out",p.v,p.f)
		"no":notice("","locked",p.v,p.f)

func use_item(p):
	if p.slot==0 or p.slots[p.slot]<=0:return
	match p.slot:
		1:flash_camera(p)
		2:burn(p,ghost_actor())
		3:
			var v=p.v
			for j in 16:
				var q=v+Vector2.UP.rotated(-p.yaw)*.31
				if not walkable(q,p.f) or stair(q):break
				v=q
			var b=ghost_actor()
			if b==null or Vector3(v.x,p.f*4.,v.y).distance_to(Vector3(b.v.x,b.f*4.,b.v.y))>22.:
				notice("她离得太远了。","click",p.v,p.f)
				return
			p.slots[3]-=1
			restore_torch(p)
			if manifest>0:
				notice("","music_box_lullaby",v,p.f)
				withdraw()
				return
			lure_pos=Vector3(v.x,p.f,v.y)
			lure_id=actors.find_key(p)
			alarms=[Vector4(v.x,v.y,p.f,7.)]
			lure=12.
			watch=0.
			brain=0.
			b.wind=0.
			b.cd=0.
			b.blink=0.
			b.chase=true
			path.clear()
			revision+=1
			notice("","music_box_lullaby",v,p.f)
		4:
			if not p.hurt and not p.sprain and p.panic<.05:return
			p.patch=2.2
			p.move=false
			notice("","wire",p.v,p.f)

func detected(p):
	return active(p) and not (p.low and not p.move) and (p.move or p.panic>.58) or (p.hide>=0 and not p.hold and p.panic>.39)

func think(dt):
	if not directed() or not ghost_active():return
	var b=actors[BOT]
	var h=quarry(b)
	if watch>0 or lure>0 or b.blink>0 or h==null or b.stun>0 or b.lock>0 or b.wind>0 or b.smash>0 or b.swing>0:
		b.move=false
		return
	var d=b.v.distance_to(h.v)
	var sees=h.f==b.f and h.hide<0 and d<(21. if h.light else (6. if h.low else 13.)) and visible(b.v,h.v,b.f,.98 if h.low else 1.52)
	var hears=h.f==b.f and h.hide<0 and broadcast<=0. and d<(17 if h.move and h.run else (6 if h.move and not h.low else (4 if h.hurt else 0)))
	memory=maxf(0.,memory-dt)
	if sees or hears or (sense>0 and detected(h)) or (reveal>0 and actors.get(exposed)==h):
		goal=h.v
		goal_f=h.f
		memory=5.
	b.chase=memory>0 or power
	if b.fake<=0 and not stair(h.v):haunt(b,h)
	if b.bell<=0 and h.hide<0 and not stair(h.v) and (power or (memory>0 and d>5.5)):
		blink(b,h)
		if b.blink>0:return
	if h.hide>=0 and d<3.3 and h.f==b.f and not h.hold and h.safe<=0:
		search+=dt
		if search>.99:windup(b,h.hide);search=0.;return
	else:search=0.
	if sees and d<1.64 and b.cd<=0:
		b.yaw=atan2(b.v.x-h.v.x,b.v.y-h.v.y)
		windup(b)
		return
	var dest=goal
	var floor_no=goal_f
	if memory<=0. and manifest>0:
		b.move=false
		return
	if memory<=0.:
		var patrol=[[-14,-7,0],[22,-7,0],[25,-18,0],[1,-7,0]]
		if chapter>=2:patrol.append_array([[19,7,0],[0,18,0],[-14,14,0],[-25,5,0]])
		if chapter>=3:patrol.append_array([[-14,-7,1],[0,-15,1],[14,-19,1]])
		var wp=patrol[wander%patrol.size()]
		if b.v.distance_to(Vector2(wp[0],wp[1]))<1. and b.f==wp[2]:
			wander+=1
			wp=patrol[wander%patrol.size()]
		dest=Vector2(wp[0],wp[1])
		floor_no=wp[2]
	navigate(b,dest,floor_no,dt)

func navigate(b,dest,floor_no,dt):
	brain-=dt
	if (brain<=0 or path.is_empty()) and not stair(b.v):
		brain=.24
		if stair(dest):dest=Vector2(sign(dest.x)*(23 if floor_no else 26.5),-7)
		path=route(b.v,b.f,dest,floor_no)
		while not path.is_empty() and path[0].distance_to(b.v)<.29:path.remove_at(0)
	if path.is_empty():b.move=false;return
	var dir=(path[0]-b.v).normalized()
	for j in range(doors.size()):
		if (j>=2 or unlocked) and not opened[j] and b.f==doors[j][0] and b.v.distance_to(doors[j][1].get_center())<2.24:
			opened[j]=true
			speeds[j]=240.
			b.cd=.41
			notice("","open",b.v,b.f)
	if b.cd<.27:
		move_actor(b,dir,atan2(-dir.x,-dir.y),0,dt)
		if not b.move:brain=0.
	if path.size()>0 and path[0].distance_to(b.v)<.118:path.remove_at(0)

func extras():return [loot,marks,alarms,revision,codes,known,wheels,slides,volts,barricades,motif,seat,year,confession,seen_rooms,glass_mask]
func apply_extras(a):
	loot=a[0]
	marks=a[1]
	alarms=a[2]
	revision=a[3]
	codes=a[4]
	known=a[5]
	wheels=a[6]
	slides=a[7]
	volts=a[8]
	barricades=a[9]
	motif=a[10]
	seat=a[11]
	year=a[12]
	confession=a[13]
	seen_rooms=a[14]
	glass_mask=a[15]
func pack(): return [actors,extras(),compact(),result,final_score]
func unpack(s):
	actors=s[0]
	apply_extras(s[1])
	apply_compact(s[2])
	result=s[3]
	final_score=s[4]
const FLAGS=["sprain","chase","g","move","run","low","light","out","hold","hurt","west","assist","fall","has_lamp","stowed"]
const FIELDS=["cells","fracture","patch","burn","blink","last_key","keys_played","f","hits","hide","down","safe","stamina","cd","battery","panic","breath","gasp","bell","fake","call","slot","jh","vy","land","boost","pitch","panel","reach","wind","swing","stun","smash","lock","rescue","grabbed","struggle","film","flash","mist","motion","target_switch"]
# Keep snapshots below ENet's 1392-byte datagram even for six students and a bot.
# Peer IDs stay 32-bit integers. Preserve world positions and yaw at float32 precision.
var row_size=28+FIELDS.size()*2
func compact(include_events=true):
	var rows=PackedByteArray()
	rows.resize(actors.size()*row_size)
	var offset=0
	for id in actors:
		var p=actors[id]
		var bits=0
		for n in range(FLAGS.size()):bits|=int(p[FLAGS[n]])<<n
		rows.encode_s32(offset,id)
		rows.encode_s32(offset+4,p.attacker)
		rows.encode_float(offset+8,p.v.x)
		rows.encode_float(offset+12,p.v.y)
		rows.encode_float(offset+16,p.yaw)
		rows.encode_u16(offset+20,bits)
		for j in 5:rows[offset+22+j]=p.slots[j]
		rows[offset+27]=clampi(roundi(p.stalk*50.),0,255)
		for i in FIELDS.size():rows.encode_half(offset+28+i*2,float(p[FIELDS[i]]))
		offset+=row_size
	var data=PackedFloat32Array()
	var toggles=0
	var flag_index=0
	for field in SYS_FIELDS:
		var x=get(field)
		if typeof(x)==TYPE_BOOL:
			toggles|=int(x)<<flag_index
			flag_index+=1
		else:data.append(float(x))
	for x in boxes:data.append(x)
	var bits=0
	for i in range(opened.size()):bits|=int(opened[i])<<i
	return [rows,data,PackedByteArray(stock),bits,dark_loc,noise_loc,notes if include_events else null,roll_target,roll_time,roll_echo,roll_pos,answered_by,PackedByteArray(switches),PackedFloat32Array(angles),phantom_pos,exposed,spook_id,lure_pos,toggles]
func apply_compact(s):
	var rows=s[0]
	var present={}
	for offset in range(0,rows.size(),row_size):
		var id=rows.decode_s32(offset)
		if not actors.has(id):continue
		present[id]=true
		var p=actors[id]
		p.attacker=rows.decode_s32(offset+4)
		p.v=Vector2(rows.decode_float(offset+8),rows.decode_float(offset+12))
		p.yaw=rows.decode_float(offset+16)
		var bits=rows.decode_u16(offset+20)
		for i in FLAGS.size():p[FLAGS[i]]=bool(bits&(1<<i))
		p.slots=Array(rows.slice(offset+22,offset+27))
		p.stalk=rows[offset+27]*.02
		for i in FIELDS.size():
			var key=FIELDS[i]
			var value=rows.decode_half(offset+28+i*2)
			p[key]=int(value) if key in ["last_key","keys_played","cells","f","hits","hide","panel","slot","parts","film","motion","target_switch"] else value
	for id in actors.keys():
		if not present.has(id):actors.erase(id)
	var ix=0
	var flag_index=0
	for key in SYS_FIELDS:
		if typeof(get(key))==TYPE_BOOL:
			set(key,bool(s[18]&(1<<flag_index)))
			flag_index+=1
		else:
			var val=s[1][ix]
			if typeof(get(key))==TYPE_INT:set(key,int(val))
			else:set(key,val)
			ix+=1
	boxes=Array(s[1].slice(ix))
	stock=Array(s[2])
	for j in range(opened.size()):opened[j]=bool(s[3]&(1<<j))
	dark_loc=s[4]
	noise_loc=s[5]
	if s[6]!=null:notes=s[6]
	roll_target=s[7]
	roll_time=s[8]
	roll_echo=s[9]
	roll_pos=s[10]
	answered_by=s[11]
	switches=Array(s[12])
	angles=Array(s[13])
	phantom_pos=s[14]
	exposed=s[15]
	spook_id=s[16]
	lure_pos=s[17]
