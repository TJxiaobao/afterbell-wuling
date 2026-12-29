extends RefCounted
# Presentation only. Never put predicted actors into the authoritative dictionary.
const HISTORY=24
const BUFFER_TICKS=4.5
const TICKS=60.
var sequence=0
var history=[]
var actor={}
var offset=Vector2.ZERO
var tracks={}
var cursor=-1.
var newest=-1
var previous_input=[]
var previous_send=0

func reset():
	sequence=0
	history.clear()
	actor={}
	offset=Vector2.ZERO
	tracks.clear()
	cursor=-1.
	newest=-1
	previous_input=[]
	previous_send=0

func should_send(cmd):
	if previous_input.is_empty() or previous_input[0]!=cmd[0] or previous_input[2]!=cmd[2] or sequence-previous_send>=2:
		previous_input=cmd.duplicate()
		previous_send=sequence
		return true
	return false

func movable(sim,p):
	if p.out or p.hide>=0 or p.down>0 or p.grabbed>0 or p.fracture>0 or p.patch>0:return false
	if not p.g:return true
	return sim.ghost_active() and sim.lure<=0 and sim.watch<=0 and p.mist<=0 and p.blink<=0 and p.stun<=0 and p.lock<=0 and p.smash<=0 and p.wind<=0 and p.swing<=0

func simulate(sim,entry):
	if movable(sim,actor):
		sim.move_actor(actor,entry[1],entry[2],entry[3],entry[4],true)

func advance(sim,id,cmd,dt,age):
	sequence+=1
	offset*=exp(-dt*14.)
	var p=sim.actors[id]
	# Hold the last predicted pose during an outage instead of snapping
	# back to the old server sample. Reconcile on the next valid snapshot.
	if age>400:
		history.clear()
		if not actor.is_empty():actor.move=false
		return
	if not movable(sim,p):
		history.clear()
		actor={}
		offset=Vector2.ZERO
		return
	if actor.is_empty():actor=p.duplicate()
	var entry=[sequence,cmd[0].rotated(-cmd[1]),cmd[1],cmd[2],dt]
	history.append(entry)
	if history.size()>HISTORY:history.pop_front()
	simulate(sim,entry)

func position(p):
	return p.v if actor.is_empty() else actor.v+offset

func receive(sim,id,tick,ack):
	# Keep a short time line per remote actor. Use server ticks so bursts of
	# packets that arrive at the same time still have the correct spacing.
	newest=tick
	if cursor<0 or tick-cursor>30.:cursor=tick-BUFFER_TICKS
	for key in tracks.keys():
		if not sim.actors.has(key):tracks.erase(key)
	for key in sim.actors:
		if key==id:continue
		var other=sim.actors[key]
		if not tracks.has(key):tracks[key]=[]
		var track=tracks[key]
		var point=Vector3(other.v.x,sim.height_at(other.v,other.f)+other.jh,other.v.y)
		if not track.is_empty() and (track.back()[1].distance_to(point)>3. or track.back()[3]!=other.hide or other.blink>0):
			track.clear()
		track.append([tick,point,other.yaw,other.hide])
		if track.size()>12:track.pop_front()
	var p=sim.actors[id]
	while not history.is_empty() and history.front()[0]<=ack:history.pop_front()
	if not movable(sim,p) or (not actor.is_empty() and (p.g!=actor.g or p.v.distance_to(actor.v)>3.)):
		history.clear()
		actor={}
		offset=Vector2.ZERO
		return
	var old=position(p)
	actor=p.duplicate()
	for entry in history:simulate(sim,entry)
	offset=old-actor.v
	if offset.length()>.95 or not sim.walkable(old,actor.f,false,maxf(actor.jh,.25)):
		offset=Vector2.ZERO

func render_tick(dt):
	if cursor<0:return
	var drift=newest-BUFFER_TICKS-cursor
	cursor=minf(newest+4.,cursor+dt*TICKS*clampf(1.+drift*.07,.88,1.6))

func remote(id):
	var track=tracks.get(id,[])
	while track.size()>2 and track[1][0]<=cursor:track.pop_front()
	if track.is_empty():return []
	var a=track[0]
	if track.size()==1 or cursor<=a[0]:return [a[1],a[2]]
	var b=track[1]
	# Limit extrapolation to four ticks, then hold until the next update.
	var t=clampf((cursor-a[0])/float(b[0]-a[0]),0.,1.)
	var point=a[1].lerp(b[1],t)
	if cursor>b[0] and b[0]-a[0]<=6:
		point+=((b[1]-a[1])/(b[0]-a[0])).limit_length(.145)*minf(cursor-b[0],4.)
	return [point,lerp_angle(a[2],b[2],t)]

func smooth_remote(current,goal,dt):
	if current.distance_to(goal)>3.:return goal
	return current.move_toward(current.lerp(goal,1.-exp(-dt*38.)),10.*dt)
