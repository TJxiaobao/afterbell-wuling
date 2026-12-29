extends Node
var tracks=[]
var clips={}
var chase=0.
var threat=0.
var alerted=false
var broadcast
var root
var timer=0.
var pulse=0.
var gasp=0.
var hum
var radio
var station
var wail
var drone
var last_dial=-1
var weep_time=0.
var lure_cue=4.5
func setup(game):
	root=game
	for name in ["BGM","HallSFX","Behind"]:
		AudioServer.add_bus()
		var idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,name)
		if name!="BGM":
			var fx=AudioEffectReverb.new()
			fx.room_size=.72
			fx.wet=.28
			fx.damping=.45
			AudioServer.add_bus_effect(idx,fx)
		if name=="Behind":
			var filter=AudioEffectLowPassFilter.new()
			filter.cutoff_hz=1300
			AudioServer.add_bus_effect(idx,filter)
	for k in ['chalk','sigh','short_static','ear_ring','barricade_drop', 'barricade_smash', 'bell', 'blink_glitch', 'bone_sprain', 'boot', 'breaker', 'click', 'dial_tick', 'door_slam_stun', 'drawer_slide', 'faucet_blood', 'gasp', 'ghost_hum_tail', 'glass_crunch', 'good', 'grab_scare', 'here', 'hum', 'interference', 'jump', 'land', 'lever', 'locked', 'locker_in', 'locker_out', 'mimic', 'music_box_lullaby', 'open', 'piano_note_1', 'piano_note_2', 'piano_note_3', 'piano_note_4', 'piano_note_5', 'piano_note_6', 'piano_note_7', 'piano_note_8', 'pop', 'pulse', 'radio_tune_static', 'radio_voice_994', 'roll', 'roll_land', 'shut', 'shutter_flash', 'spot', 'stairs', 'step', 'step2', 'step3', 'step4', 'strike', 'talisman_burn', 'trip', 'wait', 'weep', 'windup', 'wire']:
		clips[k]=load("res://sfx/"+k+".wav")
	for k in ["menu","explore","suspense","chase"]:
		var a=AudioStreamPlayer.new()
		a.bus="BGM"
		add_child(a)
		a.stream=load("res://sfx/bgm_"+k+".wav")
		a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		a.stream.loop_end=roundi(a.stream.get_length()*a.stream.mix_rate)
		a.volume_db=-62
		tracks.append(a)
		a.tree_exiting.connect(release_player.bind(a), CONNECT_ONE_SHOT)
		a.play()
	radio=bed("interference")
	station=bed("radio_tune_static")
	wail=bed("weep")
	drone=bed("hum",true)
func bed(k,positional=false):
	var a=AudioStreamPlayer3D.new() if positional else AudioStreamPlayer.new()
	if positional:
		root.school.add_child(a)
		a.unit_size=4.
		a.max_distance=18.
	else:add_child(a)
	a.stream=clips[k].duplicate()
	a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	a.stream.loop_end=roundi(a.stream.get_length()*a.stream.mix_rate)
	a.volume_db=-80.
	a.add_to_group("school_sounds")
	a.tree_exiting.connect(release_player.bind(a),CONNECT_ONE_SHOT)
	a.play()
	return a

func interference(menu,d):
	var p=root.sim.actors.get(root.room.local)
	var in_room=not menu and p!=null
	var scanning=in_room and p.panel==10 and not root.sim.tuned
	var strength=clampf((16.-d)/13.,0.,1.) if in_room and not p.g else 0.
	var freq=root.sim.frequency
	var dist=absf(994.-freq)
	station.volume_db=-8.-13.*exp(-dist*.15) if scanning else -80.
	station.pitch_scale=.65+float(freq-880)/280.
	wail.volume_db=-11.-minf(69.,absf(freq-964)*1.85) if scanning else -80.
	if scanning and freq!=last_dial:
		play("dial_tick",-19,.7+.004*(freq-880))
		last_dial=freq
	radio.volume_db=linear_to_db(maxf(.0001,.65*pow(strength,1.42)))
	drone.volume_db=linear_to_db(maxf(.0001,.53*strength))
	if strength>0:
		var near=INF
		for tube in root.school.lamps:
			var at=tube[0].position
			var delta=at.distance_to(root.school.cam.position)
			if delta<near:
				near=delta
				drone.position=at
		drone.pitch_scale=1.+.32*strength+.08*sin(root.school.t*44.)
	if in_room and root.sim.phantom>0 and root.sim.vision==0:
		if weep_time<=0:
			var loc=root.sim.phantom_pos
			play("weep",-4,1.,Vector2(loc.x,loc.z),int(loc.y))
			weep_time=5.5
	else:weep_time=0.
func release_player(a):
	a.stop()
	a.stream=null

func stop():
	for a in tracks:
		if is_instance_valid(a):a.stop()
	# One-shots also run on positional players under the school scene.
	for player in get_tree().get_nodes_in_group("school_sounds"):
		if is_instance_valid(player):player.stop()
func play(k,db=0.,rate=1.,v=null,f=0):
	if root.exiting or not clips.has(k) or root.quiet or root.photo!="":return
	if k=="radio_voice_994" and is_instance_valid(broadcast):broadcast.stop()
	var a
	if v==null or k in ["bell","radio_voice_994","breaker"]:
		a=AudioStreamPlayer.new()
		add_child(a)
		a.bus="HallSFX" if k!="pulse" else "Master"
	else:
		a=AudioStreamPlayer3D.new()
		root.school.add_child(a)
		a.position=root.school.pt(v,1.14+4.*f)
		a.unit_size=4.8
		a.max_distance=26.
		if k in ["sigh","mimic","wait","here","music_box_lullaby","weep","blink_glitch"]:a.unit_size=10.
		a.bus="HallSFX"
		if root.sim.actors.has(root.room.local):
			var p=root.sim.actors[root.room.local]
			if p.f!=f or not root.sim.visible(v,p.v,f):a.bus="Behind"
	a.add_to_group("school_sounds")
	a.tree_exiting.connect(release_player.bind(a), CONNECT_ONE_SHOT)
	if k=="radio_voice_994":broadcast=a
	a.stream=clips[k]
	a.volume_db=db
	a.pitch_scale=rate
	a.finished.connect(a.queue_free)
	a.play()
func mix_tracks(dt,menu,d=50.,seen=false,panic=0.,hush=false,injury=false):
	interference(menu,d)
	weep_time-=dt
	chase=maxf(0,chase-dt) if root.sim.ghost_active() else 0.
	if seen:
		if chase<=0.:play("spot",-8)
		chase=5.
	if menu:
		chase=0.
		if is_instance_valid(broadcast) and broadcast.playing:broadcast.stop()
	var weights=[.71,0.,0.,0.] if menu else [0.,.82,clampf((18.-d)/10.,0.,1.)*.87,.78 if chase>0. else 0.]
	for i in range(4):
		var a=tracks[i]
		if not menu and (root.sim.broadcast>0 or root.sim.water>0):weights[i]*=.38
		var db=linear_to_db(maxf(weights[i],.00015))
		a.volume_db=move_toward(a.volume_db,db,dt*(81. if db>a.volume_db else 30.))
	if menu:return
	timer-=dt
	pulse-=dt
	gasp-=dt
	lure_cue-=dt
	if lure_cue<=0. and not root.sim.tour:
		var s=root.sim
		if s.chapter==1 and s.tripped and s.class_key and not s.washed:
			play("faucet_blood",-19,1.34,s.SINK,0)
			lure_cue=5.4
		elif s.chapter==2 and s.repaired()==2 and s.tape and not s.tuned:
			play("short_static",-17,.94,s.RADIO,0)
			lure_cue=4.6
		elif s.chapter==3 and not s.letter and not s.power:
			play("piano_note_"+str(s.motif[0]),-17,.98,s.PIANO,1)
			lure_cue=9.2
		else:
			lure_cue=3.5
	if timer<=0.:
		timer=4.2
		var lamp=root.school.lamps.pick_random()[0]
		play("hum",-15,1.,Vector2(lamp.position.x,lamp.position.z),int(lamp.position.y>4.))
	if pulse<=0. and (d<10. or panic>.4):
		play("pulse",-28. if hush else -8.-d*.48, .79 if hush else 1.+.3*panic)
		pulse=.91-.29*panic
	if not hush and gasp<=0. and (injury or panic>.64):
		play("gasp",-8 if injury else -15,1.)
		gasp=2.35
