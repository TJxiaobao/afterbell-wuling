extends SceneTree
const S=preload("res://rules.gd")
var s=S.new()
var bad=0
var checks=0
var names={1:"小雨",2:"班长",3:"夜班"}
func test(ok,n):
	checks+=1
	if not ok:
		bad+=1
		print("FAIL ",n)
func tick(n,id=1,keys=0):
	for i in n:
		var a=s.actors[id]
		s.step(1./60.,{id:[Vector2.ZERO,a.yaw,keys,a.pitch]})

func aim(p,v):
	p.yaw=atan2(p.v.x-v.x,p.v.y-v.y)

func follow(p,to,f):
	var list=s.route(p.v,p.f,to,f)
	test(list.size()>0,"empty path "+str(to))
	for point in list:
		for n in 420:
			if p.v.distance_to(point)<.064:break
			var dir=(point-p.v).normalized()
			for j in s.doors.size():
				if s.doors[j][0]!=p.f or s.opened[j] or not s.unlocked:continue
				var center=s.doors[j][1].get_center()
				if p.v.distance_to(center)<1.95 and dir.dot((center-p.v).normalized())>.23:
					s.door_action(p,j,false)
					tick(27)
			aim(p,point)
			s.move_actor(p,dir,p.yaw,0,1./60)
		if p.v.distance_to(point)>.156:
			test(false,"stuck %s floor %d for point %s, dest %s"%[p.v,p.f,point,to])
			return false
	test(f==p.f,"wrong level")
	return true

func solve(i):
	var ok=false
	for m in range(1,8):
		if s.voltage(i,m)!=220:continue
		ok=true
		for k in 3:
			if m&(1<<k):s.action(1,"flip"+str(k))
		break
	test(ok,"no 220V combination")
	s.action(1,"confirm")

func use_at(p,pos,at,f,panel=-2):
	if not follow(p,pos,f):return false
	aim(p,at)
	p.pitch=-.14
	var cmd=s.interaction(1)
	s.action(1,"use")
	if panel!=-2:test(p.panel==panel,"interaction %s %s -> %d, got %d"%[pos,cmd,panel,p.panel])
	return true

func dial(p,expected,n):
	s.action(1,"use")
	test(p.panel==7+n,"open wheel")
	for i in 3:
		for j in expected[i]:s.action(1,"up"+str(i))
	test(p.panel<0,"logic dial "+str(expected))

func campaign(mode):
	s.start({1:"走读生"} if mode==0 else names,mode==0,mode==1)
	if mode==2 and s.actors[1].g:
		var id=s.actors.find_key(s.quarry(s.actors[1]))
		var ghost=s.actors[1]
		s.actors[1]=s.actors[id]
		s.actors[id]=ghost
	var p=s.actors[1]
	p.v=Vector2(-14,-12.41)
	p.yaw=PI
	p.pitch=-.21
	test(not s.walkable(Vector2(0,-4.2),0) and not s.walkable(Vector2(-26.5,-5),0),"chapter one sealed")
	s.action(1,"use")
	test(p.panel==9 and s.known[2]>0,"attendance")
	s.action(1,"close")
	for i in 2:
		var target=S.CLUES[i]
		var d=Vector2(target.x,target.z)
		aim(p,d)
		p.pitch=atan2(target.y-1.61,p.v.distance_to(d))
		s.scan_clues(p)
	test(s.known[0]==s.seat and s.known[1]==s.codes[1]*5,"blackboard and clock")
	p.pitch=-.73
	aim(p,S.DESK)
	dial(p,[2*s.known[0],int(s.known[1]/5.),45-s.known[2]],0)
	s.action(1,"use")
	test(s.drawer_open and s.class_key and p.has_lamp,"key")
	if not use_at(p,Vector2(-9.5,-10.5),Vector2(-9.35,-9),0):return
	tick(28)
	test(s.unlocked and s.angles[1]==95. and not s.tripped,"open door")
	for j in 40:s.step(1./60.,{1:[Vector2.UP,PI,0,0.]})
	test(s.tripped and s.ghost_active()==(mode==2) and p.light,"trip on crossing")
	if mode!=2:
		p.yaw=-PI/2
		tick(1)
		test(s.vision==S.Vision.CROSSING and s.start_gap>0,"corridor glimpse")
		tick(66)
	if not use_at(p,Vector2(25,-19.5),S.SINK,0):return
	test(s.washed and s.water>0,"mirror")
	tick(110)
	if mode!=2:test(s.vision==S.Vision.MIRROR and not s.ghost_active(),"mirror without pursuit")
	if not use_at(p,Vector2(19.5,-6.5),S.FIRE,0):return
	test(s.chapter==2 and not s.walkable(Vector2(-26.5,-5),0),"south open, stairs sealed")
	if not use_at(p,Vector2(-11,16),S.MED,0,13):return
	s.action(1,"close")
	s.action(1,"use")
	test(s.record and s.tape and p.slots[4]>0,"clinic")
	for i in [4,5]:
		var loc=s.panels[i][1]
		if not use_at(p,loc+Vector2.UP*1.52,loc,0,i):return
		s.action(1,"confirm")
		test(s.boxes[i]==0 and s.noise_time>0,"bad circuit")
		solve(i)
		test(p.panel<0 and s.boxes[i]==6.,"repair")
	if not use_at(p,Vector2(0,14.25),S.RADIO,0,10):return
	s.action(1,"tune993")
	test(not s.tuned,"reject adjacent channel")
	s.action(1,"tune994")
	test(s.frequency==994 and s.tuned and not s.listened,"tuner")
	s.action(1,"close")
	tick(935)
	test(not s.listened and s.ghost_active()==(mode==2),"wait for last syllable")
	tick(1)
	test(s.listened and s.ghost_active(),"tape finished")
	if mode!=2:
		test(s.manifest==20. and s.ghost_actor().v.distance_to(p.v)>10.,"far manifestation")
		if not use_at(p,Vector2(-3.,13.65),Vector2(-3.1,12.45),0):return
		tick(240,1,8)
		test(p.hide>=0 and not s.ghost_active(),"radio desk")
		s.action(1,"use")
	if not use_at(p,Vector2(0,-2.5),S.HONOR,0,14):return
	s.action(1,"close")
	if not follow(p,Vector2(14,16),0):return
	aim(p,S.OFFICE)
	var year=s.known[5]-1
	dial(p,[1,int(year/10.)%10,year%10],1)
	s.action(1,"use")
	test(s.card and p.film==3 and p.slots[1]==3 and p.panel==18,"archive")
	s.action(1,"close")
	if not use_at(p,Vector2(-26.5,-7),Vector2(-26.5,-6),0):return
	test(s.chapter==3 and s.rail,"third chapter")
	if not use_at(p,Vector2(-17,-11),S.ART,1,15):return
	s.action(1,"close")
	if not use_at(p,Vector2(-3,-16),S.SCORE,1,16):return
	s.action(1,"close")
	if not use_at(p,Vector2(3,-16),S.PIANO,1,11):return
	s.action(1,"key7")
	test(p.keys_played==0 and not s.letter,"wrong key")
	for n in s.motif:s.action(1,"key"+str(n))
	test(s.letter and p.panel==17,"hidden drawer")
	if mode!=2:
		test(s.vision==S.Vision.PIANO and not s.ghost_active(),"music room")
		tick(60)
		test(s.vision==S.Vision.NONE and p.panel==17,"letter after window")
	s.action(1,"close")
	if not use_at(p,Vector2(14,-20),S.MAIN,1):return
	test(s.swiped and not s.power and s.ghost_active()==(mode==2),"insert")
	s.action(1,"use")
	test(s.power and s.ghost_active(),"master")
	if not follow(p,Vector2(-27,5.5),0):return
	tick(200,1,4)
	test(s.gate>=.99 and s.latch>0.,"west gate")
	if mode==0:
		var g=s.ghost_actor()
		g.v=Vector2(-22,5.5)
		g.f=0
		aim(p,g.v)
		s.action(1,"item")
		test(s.reconciled,"last photo")
	elif mode==1:
		for a in s.actors.values():
			if not a.g:
				a.f=0
				a.v=p.v
	else:
		for a in s.actors.values():
			if not a.g and a!=p:a.down=4.
	s.action(1,"use")
	if mode==1:
		s.action(2,"use")
		s.action(3,"use")
	test(s.result==(s.BAD_END if mode==2 else s.TRUE_END),"ending "+str(mode)+" "+s.result)
	print("campaign ",mode," / ",s.result)

func team():
	s.start(names,false,false,3)
	for j in names:s.actors[j]=s.create_actor(names[j],Vector2(-10+j*2.,-7),j==3)
	s.start_gap=0.
	s.tripped=true
	s.unlocked=true
	s.rail=true

func fall_test(heavy):
	team()
	var p=s.actors[1]
	p.v=Vector2(8,-7.48)
	p.f=1
	if heavy:p.hits=2
	s.action(1,"jump")
	for j in 92:
		s.move_actor(p,Vector2.DOWN if j<46 else Vector2.ZERO,0.,1,1./60.)
		if p.fracture>0:break
	test(p.f==0 and p.fracture==1.35 and p.sprain and p.hurt and s.actors[3].blink>0,"4m fall "+str(p.v))
	if heavy:
		test(p.down>0,"heavy fall")
		return
	var start=p.v
	for j in 80:s.step(1./60.,{1:[Vector2.DOWN,0.,0,0.]})
	test(p.v==start and p.fracture>0,"forced stagger")
	tick(2)
	s.action(1,"jump")
	test(p.vy==0.,"no jump")
	s.move_actor(p,Vector2.RIGHT,0.,0,.1)
	test(abs(p.v.distance_to(start)-.217)<.001,"38% limp")
	p.slots[4]=1
	s.action(1,"four")
	s.action(1,"item")
	tick(131)
	test(p.sprain and p.patch>0.,"bandaging")
	tick(2)
	s.action(1,"jump")
	test(p.vy>0 and not p.sprain and not p.hurt and p.slots[4]==0,"cured")

func haunt_test():
	team()
	var p=s.actors[1]
	var g=s.actors[3]
	p.v=Vector2(-15,-7)
	p.yaw=-PI/2
	p.dir=Vector2.RIGHT
	g.v=Vector2(-19,-7)
	s.action(3,"fake")
	var at=Vector2(s.dark_loc.x,s.dark_loc.z)
	test(g.blink==.8 and g.bell==14. and s.blackout==.18 and at.x-p.v.x>=6.5 and at.x-p.v.x<=8.5 and s.walkable(at,0),"blink warning")
	tick(47)
	test(g.v!=at,"no early arrival")
	tick(2)
	test(g.v.distance_to(at)<.1,"blink arrival "+str(g.v))
	s.action(3,"ring")
	test(s.phantom>0. and s.sense>0. and g.fake==22.,"phantom placed")
	p.light=true
	aim(p,Vector2(s.phantom_pos.x,s.phantom_pos.z))
	s.hazard(1,p)
	test(s.exposed==1 and s.reveal==5. and p.panic==1. and s.scare>0,"phantom trigger")
	p.v=Vector2(-2,-7.45)
	s.hazard(1,p)
	test(s.glass_mask==1 and g.blink==.8,"glass bypasses cooldown")

func has_note(cue):
	for note in s.notes:
		if note[2]==cue:return true
	return false

func fresh(chapter,coop):
	s.start(names if coop else {1:"甲"},not coop,coop,chapter)
	return s.actors[1]

func radio_hunt(coop):
	var p=fresh(2,coop)
	p.v=Vector2(0,14.)
	s.tape=true
	s.boxes[4]=6.
	s.boxes[5]=6.
	s.action(1,"use")
	s.action(1,"tune994")
	tick(936)
	test(s.manifest==20. and p.panel==-1 and has_note("radio_burst"),"radio trigger")
	return p

func scripted(coop):
	var p=fresh(1,coop)
	var b=s.actors[S.BOT]
	var origin=b.v
	s.unlocked=true
	s.class_key=true
	p.v=Vector2(-9.35,-7.1)
	tick(1)
	test(s.tripped and not s.ghost_active() and s.ghost_actor()==null and s.start_gap>0,"dormant")
	p.yaw=-PI/2
	p.light=false
	tick(1)
	test(s.phantom==0,"no beam")
	p.light=true
	tick(1)
	var loc=s.phantom_pos
	test(s.vision==S.Vision.CROSSING and s.phantom==1.1 and loc.x-p.v.x>=16. and loc.x-p.v.x<=18.,"first glance")
	tick(65)
	test(s.phantom_pos.z-loc.z>2.7 and s.phantom>0 and s.reveal==0,"horizontal drift")
	tick(5)
	test(s.phantom==0 and not s.ghost_active() and s.scare==0,"no repeated glance")
	p.v=Vector2(-1.76,-7.45)
	tick(12)
	test(s.glass_mask==1 and s.angles[2]>0 and s.angles[2]<30. and not s.opened[2],"door motion")
	tick(16)
	test(s.angles[2]==0. and has_note("shut") and has_note("chalk"),"impact and chalk")
	s.door_action(p,2,false)
	tick(30)
	test(s.angles[2]==95.,"one shot door")
	p.v=Vector2(25,-19.5)
	p.yaw=0.
	s.action(1,"use")
	tick(107)
	test(not s.mirror_dark() and s.vision==S.Vision.NONE,"wait for writing")
	tick(1)
	loc=s.phantom_pos
	test(s.mirror_dark() and s.phantom==.75 and is_equal_approx(Vector2(loc.x,loc.z).distance_to(p.v),3.5),"mirror distance")
	tick(20)
	test(s.mirror_dark(),"light off")
	tick(2)
	test(not s.mirror_dark() and s.vision==S.Vision.MIRROR,"light restored")
	tick(23)
	test(s.phantom==0 and s.vision==S.Vision.NONE,"mirror ends")
	p.v=origin
	s.summon(p)
	s.blink(b,p,true)
	s.haunt(b,p)
	s.grab(b,p)
	s.windup(b)
	s.think(.5)
	tick(3600)
	test(b.v==origin and not b.move and not b.chase and b.caught==0 and b.blink==0 and p.hits==0 and p.panic==0 and not s.result,"entire first chapter safe")
	p=fresh(2,coop)
	s.systems(3.1)
	p.v=Vector2(-3.,6.7)
	aim(p,Vector2(-14.,8.48))
	tick(1)
	test(s.vision==S.Vision.WINDOW and s.phantom==.5 and has_note("window_weep"),"window figure")
	tick(30)
	test(s.vision==S.Vision.NONE and s.reveal==0 and s.scare==0 and not s.ghost_active(),"no attack on glimpse")
	p.v=Vector2(11.2,6.69)
	tick(2)
	test(not s.ghost_active() and has_note("glass_echo") and s.glass_chain>0,"one shard")
	p.v=Vector2(-8.3,7.16)
	tick(1)
	test(s.manifest==20. and s.ghost_active(),"two distinct shards")
	s.advance(3)
	test(not s.ghost_active() and s.manifest==0,"chapter boundary")
	p=fresh(2,coop)
	p.v=Vector2(-2.,-7.45)
	tick(603)
	p.v=Vector2(-8.3,7.16)
	tick(1)
	test(not s.ghost_active(),"unrelated shards")
	print("GLIMPSES CHECKED ",coop)

func retreats(coop):
	var p=radio_hunt(coop)
	var b=s.actors[S.BOT]
	p.v=Vector2(-3.,13.65)
	aim(p,Vector2(-3.1,12.45))
	s.action(1,"use")
	tick(60,1,8)
	tick(1)
	tick(239,1,8)
	test(s.ghost_active() and p.hold and not p.light,"continuous breath required")
	tick(1,1,8)
	test(not s.ghost_active() and b.mist>0 and s.rest==75. and has_note("long_sigh"),"breath at four")
	s.action(1,"use")
	p.v=Vector2(11.2,6.69)
	tick(1)
	p.v=Vector2(-8.3,7.16)
	tick(4498)
	test(s.rest>0 and not s.ghost_active(),"75 second rest")
	tick(2)
	p.v=Vector2(0.,14.)
	s.action(1,"use")
	tick(940)
	test(s.rest<=0 and not s.ghost_active(),"replay does not restart hunt")
	for item in [1,2,3,4,5]:
		p=radio_hunt(coop)
		b=s.actors[S.BOT]
		p.v=Vector2(1.,7.)
		p.film=3
		p.slots=[0,3,0,1,0]
		p.slot=mini(3,item)
		b.v=Vector2(4.,7.)
		p.yaw=PI/2
		if item==1:
			s.action(1,"item")
			test(s.ghost_active(),"missed flash")
		if item==2 or item==4:p.slots[2]=1
		aim(p,b.v)
		if item==4:s.grab(b,p)
		elif item==5:
			s.grab(b,p)
			s.action(1,"counter")
		else:s.action(1,"item")
		test(not s.ghost_active() and b.mist>0 and s.rest==75. and s.lure==0 and b.wind==0 and p.grabbed==0,"successful defense "+str(item))
	p=radio_hunt(coop)
	b=s.actors[S.BOT]
	b.stun=22.
	tick(1199)
	test(s.ghost_active() and s.manifest<.017,"full 20 seconds")
	s.grab(b,p)
	tick(1)
	test(s.manifest==0 and not s.ghost_active() and p.grabbed==0. and b.mist>0,"no delayed hit")
	p=radio_hunt(coop)
	b=s.actors[S.BOT]
	b.v=Vector2(2.,7.)
	p.v=Vector2(6.,7.)
	b.cd=0.
	var before=b.v
	s.think(1./60.)
	test(b.chase and absf(before.distance_to(b.v)*60.-5.75)<.01 and b.blink==0,"finite hunt speed")
	tick(1200)
	test(b.caught>0 and p.hits>0 and not s.ghost_active(),"real danger limited to 20 seconds")
	print("MANIFEST CHECKED ",coop)

func finale(coop):
	var p=fresh(3,coop)
	var b=s.actors[S.BOT]
	p.v=Vector2(7.5,-6.85)
	tick(1)
	s.summon(p)
	tick(3600)
	test(b.blink==0 and b.caught==0 and not s.ghost_active(),"third chapter investigation")
	p.v=Vector2(14,-20)
	p.yaw=0.
	s.letter=true
	s.action(1,"use")
	test(s.swiped and not s.power and not s.ghost_active(),"only fuse")
	s.action(1,"use")
	test(s.ghost_active() and b.chase and b.f==1 and s.clock==90. and has_note("bell"),"fourth bell")
	p.v=Vector2(10.,-7.)
	b.v=Vector2(5.,-7.)
	var before=b.v
	s.move_actor(b,Vector2.RIGHT,-PI/2,0,1./60.)
	test(absf(before.distance_to(b.v)*60.-6.1)<.01,"6.1 m/s")
	b.bell=0.
	p.dir=Vector2.RIGHT
	s.think(1./60.)
	test(b.blink==.8 and s.dark_loc.x>p.v.x and s.blackout==.18,"final intercept")
	tick(49)
	test(b.blink==0. and b.v.x>p.v.x,"intercept arrival")
	aim(p,b.v)
	s.flash_camera(p)
	test(s.ghost_active() and b.stun>0 and s.rest==0,"no retreat at finale")
	tick(230)
	test(s.ghost_active() and b.stun==0,"pursuit resumes")
	print("FINALE CHECKED ",coop)

func free_ghost():
	s.start(names)
	var id=0
	for key in s.actors:
		if s.actors[key].g:id=key
	var g=s.actors[id]
	var home=g.v
	s.action(id,"attack")
	for j in 60:s.step(1./60.,{id:[Vector2.RIGHT,0.,1,0.]})
	test(id>0 and g.v==home and g.wind==0 and not s.directed(),"PvP waits")
	s.trip()
	var at=g.v
	s.step(1./60.,{id:[Vector2.RIGHT,0.,1,0.]})
	test(s.ghost_active() and g.v.x>at.x and s.manifest==0,"PvP released")
	s.action(id,"attack")
	test(g.wind>0 and s.vision==S.Vision.NONE,"PvP may attack")
	s.advance(2)
	s.advance(3)
	test(s.ghost_active() and not s.power,"PvP chapter independence")
	print("PVP CHECKED")

func items():
	team()
	var a=s.actors[1]
	var g=s.actors[3]
	a.v=Vector2(1,7)
	g.v=Vector2(4,7)
	a.yaw=-PI/2.
	a.slots=[0,3,0,1,1]
	a.film=3
	a.has_lamp=true
	a.battery=.17
	s.action(1,"reload")
	test(a.battery==1. and a.cells==1 and a.light,"battery")
	s.action(1,"one")
	s.action(1,"item")
	test(a.film==2 and g.stun==3.8 and a.flash>0,"flash")
	g.stun=0.
	s.grab(g,a)
	tick(57)
	s.action(1,"counter")
	test(a.grabbed==0 and g.stun==3.8 and a.film==1,"counter")
	g.stun=0.
	g.v=Vector2(4,7)
	a.slots[2]=1
	s.grab(g,a)
	test(a.burn>0 and g.stun==5. and absf(g.v.x-8)<.01 and a.grabbed==0,"auto ward")
	g.stun=0.
	a.slots[2]=1
	s.action(1,"two")
	s.action(1,"item")
	test(g.stun==5. and absf(g.v.x-12.)<.01,"activated ward")
	g.stun=0.
	a.v=Vector2(-26.5,5.5)
	g.v=Vector2(-17,5.5)
	s.gate=1.
	s.power=true
	s.latch=90.
	s.action(1,"three")
	s.action(1,"item")
	test(s.lure>0 and a.slots[3]==0,"box thrown")
	for i in 300:
		tick(1)
		if s.watch>0:break
	test(s.watch==7. and s.reconciled,"forced lure "+str(g.v))
	var loc=g.v
	for i in 419:s.step(1./60.,{3:[Vector2.RIGHT,0.,1,0.]})
	test(g.v==loc and s.watch>0,"7 seconds captive")
	tick(2)
	test(s.watch<=0,"release")

func physics():
	team()
	var p=s.actors[1]
	for item in [[Vector2(-14,-12.63),0,Vector2.DOWN,.24,6],[Vector2(-14,-12.48),0,Vector2.UP,.82,19],[Vector2(8,-7.48),0,Vector2.DOWN,0.,43],[Vector2(8,-7.48),1,Vector2.DOWN,0.,44]]:
		p.v=item[0];p.f=item[1];p.jh=0.;p.vy=0.;p.stamina=1.
		s.action(1,"jump")
		test(p.vy==6.9,"impulse "+str(item))
		var height=0.
		for j in 70:
			s.move_actor(p,item[2] if j<item[4] else Vector2.ZERO,0.,1,1./60.)
			height=maxf(height,p.jh)
		test(height>=1.21 and abs(p.jh-item[3])<.01,"landing "+str([p.v,p.jh,height,item]))
		if item[3]==0:test(p.v.y> -4.6 and p.f==0,"railing")
		if item[1]:test(p.sprain and p.land>0,"limp")
	team()
	p=s.actors[1]
	s.opened[1]=false
	s.angles[1]=0.
	p.v=Vector2(-16.23,-15.09)
	aim(p,Vector2(-17.63,-15.09))
	s.action(1,"use")
	test(p.hide>=0 and s.lockers[p.hide][2]=="table","desk hide")
	tick(5,1,8)
	test(p.hold and p.breath<1.,"breath")
	s.action(1,"use")
	test(p.hide<0,"exit cover")
	p.v=Vector2(-9.4,-10.57)
	p.yaw=PI
	var g=s.actors[3]
	g.v=Vector2(-9.31,-9.41)
	p.run=true
	s.action(1,"use")
	test(g.stun==2.2 and s.speeds[1]==480.,"slam")
	tick(13)
	test(s.angles[1]==95.,"hinge")
	p.v=Vector2(-5.91,-7.)
	aim(p,s.rack_rect(1).get_center())
	s.action(1,"use")
	test(s.barricades[1]==1 and not s.walkable(Vector2(-6,-7),0),"rack")
	g.stun=0.;g.v=Vector2(-5.13,-7.)
	s.move_actor(g,Vector2.LEFT,PI/2,0,1./60.)
	test(g.smash==2.3,"begin smashing")
	tick(136)
	test(s.barricades[1]==1,"barrier lasts")
	tick(4)
	test(s.barricades[1]==2 and s.walkable(Vector2(-6,-7),0),"wood smashed")

func rescue():
	team()
	var p=s.actors[1]
	var friend=s.actors[2]
	var ghost=s.actors[3]
	p.down=16.
	friend.v=p.v+Vector2(.83,0)
	tick(73,2,4)
	test(p.down<=0 and p.boost>0 and friend.saved==1,"rescue")
	p.safe=0.
	p.down=16.
	for j in 12:s.action(1,"jump")
	tick(190)
	test(p.down>0,"minimum time before recovery")
	tick(24)
	test(p.down<=0,"struggle")
	p.safe=0.
	p.v=Vector2(2.,7.)
	ghost.v=Vector2(3.31,7.)
	ghost.yaw=PI/2.
	s.action(3,"attack")
	s.action(1,"jump")
	tick(30)
	test(p.jh>1. and p.grabbed==0,"jump dodge")
	team()
	p=s.actors[1]
	p.v=Vector2(-1,14.)
	s.tape=true
	s.action(1,"use")
	test(p.panel==10,"radio")
	s.step(1./60.,{1:[Vector2.RIGHT,0.,0,0.]})
	test(p.panel==-1,"run from radio")
	p.f=1
	p.v=Vector2(3.,-16)
	s.art=true
	s.score=true
	s.action(1,"use")
	test(p.panel==11,"piano")
	s.step(1./60.,{1:[Vector2.RIGHT,0.,0,0.]})
	test(p.panel==-1,"run from piano")

func endings():
	team()
	s.boxes[4]=6.
	s.boxes[5]=6.
	var p=s.actors[1]
	p.v=Vector2(27.6,5.5)
	s.action(1,"use")
	test(s.result==s.BAD_END,"east side missing letter")
	s.start({1:"甲"},true,false,3)
	p=s.actors[1]
	p.f=0
	p.v=Vector2(-27,5.4)
	s.gate=1.
	s.letter=true
	s.power=true
	s.action(1,"use")
	test(s.result==s.BAD_END,"did not turn")
	team()
	p=s.actors[1]
	p.v=Vector2(-27,5.4)
	s.gate=1.
	s.letter=true
	s.power=true
	s.action(1,"use")
	test(s.result==s.BAD_END,"left living friend")

func variants():
	var seq={}
	for i in 96:
		s.start(names,false,i%2==0,i%3+1)
		test(s.tripped==(s.chapter>1) and s.rail==(s.chapter==3),"chapter select")
		test(s.codes[1]*5<40,"fall precedes 21:40")
		test(s.motif.size()==4 and s.motif.min()>=1 and s.motif.max()<=8,"piano")
		seq[str(s.motif)]=true
		test(s.codes[0]==s.seat*2 and s.codes[1]>0 and s.codes[2]>0 and s.codes[4]*10+s.codes[5]==s.year%100-1,"random clues")
		for j in [4,5]:
			var possible=false
			for k in range(1,8):
				if s.voltage(j,k)==220:possible=true
			test(possible,"random voltage %d"%j)
	test(seq.size()>4,"varied music")

func taboo_and_torch():
	var p=fresh(1,false)
	s.unlocked=true
	s.class_key=true
	p.v=Vector2(-9.35,-7.1)
	tick(1)
	p.slots=[0,2,1,1,1]
	p.film=2
	test(p.light and p.slot==0 and not p.stowed,"torch starts lit")
	s.action(1,"one")
	test(p.slot==1 and not p.light and p.stowed,"item stows torch")
	s.action(1,"one")
	test(p.slot==0 and p.light and not p.stowed,"toggle back restores torch")
	s.action(1,"two")
	test(p.slot==2 and not p.light and p.stowed,"talisman stows torch")
	s.action(1,"lamp")
	test(p.slot==0 and p.light and not p.stowed,"F switches back to lit torch")
	p.safe=0.
	p.yaw=-PI/2.
	s.trigger_stalk(p)
	test(is_equal_approx(p.stalk,3.2) and has_note("stalk_whisper"),"stalk started")
	s.action(1,"lamp")
	tick(110)
	test(p.stalk==0. and not p.hurt and p.hits==0 and has_note("sigh"),"lights-out freeze survives stalk fast")
	p.light=true
	p.slots[2]=1
	s.trigger_stalk(p)
	tick(50)
	p.yaw=PI/2.
	tick(2)
	test(p.stalk==0. and p.slots[2]==0 and p.burn>0. and not p.hurt,"talisman blocks look-back")
	p.burn=0.
	p.safe=0.
	p.light=true
	s.trigger_stalk(p)
	tick(50)
	p.yaw+=2.2
	tick(2)
	test(p.stalk==0. and p.hurt and p.hits==1 and not p.light and s.scare>0. and s.vision==S.Vision.PIANO,"look-back punished")

func packets():
	s.start({101:"1",102:"2",103:"3",104:"4",105:"5",1999999999:"6"},false,true)
	for i in 8:s.notice("晚自习留堂，测试消息","windup")
	s.actors[103].attacker=1999999999
	s.actors[101].panel=7
	var size=var_to_bytes(s.compact(false)).size()
	print("7 actors / snapshot bytes ",size)
	test(size<1200,"snapshot size")
	var peer=S.new()
	peer.unpack(bytes_to_var(var_to_bytes(s.pack())))
	test(peer.actors.has(-1) and peer.actors[103].attacker==1999999999 and peer.actors[101].panel==7 and peer.coop,"full peer identifiers")
	test(peer.notes.size()==8,"initial events")

func _initialize():
	seed(2001)
	for mode in 3:campaign(mode)
	for coop in [false,true]:
		scripted(coop)
		retreats(coop)
		finale(coop)
	free_ghost()
	fall_test(false)
	fall_test(true)
	haunt_test()
	items()
	endings()
	physics()
	rescue()
	variants()
	taboo_and_torch()
	packets()
	print("round checks ",checks," failed ",bad)
	quit(1 if bad else 0)
