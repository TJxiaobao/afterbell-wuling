extends SceneTree
# Three real clients driven by Tools/network_lab.py. Sample at 60 Hz, one
# physics tick after giving Room the input. No GPU/display latency included.
const Room=preload("res://room.gd")
var room=Room.new()
var slot=0
var sent=false
var stage=0
var tick=0
var time0=0
var last_v=Vector2.ZERO
var last_time=0
var record_at=-1
var max_gap=0
var samples=[]
var visible=[]
var visual_at=-1
var origin=Vector2.ZERO
var remote_id=0
var last_remote=Vector3.ZERO
var max_step=0.
var first_id=0
var first_round=0
var lost=false
var restored=false
var rejoined_at=0
var old_client=false
var compatibility=false
var old_slots=[]
var after_rejoin=Vector2.ZERO

func _initialize():
	var game=Node.new()
	game.name="AfterBell"
	root.add_child(game)
	room.name="Room"
	game.add_child(room)
	room.kicked.connect(fail)
	room.changed.connect(lobby)
	room.begun.connect(started)
	room.frame_received.connect(sample)
	time0=Time.get_ticks_msec()
	var args=OS.get_cmdline_user_args()
	slot=int(args[0])
	old_client=not ("motion" in room)
	compatibility="compatibility" in args
	room.join.call_deferred("test"+str(slot),"127.0.0.1","473611",int(args[1]))

func fail(msg):
	print("FAIL ",slot," ",msg)
	quit(2)

func lobby():
	if room.state=="reconnecting":
		lost=true
		return
	if room.state!="lobby":return
	if room.leader==room.local:
		if not room.team and stage==0:stage=1;room.change_mode.call_deferred()
		elif room.team and room.first==1 and stage==1:stage=2;room.chapter_next.call_deferred()
		elif room.can_start() and room.peers.size()==3 and stage==2:stage=3;room.request.call_deferred()
	elif not sent and room.team and room.first==2:
		sent=true;room.request.call_deferred()

func started():
	var p=room.sim.actors[room.local]
	if first_id:
		if not lost or first_id!=room.local or first_round!=room.round_id or old_slots!=p.slots or p.name!="test"+str(slot):
			fail("reconnect lost identity, round or inventory")
		restored=true
		rejoined_at=Time.get_ticks_msec()
		after_rejoin=p.v
		return
	first_id=room.local
	first_round=room.round_id
	last_v=p.v
	for id in room.sim.actors:
		if room.sim.actors[id].name==("test2" if slot==1 else "test1"):
			remote_id=id
			var q=room.sim.actors[id]
			last_remote=Vector3(q.v.x,room.sim.height_at(q.v,q.f)+q.jh,q.v.y)

func sample(_t):
	var t=Time.get_ticks_msec()
	var p=room.sim.actors[room.local]
	old_slots=p.slots.duplicate()
	if last_time>0 and tick<790:
		max_gap=maxi(t-last_time,max_gap)
		if record_at>0 and p.v.distance_to(last_v)>.01:
			samples.append(t-record_at)
			record_at=-1
	last_v=p.v
	last_time=t

func display_sample(dt):
	var p=room.sim.actors[room.local]
	var here=p.v if old_client else room.motion.position(p)
	if visual_at>0 and here.distance_to(origin)>.01:
		visible.append(Time.get_ticks_msec()-visual_at)
		visual_at=-1
	var other=room.sim.actors[remote_id]
	var goal=Vector3(other.v.x,room.sim.height_at(other.v,other.f)+other.jh,other.v.y)
	var next=last_remote.lerp(goal,minf(1.,dt*19.))
	if not old_client:
		room.motion.render_tick(dt)
		var pose=room.motion.remote(remote_id)
		if not pose.is_empty():next=room.motion.smooth_remote(last_remote,pose[0],dt)
	max_step=maxf(max_step,last_remote.distance_to(next))
	last_remote=next
	return here

func _physics_process(dt):
	var time=Time.get_ticks_msec()
	if time-time0>47000:fail("timeout");return false
	if room.state!="playing":return false
	if room.sim.actors.size()!=4:fail("lost a student");return false
	tick+=1
	var k=tick-73
	var mv=Vector2.ZERO
	if tick<=790:
		var here=display_sample(dt)
		if k>=0 and k<53*13:
			if k%53==0:
				record_at=time
				visual_at=time
				origin=here
			if k%53<24:mv=Vector2.LEFT if (k/53)%2==0 else Vector2.RIGHT
	if restored and time-rejoined_at<350:mv=Vector2.RIGHT
	room.command(mv,0.,0)
	if tick==790:
		samples.sort()
		visible.sort()
		print("LATENCY ",slot," server_ms=",samples," local_ms=",visible," max_gap_ms=",max_gap," remote_step_m=",max_step)
		if samples.size()!=13 or visible.size()!=13:fail("missing samples")
		if not old_client and (visible[6]>34 or max_step>.18):fail("motion regression")
	if compatibility and tick>=850:
		print("PASS mixed versions ",slot)
		quit()
	elif not compatibility and time-time0>=34000:
		if slot==3 and (not restored or room.sim.actors[room.local].v.distance_to(after_rejoin)<.2):fail("no movement after recovery")
		elif slot!=3 and lost:fail("unaffected player disconnected")
		else:print("PASS network ",slot," restored=",restored," actors=",room.sim.actors.size());quit()
	return false
