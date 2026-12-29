extends SceneTree
# Six independent ENet peers. No server hooks, teleporting avatars or editing game state.
# Six students in cooperative story mode. tests/live.gd covers a human attacker.
const Room=preload("res://room.gd")
const S=preload("res://rules.gd")
var r=Room.new()
var s=r.sim
var sent=false
var done=false
var now=0
var last=""
var port=38268
var slot=0
var active_id=0
var choosing=false
var crossing=false
var slam=false
var mirror=false
var hunt=false
var withdrew=false
var piano=false
var chase=false
var blink=false
var last_counter=-30

func _initialize():
	var game=Node.new()
	game.name="AfterBell"
	root.add_child(game)
	r.name="Room"
	game.add_child(r)
	r.kicked.connect(fail)
	r.changed.connect(lobby)
	r.begun.connect(begin)
	r.finished.connect(finish)
	var args=OS.get_cmdline_user_args()
	slot=int(args[0])
	port=int(args[1])
	r.join.call_deferred("同学"+str(slot),"127.0.0.1","473611",port)

func _physics_process(_dt):
	now+=1
	if r.state=="playing":
		var b=s.actors.get(S.BOT)
		if b==null or not s.coop:fail("not cooperative");return false
		if s.chapter==1:
			crossing=crossing or s.vision==S.Vision.CROSSING
			slam=slam or (crossing and s.angles[2]==0.)
			mirror=mirror or s.vision==S.Vision.MIRROR
		if s.chapter==2:
			hunt=hunt or (s.listened and s.manifest>19. and s.ghost_active())
			withdrew=withdrew or (hunt and not s.ghost_active() and b.mist>0.)
		if s.chapter==3:
			piano=piano or (s.vision==S.Vision.PIANO and s.letter)
			chase=chase or (s.power and s.ghost_active() and b.chase and s.clock<=90.)
			blink=blink or (chase and b.blink>0)
		if (s.chapter==1 or (s.chapter==2 and not s.listened) or (s.chapter==3 and not s.power)) and (s.ghost_active() or b.blink>0 or b.wind>0 or b.move):fail("early hunt")
		if me().grabbed>0 and me().film>0 and now-last_counter>=5:
			r.act("counter")
			last_counter=now
		if me().down>0 and now%6==0:r.act("jump")
	if now>60*245:fail("timeout")
	return false

func fail(msg):
	if done:return
	done=true
	print("FAIL ",slot," ",last," ",msg," at ",me().v if s.actors.has(r.local) else null)
	quit(1)

func lobby():
	if sent or r.state!="lobby":return
	if not r.team:
		if r.leader==r.local and not choosing:
			choosing=true
			r.change_mode.call_deferred()
		return
	if r.leader!=r.local or (r.peers.size()==6 and r.can_start()):
		sent=true
		r.request.call_deferred()

func me():return s.actors[r.local]

func finish():
	if not (crossing and slam and mirror and hunt and withdrew and piano and chase and blink):
		fail("director sync "+str([crossing,slam,mirror,hunt,withdrew,piano,chase,blink]))
		return
	print("DIRECTOR PASS crossing shut mirror radio retreat piano chase blink")
	if s.result!=S.TRUE_END or not (s.tripped and s.washed and s.repaired()==2 and s.listened and s.frequency==994 and s.card and s.letter and s.art and s.power and s.gate>=1. and s.chapter==3):
		fail("unexpected ending "+s.result)
		return
	for actor in s.actors.values():
		if not actor.g and not actor.west:
			fail("missing student "+actor.name)
			return
	done=true
	print("PASS six-player story ",slot," ",s.result," / ",now," ticks")
	quit()

func wait_frames(n=10):
	for i in n:await physics_frame

func act(k):
	r.act(k)
	await wait_frames(9)

func aim(pos,pitch=-.11,flags=0):
	var d=pos-me().v
	r.command(Vector2.ZERO,atan2(-d.x,-d.y),flags,pitch)

func to_point(pt,f=0):
	last="walk to "+str(pt)
	print(now," ",last," floor ",f)
	var path=s.route(me().v,me().f,pt,f)
	if path.is_empty():fail("no path");return
	for node in path:
		var started=now
		while me().v.distance_to(node)>.162:
			if now-started>630:
				fail("stuck at waypoint "+str(node)+" doors "+str(s.opened))
				return
			var dir=node-me().v
			var opening=false
			for j in s.doors.size():
				if s.opened[j] or s.doors[j][0]!=me().f:continue
				var d=s.doors[j][1].get_center()-me().v
				if d.length()<1.82 and dir.normalized().dot(d.normalized())>.48:
					aim(s.doors[j][1].get_center())
					await act("use")
					await wait_frames(21)
					opening=true
					break
			if opening:continue
			var speed=minf(1.,dir.length()*2.85)
			var sprint=s.power and dir.length()>.38
			r.command(dir.normalized()*speed,0.,1 if sprint else 0)
			await physics_frame
	r.command(Vector2.ZERO,0.,0)
	await wait_frames(9)
	if me().v.distance_to(pt)>.53 or me().f!=f:fail("wrong waypoint")

func use(pt,object,f=0,panel=-1):
	await to_point(pt,f)
	aim(object)
	await act("use")
	if me().panel!=panel:fail("expected panel "+str(panel)+" got "+str(me().panel))

func dial(offset,answer):
	await act("use")
	if me().panel!=7+int(offset/3.):fail("lock unavailable");return
	for j in 3:
		for _attempt in 11:
			if s.wheels[offset+j]==answer[j]:break
			await act("up"+str(j))
	if me().panel!=-1:fail("lock did not open")
	await act("use")

func begin():
	var players=[]
	for id in s.actors:
		if not s.actors[id].g:players.append([s.actors[id].name,id])
	players.sort()
	active_id=players[0][1]
	if me().g:fail("expected six students");return
	if active_id==r.local:story.call_deferred()
	else:escort.call_deferred()

func escort():
	while s.chapter<2:await physics_frame
	await to_point(Vector2(-14,-12.5))
	await to_point(Vector2(-9.5,-10.5))
	await to_point(Vector2(-9.5,-7))
	await to_point(Vector2(-19.5,-7))
	await to_point(Vector2(-19.5,6.5))
	await to_point(Vector2(-27,5.5))
	while not s.power or s.actors[active_id].f or s.actors[active_id].v.distance_to(S.WEST)>4.:await physics_frame
	aim(S.WEST,0.,4)
	while s.gate<1.:await physics_frame
	aim(S.WEST)
	while s.actors[active_id].v.distance_to(S.WEST)>3. or s.actors[active_id].down>0 or s.actors[active_id].grabbed>0:await physics_frame
	await act("use")

func story():
	print("lead ",slot)
	await to_point(Vector2(-14,-12.5))
	aim(S.DESK)
	await act("use")
	if me().panel!=9:fail("register");return
	await act("close")
	for i in 2:
		var clue=S.CLUES[i]
		var xy=Vector2(clue.x,clue.z)
		aim(xy,atan2(clue.y-1.61,xy.distance_to(me().v)))
		await wait_frames(11)
	if s.known.slice(0,3).min()<0:fail("clue sync "+str(s.known));return
	aim(S.DESK,-.73)
	await dial(0,[s.known[0]*2,int(s.known[1]/5.),45-s.known[2]])
	if not s.class_key:fail("key");return
	await use(Vector2(-9.5,-10.5),Vector2(-9.35,-9))
	await wait_frames(26)
	await to_point(Vector2(-9.5,-7.1))
	aim(Vector2(7,-7))
	await wait_frames(73)
	await use(Vector2(25,-19.5),S.SINK)
	await wait_frames(158)
	if not s.washed:fail("sink");return
	await use(Vector2(19.5,-6.5),S.FIRE)
	if s.chapter!=2:fail("second chapter");return
	print("CHAPTER 2")
	await use(Vector2(-11,16),S.MED,0,13)
	await act("close")
	await act("use")
	if not s.tape:fail("tape");return
	for i in [4,5]:
		var at=s.panels[i][1]
		await use(at+Vector2.UP*1.52,at,0,i)
		for mask in range(1,8):
			if s.voltage(i,mask)!=220:continue
			for k in 3:
				if mask&(1<<k):await act("flip"+str(k))
			break
		await act("confirm")
		if s.boxes[i]!=6.:fail("voltage");return
	await use(Vector2(0,14.25),S.RADIO,0,10)
	await act("tune986")
	await act("tune994")
	if not s.tuned:fail("radio");return
	await act("close")
	await use(Vector2(-3.,13.65),Vector2(-3.1,12.45))
	if me().hide<0:fail("radio desk");return
	while not s.listened:await physics_frame
	aim(S.RADIO,0.,8)
	await wait_frames(265)
	if not withdrew:fail("hold breath");return
	aim(S.RADIO)
	await act("use")
	await use(Vector2(0,-2.5),S.HONOR,0,14)
	await act("close")
	await to_point(Vector2(14,16))
	while not s.listened:await physics_frame
	aim(S.OFFICE)
	var prev=s.known[5]-1
	await dial(3,[1,int(prev/10.)%10,prev%10])
	if not s.card or me().film!=3:fail("archive");return
	await act("close")
	await use(Vector2(-26.5,-7),Vector2(-26.5,-6))
	if s.chapter!=3:fail("third chapter");return
	print("CHAPTER 3")
	await use(Vector2(-17,-11),S.ART,1,15)
	await act("close")
	await use(Vector2(-3,-16),S.SCORE,1,16)
	await act("close")
	await use(Vector2(3,-16),S.PIANO,1,11)
	for note in s.motif:await act("key"+str(note))
	await wait_frames(62)
	if not s.letter or me().panel!=17:fail("piano");return
	await act("close")
	await use(Vector2(14,-20),S.MAIN,1)
	await act("use")
	if not s.power:fail("master");return
	await to_point(Vector2(-27,5.5))
	aim(S.WEST,0.,4)
	while s.gate<1. or me().down>0 or me().grabbed>0:await physics_frame
	aim(S.WEST)
	await act("use")
