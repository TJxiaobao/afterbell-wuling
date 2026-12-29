extends SceneTree
# Real two-peer smoke test. No clock shortcuts or server-side state changes.
const Room = preload("res://room.gd")
var room=Room.new()
var elapsed=0.0
var send=false
var shots=0
var captures=0
func _initialize():
	var game=Node.new()
	game.name="AfterBell"
	root.add_child(game)
	room.name="Room"
	game.add_child(room)
	room.kicked.connect(fail)
	room.changed.connect(lobby)
	room.begun.connect(begun)
	room.finished.connect(finished)
	join.call_deferred()
func join():
	var args=OS.get_cmdline_user_args()
	room.join("晚自习"+args[0],"127.0.0.1","473611",int(args[1]))
func fail(msg):
	print("FAIL ",msg)
	quit(1)
func lobby():
	if room.leader!=room.local:
		if not send: room.request.call_deferred();send=true
	elif room.can_start(): room.request.call_deferred()
func begun():
	print("started ",room.local," ghost ",room.sim.actors[room.local].g)
func finished():
	for a in room.sim.actors.values():
		if a.hits>captures:
			captures=a.hits
			print("hits ",captures," at ",elapsed)
	print("FINAL ",room.sim.result)
	if room.sim.result==room.sim.BAD_END and room.sim.class_key and room.sim.tripped and wind and seen_grab and captures==3: print("PASS real-time");quit()
	else: fail("result")
var stage=0
var frame=0
var wind=false
var seen_grab=false
var last_stage=-1
func go(a,dest):
	var d=dest-a.v
	var near=d.length()<.27
	room.command(Vector2.ZERO if near else Vector2.UP,atan2(-d.x,-d.y),0)
	return near

func _physics_process(dt):
	elapsed+=dt
	frame+=1
	if elapsed>91.: fail("timeout")
	if room.state!="playing": return false
	var a=room.sim.actors[room.local]
	var s=room.sim
	if stage!=last_stage:
		print("route ",stage," at ",a.v)
		last_stage=stage
	for id in s.actors:
		var b=s.actors[id]
		if b.wind>0:wind=true
		if b.grabbed>0:seen_grab=true
		if b.hits>captures:
			captures=b.hits
			print("hits ",b.hits," at ",elapsed)
		if id==room.local:continue
		if not a.g:
			if a.down>0:
				if frame%8==0:room.act("jump")
				continue
			if stage==0:
				if go(a,Vector2(-14,-12.42)):stage=1
			elif stage==1:
				room.command(Vector2.ZERO,PI,0,-.69)
				if frame%9!=0:continue
				if s.class_key:stage=2
				elif a.panel<0:room.act("use")
				else:
					for j in 3:
						if s.wheels[j]!=s.codes[j]:
							room.act("up"+str(j))
							break
			elif stage==2:
				if go(a,Vector2(-9.37,-12.35)):stage=3
			elif stage==3:
				if go(a,Vector2(-9.37,-10.35)):stage=4
			elif stage==4:
				room.command(Vector2.ZERO,PI,0)
				if s.angles[1]>90:stage=5
				elif frame%10==0 and not s.opened[1]:room.act("use")
			elif stage==5:
				if go(a,Vector2(-9.37,-7.16)):stage=6
			else:room.command(Vector2.ZERO,0.,0)
		elif not b.g:
			if s.start_gap>0:continue
			if stage==0:
				if s.tripped:stage=1
			elif stage==1:
				if go(a,Vector2(-7.77,-7.12)):stage=2
			else:
				var d=b.v-a.v
				room.command(Vector2.UP if d.length()>1.23 else Vector2.ZERO,atan2(-d.x,-d.y),0)
				if d.length()<1.56 and a.cd==0. and a.wind==0 and b.down<=0. and b.safe<=0. and frame%12==0:
					room.act("attack")
					shots+=1
	return false
