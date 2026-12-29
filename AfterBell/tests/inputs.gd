extends SceneTree
# Drive the same input handlers, pick coordinates and materials used by the graphical game.
var game
var player
var bad=0
func verify(condition,label):
	if not condition:
		print("FAIL ",label)
		bad+=1
func _initialize():run.call_deferred()
func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	game._input(e)
func click(pos,button=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.position=pos
	e.button_index=button
	game._input(e)
func wait_input():
	for i in 4:await physics_frame
	await process_frame
	# A test window may lose focus while the desktop is in use. Exercise the ordinary Resume path.
	if game.paused:
		game.resume()
		game.room.paused=true
		await process_frame

func material_check(node):
	for obj in node.find_children("*","MeshInstance3D",true,false):
		for idx in obj.mesh.get_surface_count():
			var m=obj.mesh.surface_get_material(idx)
			verify(m.albedo_texture!=null and m.normal_enabled and m.normal_texture!=null and m.roughness_texture!=null,"PBR "+obj.name)

func run():
	create_timer(24.).timeout.connect(func():print("FAIL input timeout");quit(1))
	game=load("res://game.tscn").instantiate()
	root.add_child(game)
	game.solo()
	var sim=game.sim
	var school=game.school
	player=sim.actors[1]
	await wait_input()
	game.room.paused=true
	# The simulation stays stationary between actions, but the scene, input and rendering run normally.
	key(KEY_E)
	await wait_input()
	verify(player.panel==9 and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"book")
	click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	await wait_input()
	game.pitch=-.68
	key(KEY_E)
	await wait_input()
	verify(player.panel==7,"dial")
	var old=sim.wheels[0]
	var dial_pt=game.drawing.get_global_transform_with_canvas()*Vector2(573,367)
	await wait_input()
	click(dial_pt)
	verify(sim.wheels[0]==(old+1)%10,"dial up")
	await wait_input()
	click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	await wait_input()
	key(KEY_SPACE)
	verify(player.vy>6.8,"jump key")
	player.vy=0.
	sim.unlocked=true
	sim.trip()
	await wait_input()
	verify(not game.player_mesh[-1].visible and game.ambient.chase==0.,"dormant after trip")
	player.v=Vector2(-9.35,-7.12)
	player.yaw=-PI/2
	player.pitch=0.
	sim.hazard(1,player)
	await wait_input()
	verify(school.phantom_body.visible and not game.player_mesh[-1].visible,"glimpse only")
	sim.systems(1.11)
	player.v=Vector2(25.,-19.5)
	sim.class_key=true
	game.yaw=0.
	key(KEY_E)
	sim.systems(1.8)
	await wait_input()
	verify(school.mirror_image.visible and not school.mirror_lamp.visible and not school.torch.visible and not game.player_mesh[-1].visible,"sink blackout")
	sim.systems(.36)
	await wait_input()
	verify(school.mirror_lamp.visible and school.torch.visible and school.phantom_body.visible,"mirror reflection")
	sim.systems(.41)
	sim.advance(2)
	sim.boxes[4]=0.
	sim.stock[4]=1
	sim.volts[4]=[110,165,110]
	player.v=Vector2(0,19.95)
	player.yaw=0.
	game.yaw=PI
	key(KEY_E)
	await wait_input()
	verify(player.panel==4,"panel")
	for j in [0,2,3]:
		var lever=school.lever_nodes[4][j][0]
		var pos=school.cam.unproject_position(lever.to_global(Vector3(0,0,.14)))
		click(pos)
		await wait_input()
	verify(sim.boxes[4]==6. and player.panel<0 and sim.voltage(4)==220,"lever pick and commit")
	player.film=3
	player.slots[1]=3
	var b=sim.actors[-1]
	material_check(school.viewmodel)
	var student=school.body(false,1)
	material_check(student.get_child(0))
	var night=game.player_mesh[-1]
	material_check(night.get_child(0))
	for node in ["Hips","Torso","Head","ArmL","ForearmL","ArmR","ForearmR","LegL","CalfL","LegR","CalfR","Hem0","Hem1","Hem2","DeadEye","Tresses"]:
		verify(night.find_child(node,true,false)!=null,"joint "+node)
	for node in ["Palm","Index","Middle","Ring","Little","Thumb"]:
		verify(school.viewmodel.find_child(node,true,false)!=null,"digit "+node)
	verify(school.world.ambient_light_energy==.016 or is_equal_approx(school.world.ambient_light_energy,.016),"blackout")
	verify(is_equal_approx(school.world.volumetric_fog_ambient_inject,0.) and is_equal_approx(school.glow.omni_range,.95),"no fog or glow wash")
	verify(is_equal_approx(school.torch.light_energy,7.2) and school.torch.spot_angle==22. and school.torch.shadow_enabled,"spotlight")
	verify(not night.visible and not school.phantom_body.visible,"investigation without pursuit")
	player.battery=.1
	await wait_input()
	verify(school.torch.light_energy<4.,"weak torch")
	key(KEY_R)
	await wait_input()
	verify(player.battery==1. and player.cells==1,"R")
	key(KEY_1)
	await wait_input()
	verify(school.held==1 and school.equipment[1].visible and not school.torch.visible and not player.light,"camera stows torch")
	key(KEY_F)
	await wait_input()
	verify(school.held==0 and school.equipment[0].visible and school.torch.visible and player.light,"F restores torch")
	player.panel=10
	sim.inserted=true
	await wait_input()
	var coord=game.drawing.get_global_transform_with_canvas()
	click(coord*Vector2(340+3.8*100,394))
	await wait_input()
	verify(sim.frequency==980,"radio click")
	var move=InputEventMouseMotion.new()
	move.position=coord*Vector2(340+3.8*114,395)
	game._input(move)
	await wait_input()
	verify(sim.tuned and sim.frequency==994,"drag and lock")
	key(KEY_ESCAPE)
	await wait_input()
	verify(player.panel==-1 and not game.paused,"escape tuning")
	sim.systems(15.6)
	await wait_input()
	verify(night.visible and sim.manifest==20.,"first materialization")
	b.v=player.v+Vector2(0.,1.1)
	b.yaw=0.
	sim.grab(b,player)
	await wait_input()
	verify(school.drops.has(1) and school.cam.fov<48.,"drop and locked head")
	click(Vector2(720,450))
	await wait_input()
	verify(not sim.ghost_active() and b.mist>0 and player.grabbed==0. and player.film==2,"counter click")
	verify(not school.drops.has(1),"retrieve torch")
	verify(not night.visible and school.afterimage.emitting,"smoke after counter")
	sim.advance(3)
	player.f=1
	player.v=Vector2(3.,-16.)
	player.panel=11
	await wait_input()
	for n in sim.motif:
		click(coord*Vector2(333+(n-.5)*97,586))
		await wait_input()
	verify(sim.letter and player.panel==17,"eight keys")
	verify(school.phantom_body.visible and not game.screen.visible and not night.visible,"gaze before letter")
	sim.systems(1.01)
	await wait_input()
	verify(game.screen.visible and player.panel==17 and not school.phantom_body.visible,"letter not obscured")
	key(KEY_ESCAPE)
	player.v=Vector2(14,-20)
	game.yaw=0.
	key(KEY_E)
	await wait_input()
	verify(sim.swiped and not night.visible,"fuse quiet")
	key(KEY_E)
	await wait_input()
	var first=school.signal_lights[0][0][1].light_color
	sim.clock-=.68
	await wait_input()
	verify(night.visible and sim.power and school.signal_lights[0][0][1].light_color!=first,"finale red and green")
	game.ambient.interference(false,16.)
	var far=game.ambient.radio.volume_db
	game.ambient.interference(false,4.)
	verify(game.ambient.radio.volume_db>far+30.,"interference")
	print("INPUT & PBR ", "PASS" if bad==0 else "FAIL")
	game.ambient.stop()
	game.room.clear()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await create_timer(.23).timeout
	quit(0 if bad==0 else 1)
