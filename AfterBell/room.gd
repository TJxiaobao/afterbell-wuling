extends Node
const Rules=preload("res://rules.gd")
const PORT=28661
const LIMIT=6
signal changed
signal kicked(why)
signal begun
signal finished
var sim=Rules.new()
var peers={}
var ready_list={}
var control={}
var last_cmd={}
var leader=0
var local=1
var pin=""
var username=""
var role="off"
var state="home"
var team=false
var first=1
var frame=0
var round_id=0
var paused=false
var pending={}
var deadline=0
var network
var latest=[Vector2.ZERO,0.,0,0.]
var last_action={}
var start_n=0
var revision=-1
var delivered=0
var last_snapshot=-1
signal frame_received(tick)

const GRACE_MS=30000
const STALL_MS=3500
var motion=preload("res://net_motion.gd").new()
# Simulation IDs never change during a match, even when ENet replaces a peer.
var connections={}
var tickets={}
var reserved={}
var received_seq={}
var ticket=""
var host_address=""
var host_port=PORT
var retry_at=0
var retries=0
var reconnect_until=0
var last_packet=0
var gap_ms=0
var max_gap_ms=0
var gap_window=0
var rtt=0
var resuming=false

func sender_slot():
	return connections.find_key(multiplayer.get_remote_sender_id())

func trace_net(event,id):
	print("NET time=",Time.get_unix_time_from_system()," round=",round_id," slot=",id," ",event)

func close_peer():
	if network!=null:
		network.close()
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		network=null

func _ready():
	multiplayer.server_relay=false
	multiplayer.peer_disconnected.connect(drop)
	multiplayer.peer_connected.connect(incoming)
	multiplayer.connected_to_server.connect(hello)
	multiplayer.server_disconnected.connect(disconnected.bind("房间已关闭或连接中断"))
	multiplayer.connection_failed.connect(disconnected.bind("连接失败，请确认地址、端口和网络"))

func leave():
	if state=="leaving":return
	if role=="client" and state=="playing" and ticket!="" and network.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		# Closing ENet in the same frame can discard even a reliable leave.
		state="leaving"
		do_action.rpc_id(1,round_id,"leave",0.,0.)
		network.host.flush()
		await get_tree().create_timer(.25).timeout
		if state!="leaving":return
	clear()

func clear():
	role="off"
	team=false
	first=1
	state="home"
	close_peer()
	ticket=""
	resuming=false
	motion.reset()
	connections={}
	tickets={}
	reserved={}
	received_seq={}
	peers={}
	ready_list={}
	control={}
	pending={}
	last_cmd={}
	last_action={}
	local=1
	leader=0
	paused=false
	sim.actors={}
	sim.result=""
	round_id=0
	pin=""
	latest=[Vector2.ZERO,0.,0,0.]

func disconnected(msg):
	if role!="client" or state=="leaving":return
	if state=="playing" and ticket!="":
		state="reconnecting"
		reconnect_until=Time.get_ticks_msec()+GRACE_MS
		retries=0
		trace_net("interrupted rtt_ms=%d gap_ms=%d" % [rtt,Time.get_ticks_msec()-last_packet],local)
		changed.emit()
	elif state!="reconnecting":
		fail(msg)
		return
	# Delay transport replacement until outside the multiplayer callback.
	retry_at=Time.get_ticks_msec()+mini(300+retries*400,2200)

func reconnect_tick(now):
	if now>=reconnect_until:
		fail("重连超时，请确认网络后重新加入房间")
	elif retry_at>0 and now>=retry_at:
		close_peer()
		retries+=1
		retry_at=0
		connect_peer()
	elif retry_at==0 and now>deadline:
		disconnected("重试连接")

func fail(msg):
	if role=="off": return
	clear()
	kicked.emit(msg)

func host(n,dedicated=false,code="",port=PORT):
	clear()
	network=ENetMultiplayerPeer.new()
	var e=network.create_server(port,12,3)
	if e!=OK:
		clear()
		return false
	network.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer=network
	pin=code if code.length()==6 and code.is_valid_int() else str(randi_range(100000,999999))
	role="dedicated" if dedicated else "host"
	state="lobby"
	if not dedicated: add_member(1,n)
	else: print("AFTER BELL | dedicated UDP ",port," | PIN ",pin)
	return true

func practice(n,chapter=1):
	clear()
	first=chapter
	role="practice"
	peers={1:n}
	leader=1
	start()

func join(n,address,code,port=PORT):
	clear()
	role="client"
	pin=code
	username=n
	host_address=address
	host_port=port
	state="joining"
	connect_peer()

func connect_peer():
	network=ENetMultiplayerPeer.new()
	if network.create_client(host_address,host_port,3)!=OK:
		disconnected("服务器地址不可用")
		return
	network.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer=network
	deadline=Time.get_ticks_msec()+(4400 if state=="reconnecting" else 10500)

func incoming(id):
	if role in ["host","dedicated"]:
		pending[id]=Time.get_ticks_msec()+6500

func hello():
	if role=="client":
		var code=pin+"-050r"
		if state=="reconnecting":code+="|"+ticket
		else:local=multiplayer.get_unique_id()
		register.rpc_id(1,username,code)

@rpc("any_peer","call_remote","reliable")
func register(n:String,code:String):
	if role not in ["host","dedicated"]: return
	var id=multiplayer.get_remote_sender_id()
	if not pending.has(id) or connections.values().has(id): return
	var parts=code.split("|",true,1)
	if parts[0]!=pin+"-050r":
		reject.rpc_id(id,"房间号不正确")
	elif parts.size()==2:
		var slot=tickets.find_key(parts[1])
		var available=connections.has(slot) or Time.get_ticks_msec()<reserved.get(slot,0)
		if state=="playing" and slot!=null and sim.actors.has(slot) and available:
			pending.erase(id)
			var old=connections.get(slot,0)
			connections[slot]=id
			if old:network.disconnect_peer(old)
			reserved.erase(slot)
			reset_input(slot)
			send_launch(slot)
			trace_net("resumed",slot)
			sim.notice(peers[slot]+" 已重新连接")
			return
		reject.rpc_id(id,"本局已结束或重连席位已过期")
	elif state!="lobby":
		reject.rpc_id(id,"游戏进行中，请等本局结束")
	elif peers.size()>=LIMIT or peers.has(id):
		reject.rpc_id(id,"房间已满")
	else:
		pending.erase(id)
		add_member(id,n)
		return
	pending[id]=Time.get_ticks_msec()+500

@rpc("authority","call_remote","reliable")
func reject(reason:String):
	if role=="client":fail.call_deferred(reason)

func add_member(id,n):
	var short_name=n.strip_edges().replace("\n","").replace("\r","").replace("\t","").left(10)
	if short_name.is_empty(): short_name="走读生"
	var base=short_name
	var i=2
	while short_name in peers.values():
		short_name=base+"·"+str(i)
		i+=1
	if peers.is_empty(): leader=id
	connections[id]=id
	peers[id]=short_name
	ready_list[id]=false
	lobby()

func reset_input(id):
	control.erase(id)
	last_cmd.erase(id)
	received_seq.erase(id)
	last_action.erase(id)

func drop(peer):
	if role not in ["host","dedicated"]: return
	pending.erase(peer)
	var id=connections.find_key(peer)
	if id==null:return
	connections.erase(id)
	var can_retry=state=="playing" and tickets.has(id) and received_seq.get(id,1)>0
	reset_input(id)
	if can_retry:
		reserved[id]=Time.get_ticks_msec()+GRACE_MS
		trace_net("reserved",id)
		sim.notice(peers[id]+" 连接中断，等待重连")
		return
	remove_slot(id)

func remove_slot(id):
	reserved.erase(id)
	tickets.erase(id)
	connections.erase(id)
	reset_input(id)
	peers.erase(id)
	ready_list.erase(id)
	if leader==id: leader=peers.keys()[0] if peers.size()>0 else 0
	if peers.is_empty():
		state="lobby"
		sim.actors={}
	elif state=="lobby": refresh_after_drop.call_deferred()
	else:
		if state=="playing" and sim.actors.has(id):
			sim.notice(sim.actors[id].name+" 离开了学校")
			sim.return_parts(sim.actors[id])
			sim.actors.erase(id)
			sim.check()
		notify_remaining.call_deferred()

func notify_remaining():
	if state not in ["playing","end"] or role not in ["host","dedicated"]: return
	for j in peers:
		if j!=1 and connections.has(j): new_leader.rpc_id(connections[j],leader)
	changed.emit()

@rpc("authority","call_remote","reliable")
func new_leader(id):
	leader=id
	changed.emit()

func refresh_after_drop():
	if state=="lobby" and not peers.is_empty(): lobby()

func lobby():
	state="lobby"
	for id in peers:
		if id!=1: sync_lobby.rpc_id(connections[id],peers,leader,ready_list,team,first)
	changed.emit()

@rpc("authority","call_remote","reliable")
func sync_lobby(names,o,r,mode,chapter):
	ticket=""
	first=chapter
	team=mode
	peers=names
	ready_list=r
	leader=o
	state="lobby"
	changed.emit()

func chapter_next():
	if role=="client":select_chapter.rpc_id(1)
	else:choose(local)

@rpc("any_peer","call_remote","reliable")
func select_chapter():
	if role in ["host","dedicated"]:choose(sender_slot())

func choose(id):
	if state!="lobby" or id!=leader:return
	first=first%3+1
	for j in ready_list:ready_list[j]=false
	lobby()

func change_mode():
	if role=="client":set_mode.rpc_id(1,not team)
	else:update_mode(local,not team)

@rpc("any_peer","call_remote","reliable")
func set_mode(mode:bool):
	if role in ["host","dedicated"]:update_mode(sender_slot(),mode)

func update_mode(id,mode):
	if state=="lobby" and id==leader:
		team=mode
		for j in ready_list:ready_list[j]=false
		lobby()

func can_start():
	if peers.size()<2: return false
	for id in peers:
		if id!=leader and not ready_list[id]: return false
	return true

func request():
	if role=="client": toggle.rpc_id(1)
	else: click(local)

@rpc("any_peer","call_remote","reliable")
func toggle():
	if role in ["host","dedicated"]:
		click(sender_slot())

func click(id):
	if not peers.has(id): return
	if state=="lobby":
		if leader==id and can_start():
			start()
		elif leader!=id:
			ready_list[id]=not ready_list[id]
			lobby()
	elif state=="end" and id==leader:
		if role=="practice": start()
		else:
			for j in peers: ready_list[j]=false
			lobby()

func start():
	state="playing"
	paused=false
	round_id+=1
	control={}
	last_cmd={}
	last_action={}
	sim.start(peers,role=="practice",team,first)
	delivered=0
	revision=-1
	tickets={}
	received_seq={}
	for id in peers:
		if id!=1:
			tickets[id]=Crypto.new().generate_random_bytes(24).hex_encode()
			send_launch(id)
	latest=[Vector2.ZERO,sim.actors[local].yaw if sim.actors.has(local) else 0.,0,0.]
	start_n+=1
	begun.emit()

func send_launch(id):
	# The private extension travels only to this player, never in sim.pack().
	var data=sim.pack()
	data.append([id,tickets[id],leader,team,first])
	launch.rpc_id(connections[id],round_id,data)

@rpc("authority","call_remote","reliable")
func launch(num,s):
	resuming=state=="reconnecting"
	if s.size()>5:
		local=s[5][0]
		ticket=s[5][1]
		leader=s[5][2]
		team=s[5][3]
		first=s[5][4]
	retry_at=0
	last_snapshot=-1
	last_packet=Time.get_ticks_msec()
	gap_window=last_packet
	max_gap_ms=0
	gap_ms=0
	rtt=0
	motion.reset()
	round_id=num
	state="playing"
	sim.tour=false
	sim.solo=false
	sim.unpack(s)
	if resuming:trace_net("resumed attempts=%d" % retries,local)
	latest=[Vector2.ZERO,sim.actors[local].yaw,0,sim.actors[local].pitch]
	begun.emit()

@rpc("authority","call_remote","unreliable_ordered",1)
func snapshot(num,tick,s):
	accept_frame(num,tick,s)

# Put key transitions on the same ordered channel as launch and ending.
# A retransmitted keyframe must never rewind a later movement frame.
@rpc("authority","call_remote","reliable")
func keyframe(num,tick,s):
	accept_frame(num,tick,s)

func accept_frame(num,tick,s):
	if role!="client" or state!="playing" or num!=round_id or tick<=last_snapshot:return
	last_snapshot=tick
	var now=Time.get_ticks_msec()
	gap_ms=now-last_packet
	if now-gap_window>5000:
		max_gap_ms=0
		gap_window=now
	max_gap_ms=maxi(max_gap_ms,gap_ms)
	last_packet=now
	rtt=network.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	if gap_ms>350:trace_net("gap_ms=%d rtt_ms=%d" % [gap_ms,rtt],local)
	sim.apply_compact(s)
	# Older rooms do not echo input sequence numbers. Approximate in-flight
	# commands from the measured round trip instead of delaying local feedback.
	var ack=s[19] if s.size()>19 else motion.sequence-clampi(roundi(rtt*.06)+1,1,14)
	motion.receive(sim,local,tick,ack)
	frame_received.emit(tick)

@rpc("authority","call_remote","reliable")
func ending(num,s):
	if num!=round_id or state=="leaving": return
	sim.unpack(s)
	state="end"
	finished.emit()

func command(dir,yaw,flags,pitch=0.):
	latest=[dir,yaw,flags,pitch]

@rpc("any_peer","call_remote","unreliable_ordered",1)
func move_input(num:int,dir:Vector2,yaw:float,flags:int,pitch:float):
	if not is_finite(pitch):return
	if role not in ["host","dedicated"] or state!="playing" or num!=round_id: return
	var id=sender_slot()
	if not peers.has(id) or not dir.is_finite() or not is_finite(yaw) or dir.length_squared()>2.5: return
	control[id]=[dir.limit_length(),wrapf(yaw,-PI,PI),flags&31,clampf(pitch,-1.3,1.25)]
	last_cmd[id]=frame
	received_seq[id]=maxi(0,flags>>5)

func act(what):
	if state!="playing": return
	if role=="client": do_action.rpc_id(1,round_id,what,latest[1],latest[3])
	else: perform(local,what,latest[1],latest[3])

@rpc("any_peer","call_remote","reliable")
func do_action(num:int,what:String,yaw:float,pitch:float):
	if not is_finite(pitch):return
	if role not in ["host","dedicated"] or state!="playing" or round_id!=num or not is_finite(yaw): return
	if what=="leave":
		var slot=sender_slot()
		if slot!=null:remove_slot(slot)
		return
	perform(sender_slot(),what,wrapf(yaw,-PI,PI),clampf(pitch,-1.3,1.25))

func perform(id,what,yaw,pitch):
	if not peers.has(id) or what.length()>8:return
	var dial=what.begins_with("tune") and what.substr(4).is_valid_int() and int(what.substr(4)) in range(880,1081)
	if not dial and what not in ["reload","torch","three","four","key1","key2","key3","key4","key5","key6","key7","key8","attack","lamp","use","jump","counter","slam","flash","confirm","flip0","flip1","flip2","up0","up1","up2","dn0","dn1","dn2","close","one","two","item","fake","ring","call"]: return
	var recent=last_action.get(id,[-99,""])
	if frame-recent[0]<2 and recent[1]==what:return
	last_action[id]=[frame,what]
	if sim.actors[id].wind>0:return
	sim.actors[id].yaw=yaw
	sim.actors[id].pitch=pitch
	sim.action(id,what)

func _physics_process(dt):
	frame+=1
	var now=Time.get_ticks_msec()
	if state=="reconnecting":
		reconnect_tick(now)
		return
	for id in reserved.keys():
		if now>=reserved[id]:
			trace_net("expired",id)
			remove_slot(id)
	if state=="joining" and Time.get_ticks_msec()>deadline:
		fail("等待超时，请检查地址和 UDP 端口")
		return
	for id in pending.keys():
		if Time.get_ticks_msec()>pending[id]:
			pending.erase(id)
			network.disconnect_peer(id)
	if state!="playing" or paused: return
	if role=="client":
		var age=now-last_packet
		if age>STALL_MS and ticket!="":
			disconnected("长时间未收到游戏状态")
			return
		motion.advance(sim,local,latest,dt,age)
		if motion.should_send(latest):
			# Low five bits are the original buttons. Old servers mask the rest.
			move_input.rpc_id(1,round_id,latest[0],latest[1],latest[2]|(motion.sequence<<5),latest[3])
		return
	if role!="dedicated": control[1]=latest
	for id in last_cmd:
		if frame-last_cmd[id]>20: control.erase(id)
	sim.step(dt,control)
	if sim.result!="":
		for id in reserved.keys():remove_slot(id)
		if peers.is_empty():return
		state="end"
		for j in peers:
			if j!=1: ending.rpc_id(connections[j],round_id,sim.pack())
		finished.emit()
	elif role!="practice" and frame%3==0 and peers.size()>int(role=="host"):
		var state_packet=sim.compact(false)
		var cues=[]
		if sim.stamp>delivered:
			for event in sim.notes:
				if event[0]>delivered:cues.append(event)
			delivered=sim.stamp
		for j in connections:
			if j==1:continue
			var dest=connections[j]
			if sim.revision!=revision: world_update.rpc_id(dest,round_id,sim.extras())
			if not cues.is_empty():play_events.rpc_id(dest,round_id,cues)
			# Include held ticks simulated since this command arrived.
			var packet=state_packet.duplicate()
			var ack=received_seq.get(j,0)
			if ack>0:ack+=clampi(frame-last_cmd[j]-1,0,19)
			packet.append(ack)
			if frame%15==0 or not cues.is_empty() or sim.revision!=revision:
				keyframe.rpc_id(dest,round_id,frame,packet)
			else:
				snapshot.rpc_id(dest,round_id,frame,packet)
		revision=sim.revision

@rpc("authority","call_remote","reliable")
func world_update(num,a):
	if num==round_id:sim.apply_extras(a)

@rpc("authority","call_remote","reliable")
func play_events(num,items):
	if num!=round_id or state!="playing":return
	sim.notes.append_array(items)
	while sim.notes.size()>12:sim.notes.pop_front()
