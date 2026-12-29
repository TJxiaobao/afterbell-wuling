extends Node
var r
var n=0
var t0=0
var sent=false
var selected=false
var stage=""
var team=false
var moves=0
var total=6
var synced=false
var heard_cue=false
var lamp_sent=false
var airborne=false
var received_answer=false
var warned=false
var captured=false
var ghost=0
var c=0
var test_port=38264
var last_tick=-1
var samples=0
var gap=0
func on_frame(tick):
	if last_tick>=tick:loss("stale snapshot")
	if last_tick>=0:gap=maxi(gap,tick-last_tick)
	last_tick=tick
	samples+=1
	check_combat()

func check_combat():
	if not r.sim.actors.has(ghost):loss("lost wraith");return
	if r.sim.actors[ghost].wind>0:warned=true
	for peer in r.sim.actors.values():
		if peer.grabbed>0:captured=true

func setup(room,args):
	r=room
	team=args.has("--team")
	n=int(args[args.find("--probe")+1])
	if args.has("--players"): total=int(args[args.find("--players")+1])
	t0=Time.get_ticks_msec()
	r.kicked.connect(loss)
	r.changed.connect(lobby)
	r.begun.connect(launch)
	r.finished.connect(end)
	r.frame_received.connect(on_frame)
	if n<0:
		assert(r.host("",true,"675922",test_port))
		return
	if n==0:
		if not r.host("房主",false,"675922",test_port): loss("port failed")
	else:
		r.join("同学"+str(n),"127.0.0.1","675922",test_port)

func loss(msg):
	print("FAIL ",n," ",msg)
	get_tree().quit(1)

func lobby():
	if r.state!="lobby":return
	if r.role=="dedicated":
		if stage=="end":
			print("PASS dedicated postmatch")
			stage="done"
		return
	if stage=="end":
		print("PASS lobby again")
		stage="done"
		return
	print(n," lobby ",r.peers.size()," ready=",r.ready_list)
	if r.leader==r.local:
		if team and not r.team:
			if not sent:r.change_mode.call_deferred();sent=true
			return
		if r.first!=2:
			if not selected:r.chapter_next.call_deferred();selected=true
			return
		if team and r.team:sent=stage=="launching"
		if r.can_start() and r.peers.size()==total and not sent:
			sent=true
			stage="launching"
			r.request.call_deferred()
	elif not sent and team==r.team and r.first==2:
		sent=true
		r.request.call_deferred()

func launch():
	stage="round"
	if r.sim.chapter!=2 or not r.sim.tripped or not r.sim.washed:loss("chapter selection")
	print(n," PLAY ",r.sim.boxes," players ",r.sim.actors.keys())
	for j in r.sim.actors:
		if r.sim.actors[j].g: ghost=j
	if r.sim.actors.size()!=total+int(team) or r.sim.coop!=team:loss("number/mode")
	if n<=0:
		r.sim.advance(3)
		if team and r.sim.ghost_active():loss("early chapter 3 chase")
		for a in r.sim.actors.values():
			if not a.g:
				a.v=Vector2(-14,-12.41)
				a.has_lamp=true
				a.safe=0.
				a.light=true
	c=0

func _physics_process(_dt):
	if Time.get_ticks_msec()-t0>26000: loss("timeout "+stage)
	if stage=="done":
		c+=1
		if c>(185 if n<=0 else 94): get_tree().quit()
	if stage=="round":
		c+=1
		if n>=0:
			var a=r.sim.actors[r.local]
			r.command(Vector2.RIGHT if c<45 else Vector2.ZERO,PI/2 if a.g else 0.,1,-.25)
			if c==7 and not a.g:r.act("jump")
			if a.jh>.56 and abs(a.vy)>.05:airborne=true
			check_combat()
			if a.move: moves+=1
			# Reliable world updates and ordered movement snapshots can arrive on different frames.
			# Check the actual state before ending, independent of local process scheduling.
			for note in r.sim.notes:
				if note[1]=="同步检查":heard_cue=true
			if r.sim.letter and r.sim.art and r.sim.score and r.sim.washed and r.sim.tape and r.sim.card and r.sim.listened and r.sim.frequency==994 and r.sim.chapter==3 and r.sim.known[0]==r.sim.codes[0] and r.sim.slides[5] and r.sim.barricades[1]==1 and r.sim.switches[2]==3 and r.sim.loot[5]==3 and not r.sim.marks.is_empty() and r.sim.actors[ghost].bell>=7. and r.sim.boxes[1]==6.:
				synced=true
			if c>=47 and c%5==0 and not a.g and r.sim.roll_target and r.sim.roll_target!=r.local:r.act("call")
			if r.sim.answered_by and r.sim.roll_echo>0.:received_answer=true
			if c>=25 and not a.g and not lamp_sent and a.light:
				r.act("lamp")
				lamp_sent=true
			if a.g and abs(a.v.y-7.)<.3 and a.cd==0. and a.wind==0. and c%7==0:r.act("attack")
		if n<=0:
			if c==35:
				if team:
					var operator=r.sim.actors[r.leader]
					operator.f=1
					operator.vy=0.
					operator.jh=0.
					operator.v=Vector2(14,-20)
					operator.yaw=0.
					r.sim.letter=true
					r.sim.action(r.leader,"use")
					r.sim.action(r.leader,"use")
					if not r.sim.power or not r.sim.ghost_active():loss("master switch")
					operator.f=0
					operator.v=Vector2(-14,-12.41)
					r.sim.actors[ghost].f=0
				r.sim.boxes[1]=6.
				r.sim.known[0]=r.sim.codes[0]
				r.sim.slides[5]=true
				r.sim.barricades[1]=1
				r.sim.switches[2]=3
				r.sim.loot[5]=3
				r.sim.marks=[Vector4(1.,2.,1.,.3)]
				r.sim.letter=true
				r.sim.frequency=994
				r.sim.washed=true
				r.sim.tape=true
				r.sim.art=true
				r.sim.score=true
				r.sim.card=true
				r.sim.listened=true
				r.sim.actors[ghost].fake=17.
				for p in r.sim.actors.values():
					if not p.g:p.slots[4]=2
				r.sim.revision+=1
				r.sim.actors[ghost].bell=9.
				r.sim.notice("同步检查","click")
				r.sim.start_rollcall()
			if c==72:
				var dark=0
				for p in r.sim.actors.values():
					if not p.light: dark+=1
				if dark<total+int(team): loss("lamp sync")
				for j in r.sim.actors:
					if j!=ghost:
						r.sim.actors[j].v=Vector2(-.83,7)
						r.sim.actors[ghost].v=Vector2(.45,7)
			if c>=72 and c<139:
				for j in r.sim.actors:
					r.sim.actors[j].v=Vector2(-.83,7) if j!=ghost else Vector2(.45,7)
			if c==178:
				print(n," ATTACKS ",r.sim.actors[ghost].caught)
				if r.sim.actors[ghost].caught<1: loss("catch")
				r.sim.clock=.1
	if stage=="end":
		c+=1
		if c==28 and r.leader==r.local: r.request()

func end():
	stage="end"
	c=0
	if not r.sim.actors.has(ghost):loss("lost wraith before end");return
	print(n," END ",r.sim.result," moves=",moves," catches=",r.sim.actors[ghost].caught," snapshots=",samples," max_gap_ticks=",gap)
	if n>=0:
		if not synced or not heard_cue:loss("interaction state mismatch "+str([synced,heard_cue]))
		if not r.sim.actors[r.local].g and not airborne:loss("jump sync")
		if not received_answer:loss("rollcall sync")
		if moves<5 or not warned or not captured:loss("movement or grab sync "+str([moves,warned,captured]))
	if r.sim.actors[ghost].caught!=1 or r.sim.result!=r.sim.BAD_END: loss("wrong end")
