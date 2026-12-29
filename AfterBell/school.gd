extends Node3D
const Rules=preload("res://rules.gd")
const INK=preload("res://fonts/ink.ttf")
var geo
var cube
var rng = RandomNumberGenerator.new()
var doors=[]
var fuses=[]
var lamps=[]
var signs=[]
var torch
var world
var glow
var cam
var prop
var gate
var mats={}
var room_names=[]
var t=0.0
var hud_font
var current
var fans=[]
var hand
var nodes={}
var drawers=[]
var fixtures=[]
var iron_gate
var side_gate
var fill
var equipment=[]
var shutters=[]
var spark=[]
var shadows=[]
var items=["camera","talisman","music_box","gauze","cell"]
var fire_door
var stair_gates=[]
var minute_hand
var drip=[]
var portrait
var fog_words
var basin_water
var waterfall
var mirror_line
var mirror_image
var mirror_lamp
var mirror_smoke
var phantom_parts=[]
var phantom_body
var black_mist
var afterimage
var ash
var hand_key
var key_light
var ember
var playing_box
var ripples=[]
var dawn=false
var morning
var cover
var secret
var clothes=[]
var shards=[]
var spares=[]
var night_lights=[]
var rain
var viewmodel
var held=-99
var lamp_off=false
var axes
var mat_cache={}
var flashlight_mesh
var lobby_ghost
var study_fill
var was_tripped=false
var trip_fade=0.
var torch_warm=1.

func pt(v,y):
	return Vector3(v.x,y,v.y)

func box(x,y,z,w,h,d,col,k=3,e=0.0,ang=0.0):
	var center=Vector3(x,y,z)
	var size=Vector3(w,h,d)
	var rot=Basis(Vector3.UP,ang)
	geo.set_color(Color(col))
	geo.set_uv(Vector2(k,e))
	for idx in cube[Mesh.ARRAY_INDEX]:
		geo.set_normal(rot*cube[Mesh.ARRAY_NORMAL][idx])
		geo.add_vertex(center+rot*(cube[Mesh.ARRAY_VERTEX][idx]*size))

func mat(col,e=0.0):
	var key=str(col)+"/"+str(e)
	if not mats.has(key):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(col)
		m.roughness=0.65
		if e>0:
			m.emission_enabled=true
			m.emission=Color(col)
			m.emission_energy_multiplier=e
		mats[key]=m
	return mats[key]

func mesh(parent,shape,v,col,e=0.0):
	var a=MeshInstance3D.new()
	a.mesh=shape
	a.material_override=mat(col,e)
	parent.add_child(a)
	a.position=v
	return a

func block(parent,v,size,col,e=0.0):
	var m=BoxMesh.new()
	m.size=size
	return mesh(parent,m,v,col,e)

func cylinder(parent,v,r,r2,h,col,e=0.0):
	var m=CylinderMesh.new()
	m.height=h
	m.top_radius=r
	m.bottom_radius=r2
	m.radial_segments=14
	m.rings=1
	return mesh(parent,m,v,col,e)

func sphere(parent,v,sz,col,e=0.0):
	var m=SphereMesh.new()
	m.height=2
	m.radius=1
	m.radial_segments=14
	m.rings=9
	var b=mesh(parent,m,v,col,e)
	b.scale=sz
	return b

func pivot(parent,pos):
	var b=Node3D.new()
	parent.add_child(b)
	b.position=pos
	return b

func words(txt,pos,rot,px,col,brush=false,lit=false):
	var a=Label3D.new()
	add_child(a)
	a.font=INK if brush else hud_font
	a.text=txt
	a.pixel_size=px/72.0
	a.font_size=72
	a.outline_size=0
	a.modulate=Color(col)
	a.double_sided=false
	a.shaded=not lit
	a.rotation.y=rot
	a.position=pos
	a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	a.alpha_cut=Label3D.ALPHA_CUT_DISABLED
	return a

func omni(v,color,energy,r,shadow=false):
	var m=OmniLight3D.new()
	m.light_color=Color(color)
	m.light_energy=energy
	m.omni_range=r
	m.omni_attenuation=1.25
	m.shadow_enabled=shadow
	m.light_specular=0.62
	m.light_volumetric_fog_energy=0.
	add_child(m)
	m.position=v
	return m

func setup(sim,font):
	current=sim
	hud_font=font
	rng.seed=7221
	var en=WorldEnvironment.new()
	add_child(en)
	world=Environment.new()
	en.environment=world
	world.background_mode=Environment.BG_COLOR
	world.background_color=Color("0c191f")
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("14191c")
	world.ambient_light_energy=0.016
	world.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	world.tonemap_exposure=1.0
	world.fog_enabled=true
	world.fog_light_color=Color("080b0d")
	world.fog_light_energy=0.05
	world.fog_density=0.015
	world.ssao_enabled=true
	world.ssao_radius=1.1
	world.ssao_intensity=2.8
	world.glow_enabled=true
	world.glow_intensity=1.12
	world.glow_bloom=0.07
	world.glow_hdr_threshold=1.1
	geo=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	cube=BoxMesh.new().surface_get_arrays(0)
	world.volumetric_fog_enabled=true
	world.volumetric_fog_density=.026
	world.volumetric_fog_albedo=Color("a3acb0")
	world.volumetric_fog_length=31.
	world.volumetric_fog_ambient_inject=0.0
	world.volumetric_fog_sky_affect=0.
	world.background_color=Color("030708")
	build()
	var m=ShaderMaterial.new()
	m.shader=preload("res://school.gdshader")
	var kinds={"floor":"terrazzo","wall":"school_wall","wood":"aged_wood","steel":"painted_metal"}
	for k in kinds:
		for ext in ["c","r","n"]:
			m.set_shader_parameter(k+"_"+ext,load("res://assets/tex/"+kinds[k]+("" if ext=="c" else "_"+ext)+".png"))
	geo.set_material(m)
	geo.index()
	var school=MeshInstance3D.new()
	school.mesh=geo.commit()
	add_child(school)
	geo=null
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.028
	cam.far=102
	cam.fov=70
	cam.current=true
	torch=spot(cam,Vector3(.204,-.146,-.126),"ffe6b3",7.2,25.,22.,true)
	torch.light_cull_mask=1
	torch.spot_angle_attenuation=1.11
	torch.light_volumetric_fog_energy=1.55
	fill=spot(cam,Vector3(.194,-.14,-.126),"ffe6b3",.85,12.,46.,true)
	fill.light_cull_mask=1
	fill.light_volumetric_fog_energy=.35
	glow=omni(Vector3.ZERO,"dee4fa",.03,.95)
	glow.light_cull_mask=1
	study_fill=omni(Vector3(-14.,2.45,-15.6),"c4dcd3",.54,8.6)
	study_fill.visible=false
	hand=pivot(cam,Vector3(.288,-.218,-.395))
	hand.scale=Vector3.ONE*.43725
	viewmodel=model("glove",Vector3.ZERO,0.,hand)
	for item in ["torch"]+items:
		var o=model(item,Vector3.ZERO,0.,hand)
		if item=="camera":
			o.position=Vector3(-.088,.042,-.042)
			o.rotation=Vector3(-.08,-.51,.02)
		if item=="talisman":o.position=Vector3(-.073,.04,-.066)
		if item=="music_box":
			o.position=Vector3(-.065,.053,-.047)
			o.rotation.x=.23
		if item=="gauze":o.position=Vector3(-.061,.058,-.045)
		equipment.append(o)
	ember=dust(hand,Vector3(-.069,.09,-.033),true)
	ember.emitting=false
	key_light=omni(Vector3.ZERO,"d9e4ed",.37,.64)
	key_light.reparent(cam,false)
	key_light.position=Vector3(.088,.08,-.22)
	key_light.light_cull_mask=2
	for key in ["Thumb","Index","Middle","Ring","Little"]:hand_joints[key]=viewmodel.find_child(key,true,false)
	for item in hand.find_children("*","MeshInstance3D",true,false):
		item.layers=2
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lobby_ghost=body(true,0)
	phantom_body=body(true,0)
	phantom_body.visible=false
	phantom_parts=phantom_body.find_children("*","MeshInstance3D",true,false)
	# A shallow reflection in the existing silvered mirror. The full-size body
	# stays behind the player, so turning around also reveals the apparition.
	mirror_image=model("watchman",Vector3(24.14,1.09,-21.575),PI)
	mirror_image.scale=Vector3(.56,.56,.14)
	mirror_image.find_child("DeadEye",true,false).visible=false
	mirror_image.visible=false
	mirror_smoke=dust(self,Vector3(24.14,1.78,-21.445),false,true)
	mirror_smoke.scale=Vector3.ONE*.47
	mirror_lamp=omni(Vector3(24.91,2.69,-20.92),"c7d6cf",.37,2.8)
	mirror_lamp.visible=false
	black_mist=dust(self,Vector3.ZERO,false,true)
	afterimage=dust(self,Vector3.ZERO,false,true)
	playing_box=model("music_box",Vector3.ZERO)
	playing_box.scale=Vector3.ONE*1.45
	for j in 3:
		var ring=TorusMesh.new()
		ring.inner_radius=.95
		ring.outer_radius=1.
		ring.rings=36
		var n=mesh(self,ring,Vector3.ZERO,"8cb3a6",.47)
		ripples.append(n)
	morning=DirectionalLight3D.new()
	add_child(morning)
	morning.rotation=Vector3(-.37,1.14,0)
	morning.light_color=Color("ffcf98")
	morning.light_energy=3.25
	morning.shadow_enabled=true
	morning.visible=false
	lobby_ghost.rotation.y=PI/2
	rain=GPUParticles3D.new()
	rain.amount=1500
	rain.lifetime=1.25
	rain.visibility_aabb=AABB(Vector3(-19,-16,-7),Vector3(38,20,14))
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(18,1.,4.89)
	pm.direction=Vector3(.04,-1.,0)
	pm.initial_velocity_min=8.
	pm.initial_velocity_max=10.5
	pm.spread=4.
	rain.process_material=pm
	var bead=BoxMesh.new()
	bead.size=Vector3(.008,.128,.008)
	bead.material=mat("435c68",.55)
	rain.draw_pass_1=bead
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	rain.position=Vector3(0,8,0)

func texture_character(n):
	var surfaces={"U":"uniform_fabric","S":"skin_hand","D":"wraith_dress","G":"glove","H":"hair","C":"cuff","N":"nail"}
	for obj in n.find_children("*","MeshInstance3D",true,false):
		for j in obj.mesh.get_surface_count():
			var material=obj.mesh.surface_get_material(j)
			if material.albedo_texture!=null:continue
			var suffix=material.resource_name.trim_prefix("pigment_").substr(6)
			var path="res://assets/tex/"+surfaces.get(suffix,"hardware")
			material.albedo_texture=load(path+".png")
			material.normal_texture=load(path+"_n.png")
			material.normal_enabled=true
			material.normal_scale=.57 if suffix in ["S","U","N"] else .85
			material.roughness_texture=load(path+"_r.png")
			material.roughness=1.
			if suffix=="H":material.metallic_specular=.107
			if suffix=="D":material.albedo_color=Color("c0c6c4")
			material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED

func dress_props(n):
	# The imported meshes share materials, so set up each pigment just once.
	for part in n.find_children("*","MeshInstance3D",true,false):
		for surface in range(part.mesh.get_surface_count()):
			var m=part.mesh.surface_get_material(surface)
			if m==null or m.albedo_texture!=null:continue
			var color=m.resource_name.trim_prefix("pigment_")
			var metal=color in ["41504bm","5b6961m","50564em","626860m","747c72m"]
			if not metal and color not in ["895332","906041","986137","6c4734","744326","81482c","a46d45"]:continue
			var base="res://assets/tex/"+("painted_metal" if metal else "aged_wood")
			m.albedo_color=Color("beb9ab" if metal else ("fff1dc" if color=="986137" else "d9c8bb"))
			m.albedo_texture=load(base+".png")
			m.normal_enabled=true
			m.normal_texture=load(base+"_n.png")
			m.normal_scale=.44
			m.roughness_texture=load(base+"_r.png")
			m.roughness=1.
			m.uv1_triplanar=true
			m.uv1_scale=Vector3(.68,.68,.68)
			if metal:m.metallic=.52

func model(k,pos,ang=0.,parent=null):
	if not nodes.has(k):nodes[k]=load("res://assets/models/"+k+".glb")
	var n=nodes[k].instantiate()
	if k in ["student","watchman","glove","wet_shirt","music_box","talisman","torch","camera","passcard","key","lockbox"]:texture_character(n)
	if k in ["study_desk","chair","lectern","desk","drawer","shelf","crt","console","stall","locker","relay","fuse_box","shutter_gate","easel"]:dress_props(n)
	if parent==null:parent=self
	parent.add_child(n)
	n.position=pos
	n.rotation.y=ang
	return n
func spot(parent,pos,col,energy,r,angle,sh):
	var a=SpotLight3D.new()
	parent.add_child(a)
	a.position=pos
	a.light_color=Color(col)
	a.light_energy=energy
	a.spot_range=r
	a.spot_angle=angle
	a.spot_attenuation=1.13
	a.light_specular=.6
	a.shadow_enabled=sh
	a.shadow_bias=.047
	a.shadow_blur=1.55
	a.light_volumetric_fog_energy=0.
	return a
func tube(x,y,z,on=true):
	box(x,y+.118,z,2.03,.121,.398,"454a46",6)
	var tubes=[]
	for j in [-1,1]:tubes.append(block(self,Vector3(x,y,z+j*.106),Vector3(1.86,.045,.065),"c7dfd3",3.5))
	var a=omni(Vector3(x,y-.23,z),"c4ebd8",1.16,6.87)
	a.light_volumetric_fog_energy=0.
	lamps.append([a,on,tubes])

func build():
	# Holes in the upper slab follow the footprints of the two switchbacks.
	box(0,-.102,0,58.2,.2,44.3,"a2a598",1)
	box(0,3.934,-13.53,42.8,.13,17.06,"9b9287",1)
	box(0,7.99,-13.5,58,.18,17.,"767467")
	box(0,4.,13.5,58,.18,17.,"79786e")
	for a in [-1,1]:
		box(25.15*a,3.935,-14.,7.72,.13,16.,"968d80",1)
		box(23.5*a,4.,4.,11.,.14,2.,"857e76")
		box(19.65*a,4.,-.99,3.4,.14,8.01,"857e76")
		for f in [0,1]:
			box(a*26.5,4*f+2.,-22.,5.1,4.,.24,"cdc1ad",0)
			if f:
				box(a*28.9,6.,-.98,.23,4.,8.12,"baa786",0)
				box(a*25.,6.,3.1,7.8,4.,.16,"baa786",0)
				box(a*25.,7.99,-1.,8.,.15,8.1,"79786e")
		stairs(a)
		for i in range(7):
			var x=-18.+i*6.
			box(x,3.62,5*a,.31,.76,.31,"797a6c")
			if a<0:box(x,7.61,5*a,.25,.78,.25,"74786f")
	for entry in current.decor:
		var f=entry[0]
		var k=entry[1]
		var r=entry[2]
		var c=r.get_center()
		var h=entry[3]
		var y=f*4.
		var v=pt(c,y)
		var x=c.x
		var z=c.y
		var a=PI if z>0 else 0.
		if k=="drawer" and absf(z)<11:a+=PI
		match k:
			"wall":
				if f==1 and x==0 and z==-9.:
					# The music-room observation pane opens onto the upper gallery.
					box(-.8,5.975,-9,5.6,3.95,.2,"aca089",0)
					box(2.8,4.49,-9,1.6,.98,.2,"aca089",0)
					box(2.8,7.38,-9,1.6,1.14,.2,"aca089",0)
					for edge in [2.02,3.53]:box(edge,5.89,-9,.092,1.93,.28,"514338",2)
					for edge in [5.,6.79]:box(2.78,edge,-9,1.61,.092,.28,"514338",2)
					var pane=block(self,Vector3(2.78,5.89,-9.),Vector3(1.46,1.71,.02),"739094")
					pane.transparency=.83
				elif f==0 and x< -28.9:
					box(x,1.975,-9.29,.23,3.95,25.42,"aca089",0)
					box(x,1.975,14.65,.23,3.95,14.7,"aca089",0)
					box(x,3.515,5.4,.23,.87,3.98,"aca089",0)
				else:box(x,y+h*.5,z,r.size.x,h,r.size.y,"aca089",0)
			"grill","rail":
				box(x,y+.43,z,r.size.x,.86,r.size.y,"827e73")
				box(x,y+.965,z,r.size.x+.036,.071,r.size.y+.05,"5c7771",6)
				for i in range(int(maxf(r.size.x,r.size.y))):
					var p=r.position+Vector2(.5+i,r.size.y*.5) if r.size.x>r.size.y else r.position+Vector2(r.size.x*.5,i+.5)
					box(p.x,y+.91,p.y,.039,.16,.04,"3e5249",6)
			"tree":tree(v)
			"board":
				box(x,1.51,z,3.7,1.62,.28,"534537",2)
				box(x,1.5,z,3.43,1.36,.3,"243732")
				for a1 in [-1,1]:
					box(x+1.42*a1,.76,z,.105,1.52,.12,"392e24",2)
					words("宣传栏   ·   本周值日",Vector3(x,1.87,z+.171*a1),0 if a1==1 else PI,.211,"bda687",true)
					for n in range(6):box(x-1.35+n*.54,1.32,z+.166*a1,.421,.567,.035,"c5bea4")
			"flag":
				box(x,.179,z,1.93,.362,1.47,"77736a")
				box(x,.458,z,1.35,.198,.93,"a59880")
				cylinder(self,Vector3(x,4.5,z),.036,.062,8.4,"747573")
				box(.834,7.67,z,1.65,1.03,.026,"812621")
			"partition":box(x,1.02,z,r.size.x,2.04,r.size.y,"705a46",2)
			"sink":
				box(x,.71,z,1.,.92,3.24,"aaa593")
				for b in [-1,0,1]:box(x,1.179,z+b,.74,.04,.659,"535d5e")
			"drawer":
				var cabinet=model(k,v,a)
				drawers.append(cabinet.find_child("Slide",true,false))
			_:furnishings(k,v,a)
	chapter()
	haunted()
	for j in range(current.doors.size()):wooddoor(j)
	for i in range(9):classroom(i)
	for i in range(8):
		var f=1 if i>=6 else 0
		var v=Rules.MAIN if i==7 else current.panels[i][1]
		control_box(i,pt(v,4*f+1.55),0 if v.y<0 else PI)
	for s in [-1,1]:
		var x=28.67*s
		var a=-s*PI/2
		for j in [-1,1]: box(x,1.57,5.4+2.01*j,.26,3.21,.215,"505954",6)
		box(x,3.12,5.4,.49,.31,4.27,"4a514d",6)
		box(x,3.51,5.4,.161,.49,2.65,"6e0f0a",5,.64)
		words("西 门   安全出口" if s<0 else "东 门   后 勤",Vector3(x-s*.14,3.5,5.4),a,.259,"bc6359",false,true)
		var shutter=model("shutter_gate",Vector3(x,0,5.4),0 if s<0 else PI)
		shutters.append(shutter)
		if s>0:box(x+s*.145,1.54,5.4,.115,3.06,3.9,"192321",3)
		var l=omni(Vector3(x-s*1.1,2.33,5.4),"6e0f0a",.61,3.2)
		l.light_volumetric_fog_energy=.8
		night_lights.append(l)
	for s in [-1,1]:
		for i in [0,1,2,3,4,5,6]:
			var x=(i-3)*6.5
			tube(x,3.49,s*7.02,(i+int(s))%3!=0)
			box(x+1.1,3.766,s*7.02,.247,.385,4.11,"807f74")
			if s<0:tube(x,7.49,-7,i%3!=0)
		for i in [-1,1]:
			for j in range(3): box(0,3.46+.085*j,s*7.+1.76*i,42.,.046,.046,"44473c",6)
		tube(s*19.7,3.46,0.)
		tube(s*25,3.51,15.)
		tube(s*25,3.51,-16.)
		for j in range(26):
			box(rng.randf_range(-19,19),.007,s*rng.randf_range(5.45,8.6),.213,.009,.32,"aaa38b",3,0.,rng.randf_range(-1,1))
		words("西楼梯  ↑" if s<0 else "东楼梯  ↑",Vector3(s*26.45,2.56,-5.86),0,.283,"d9c799")
		words("值班室" if s<0 else "旧厕",Vector3(s*24.75,2.89,8.83),PI,.247,"ddd1af")
		box(s*24.75,3.247,9,2.33,1.51,.2,"ccc8af",0)
		box(s*25,3.254,-9,2.69,1.5,.2,"b8ad92",0)
	iron_gate=pivot(self,Vector3(21.25,4.,-7))
	for i in range(14):block(iron_gate,Vector3(0,1.46,i*.28-1.82),Vector3(.071,2.91,.055),"50564e")
	block(iron_gate,Vector3(0,1.4,0),Vector3(.08,.122,3.83),"4c5245")
	for a in [-1,1]:
		for i in [-1,1]:
			var x=12.*a
			box(x,2.85,5.56*i,.076,.381,1.35,"29352e",3)
			for j in [-1,1]:
				words("西门   楼梯" if a<0 else "东门   楼梯",Vector3(x+.05*j,2.85,5.56*i),PI/2*j,.196,"c1e8bf")
		words("器   材   间" if a<0 else "洗 手 间",Vector3(a*25,2.87,-8.854),0,.213,"c2b394")
	words("←  西 门",Vector3(-19.59,1.93,-8.836),0,.277,"85e6a3")
	words("楼 梯  →",Vector3(19.5,1.93,-8.836),0,.277,"85e6a3")
	words("← 西门      ·      总配电室 →",Vector3(4.,5.79,-8.855),0,.229,"edd4a7")
	words("洗 手 间",Vector3(25,2.68,-8.78),0,.205,"deb588")
	
func stairs(s):
	for i in range(18):
		var z=-5.8+i*7./18.
		var h=(i+1)*2./18.
		box(s*26.5,h-.076,z,3.194,.15,.397,"969286",1)
		box(s*23.12,3.994-h,z,3.184,.15,.397,"928a7e",1)
		for x in [21.46,24.8,28.23]:
			if i%2==0:box(s*x,1.8,z,.052,3.6,.052,"3c4e46",6)
	box(s*24.85,1.909,2.,6.88,.181,2.2,"918d80",1)
	box(s*24.83,1.88,3.12,7.12,3.95,.216,"91877e",0)
	for x in [21.45,28.27]:box(x*s,3.8,-1.48,.134,7.59,9.13,"897969",0)
	box(s*24.85,2.4,-2.54,.159,4.77,7.12,"938d7c",0)
	box(s*23.12,1.94,-6.,3.29,3.98,.131,"847764",0)
	box(s*26.54,4.57,-6.,3.3,1.18,.167,"696a62")
	omni(Vector3(s*24.8,4.,1.75),"e2a86e",2.4,7.)
	omni(Vector3(s*26.54,2.4,-6.38),"eeac6a",1.47,4.7)
	words("二 楼   →" if s<0 else "←   二 楼",Vector3(s*24.8,3.92,2.93),PI,.341,"ffe29b")
func tree(v):
	cylinder(self,v+Vector3.UP*2.5,.31,.65,5.4,"45382e")
	for j in range(9):
		var a=j*2.4
		var h=4.28+rng.randf_range(-.68,1.56)
		var dir=Vector3(sin(a),.63,cos(a)).normalized()
		var b=cylinder(self,v+Vector3.UP*h+dir*1.61,.043,.212,3.66,"46382c")
		b.quaternion=Quaternion(Vector3.UP,dir)
		for n in range(4):sphere(self,v+Vector3.UP*(h+1.22)+dir*(2.3+n*.55),Vector3(1.41,1.1,1.29),"20352e",.07)
func wooddoor(i):
	var d=current.doors[i]
	var c=d[1].get_center()
	var y=d[0]*4
	var s=sign(c.y)
	for a in [-1,1]:box(c.x+a*1.032,y+1.38,c.y,.105,2.78,.274,"453528",2)
	box(c.x,y+3.329,c.y,2.15,1.38,.214,"bab29e",0)
	var joint=pivot(self,pt(current.hinge(i),y))
	var frame=pivot(joint,Vector3(1.01 if i%2==0 else -1.01,0,0))
	var a=block(frame,Vector3(0,1.325,0),Vector3(2.01,2.65,.096),"7e573e")
	if not mats.has("door"):
		var m=StandardMaterial3D.new()
		m.albedo_texture=load("res://assets/tex/aged_wood.png")
		m.normal_enabled=true
		m.normal_texture=load("res://assets/tex/aged_wood_n.png")
		m.roughness_texture=load("res://assets/tex/aged_wood_r.png")
		mats.door=m
	a.material_override=mats.door
	block(frame,Vector3(0,1.904,0),Vector3(1.688,.816,.118),"28251d")
	block(frame,Vector3(0,1.904,0),Vector3(1.574,.713,.121),"26353a",0.)
	for j in [-1,1]:
		block(frame,Vector3(j*.306,1.904,0),Vector3(.052,.73,.139),"473628")
		var side=1 if i%2==0 else -1
		block(frame,Vector3(side*.811,1.06,j*.067),Vector3(.12,.314,.036),"806743")
		block(frame,Vector3(side*.811,1.08,j*.134),Vector3(.048,.053,.129),"d1a76e")
		block(frame,Vector3(side*.711,1.08,j*.193),Vector3(.251,.052,.058),"c9b588")
		if i<2:
			var lock=pivot(frame,Vector3(side*.712,.824,j*.215))
			block(lock,Vector3.ZERO,Vector3(.221,.365,.038),"ad1f15",.36)
			attached_words(lock,"锁",Vector3(0,0,j*.028),.166,"ffe7ae",0 if j==1 else PI,true)
			lock.rotation.z=.143
			locks.append(lock)
	doors.append(joint)
func classroom(i):
	var c=Rules.center(i)
	var x=c.x
	var s=sign(c.y)
	var y=4*Rules.level(i)
	var face=0. if s<0 else PI
	var nameplate=Rules.ROOMS[i]
	words(nameplate,Vector3(x-4.65,y+2.995,8.866*s),face,.219,"d8caaa")
	box(x-3.141,y+2.746,s*8.412,.103,.461,1.12,"dad6b7")
	box(x-3.141,y+2.746,s*8.412,.116,.406,1.04,"19312b",3)
	for a in [-1,1]:
		words(nameplate,Vector3(x-3.141+.069*a,y+2.746,s*8.412),a*PI/2,.152,"ede8cd")
		var w=x+a*3.74
		box(w,y+2.033,21.8*s,4.43,1.98,.051,"36434b")
		box(w,y+2.025,21.762*s,4.207,1.826,.05,"526e81",4)
		for j in range(-8,9):box(w+j*.247,y+2.026,21.568*s,.029,1.883,.041,"815c45",6)
		for j in [-1,1]:box(w,y+2.03+j*.586,21.555*s,4.29,.045,.057,"78513e",6)
		box(w,y+2.39,21.63*s,4.302,.074,.093,"383a3b")
	if i==7:x-=.85
	box(x,y+2.025,8.868*s,5.514,1.374,.051,"363e3d",2)
	box(x,y+2.025,8.824*s,5.392,1.271,.041,"385155",4)
	for j in range(-3,4):box(x+j*.777,y+2.022,8.779*s,.057,1.4,.067,"383931",2)
	box(x,y+2.38,8.786*s,5.42,.045,.08,"494639")
	for j in range(3):
		box(x-1.937+.56*j,y+1.875,8.732*s,.43,.609,.021,"bfa786")
		for l in range(5):box(x-1.937+.56*j,y+2.05-l*.081,8.713*s,.301,.012,.012,"652d24")
	box(x,y+1.983,9.146*s,5.63 if i==7 else 6.171,1.835,.093,"724832",2)
	box(x,y+1.987,9.208*s,5.47 if i==7 else 5.994,1.68,.06,"16382f")
	if i==4:words("FM    99 . 4",Vector3(x,2.04,9.26),0,.31,"b6afa1",true)
	if i==7:
		words("送别     6 月 17 日",Vector3(x,6.1,-9.26),PI,.24,"c7caba",true)
		x+=.85
	if i==3:
		words("医  务  室    十",Vector3(x-6.82,2.13,15),PI/2,.331,"ffb899")
		box(x-2.56,1.84,21.453,1.18,1.81,.135,"3d4a43",6)
		box(x-2.56,1.84,21.375,1.084,1.726,.055,"d8dcc6",3)
		words("标准对数视力表",Vector3(x-2.56,2.578,21.316),PI,.114,"26352d")
		for j in range(6):
			var size=.287-j*.037
			var count=1+j
			for e in range(count):
				var glyph=words("E",Vector3(x-2.56+(e-j*.5)*size*1.14,2.276-j*.279+j*j*.0136,21.31),PI,size,"23312d")
				glyph.rotation.z=PI*.5*((e+j*3)%4)
	tube(x+1.5,y+3.51,s*14.,i in [0,3,6,8])
	tube(x-2.,y+3.51,s*18.36,i in [2,5,7])
	var moon=spot(self,Vector3(x-3.29,y+2.81,s*21.73),"8ca8d0",3.21,12.,51.,true)
	moon.look_at(Vector3(x+.25,y+.23,s*15))
	shadows.append(moon)
	var fan=pivot(self,Vector3(x-1.62,y+3.49,s*14.92))
	cylinder(fan,Vector3(0,.437,0),.033,.033,.861,"282e30")
	cylinder(fan,Vector3.ZERO,.169,.14,.178,"2e3837")
	for a in range(3):
		var arm=pivot(fan,Vector3.ZERO)
		arm.rotation.y=a*TAU/3.
		block(arm,Vector3(.626,0,0),Vector3(1.14,.045,.229),"565c51")
	fans.append(fan)

var signal_lights=[]
var rack_nodes=[]
var locks=[]
var clue_labels=[]
var hour
var red_circle
var register
var tray
var case_lid
var office_loot
var window_cover
var lever_nodes=[]
var camera_glow
var drops={}
var hand_joints={}
var dials=[]
var chain=[]
var entry_card
var task_book
var main_lever
var register_light
var shutter_light
var voltage_marks=[]
var reset_levers=[0.,0.,0.,0.,0.,0.,0.,0.]

func attached_words(parent,txt,v,sz,col,rot=0.,brush=false):
	var n=words(txt,Vector3.ZERO,rot,sz,col,brush)
	n.reparent(parent,false)
	n.position=v
	return n

func circle_mark(pos,r,depth=1.):
	var n=pivot(self,pos)
	for j in 36:
		var a=TAU*j/36.
		var piece=block(n,Vector3(r*cos(a),r*sin(a),0),Vector3(.014,r*.21,.007),"bc301c",.72)
		piece.rotation.z=a
	n.scale.y=depth
	return n

func furnishings(k,v,ang):
	var x=v.x
	var y=v.y
	var z=v.z
	match k:
		"stage":
			box(x,.12,z,6.02,.24,2.84,"b57c4e",2)
			for j in 13:box(x,.241,z-1.364+j*.226,5.99,.004,.009,"442817",2)
			box(x,.178,z-1.428,6.,.026,.016,"e7b572",6)
		"chair":
			model(k,v,PI+rng.randf_range(-.09,.09))
		"fallen":
			var chair=model("chair",v+Vector3.UP*.306,.38)
			chair.rotation.z=PI*.5
		"study_desk":
			var desk=model(k,v,PI if z<0 else 0.)
			desk.rotation.y+=rng.randf_range(-.09,.09)
			for stack in ["BooksL","BooksR"]:
				var group=desk.find_child(stack,true,false)
				group.scale.y=.24+.93*fmod(absf(x*1.7+z*2.3+(.48 if stack=="BooksL" else 0.)),1.)
				group.rotation.y=sin(x*3.72+z*4.1)*.27
				group.visible=rng.randf()>.26
				group.position.z+=rng.randf_range(-.119,.102)
			if absf(z)>13. and z<0 and fmod(absf(z*4.+x),3.)>1.7:
				attached_words(desk,"语 文 模 拟 卷",Vector3(0,.831,-.032),.033,"645644",.15).rotation.x=-PI/2
			if rng.randf()>.48:
				for n in 5:box(x+.061,y+.847+.031*n,z+.052,.31,.029,.421,"bfb294" if n%2 else "4c6858",3,0,.034*n)
		"water":
			box(x,.522,z,.54,1.04,.55,"d5d4bf")
			box(x,.657,z-.283,.405,.327,.04,"474e48")
			cylinder(self,v+Vector3.UP*1.321,.213,.186,.51,"7195a7")
			for j in [-1,1]:box(x+.11*j,.744,z-.345,.055,.079,.156,"ac4331" if j>0 else "465da6")
		"bucket":
			cylinder(self,v+Vector3.UP*.235,.243,.181,.47,"365967")
			cylinder(self,v+Vector3.UP*.47,.201,.201,.01,"202d33")
			var broom=cylinder(self,v+Vector3(.29,.8,.03),.018,.018,1.57,"94733d")
			broom.rotation.z=.32
			box(x+.51,.114,z+.03,.342,.223,.082,"c39350",2)
		"medicine":
			box(x,1.08,z,1.63,2.16,.66,"c1bca7",6)
			box(x,1.39,z-.344,1.51,1.358,.016,"324b52",4)
			for j in 4:
				box(x,.754+j*.319,z-.405,1.503,.021,.145,"93a7a2",6)
				for q in range(9):
					var h=rng.randf_range(.082,.209)
					box(x-.656+q*.161,.77+h*.5+j*.319,z-.399,.111,h,.093,"e3ddce" if q%3 else "91633d")
					box(x-.656+q*.161,.77+h*.55+j*.319,z-.453,.101,.032,.008,"953c28")
		"window":
			box(x,.455,z,.211,.91,3.94,"93775c",0)
			box(x,.92,z,.325,.04,3.94,"74492b",2)
			window_cover=block(self,Vector3(x,1.881,z),Vector3(.14,1.89,3.94),"504638")
			for j in 13:block(window_cover,Vector3(0,-.876+.143*j,0),Vector3(.158,.034,3.94),"8c836f")
		"lintel":
			box(x,3.431,z,.26,1.139,2.02,"b6aa91",0)
			for a in [-1,1]:box(x,1.451,z+a*.975,.266,2.902,.08,"5c4033",2)
			box(x,2.84,z,.281,.135,2.01,"745034",2)
		"notice":
			box(x,1.41,z,2.42,1.156,.08,"66412a",2)
			box(x,1.41,z,2.257,1.033,.096,"dbceae")
			for a in [-1,1]:
				box(x+1.093*a,.51,z,.082,1.02,.082,"413528",6)
				words("校 庆 表 彰 栏",Vector3(x,1.719,z+a*.061),0 if a>0 else PI,.154,"453726")
				clue_labels.append([5,words("",Vector3(x,1.327,z+a*.062),0 if a>0 else PI,.284,"ae1c12",true),"%d   届"])
			pass
		"lectern":
			var stand=model("lectern",v+Vector3.UP*.24,PI)
			if x> -7:return
			tray=stand.find_child("Slide",true,false)
			register=pivot(stand,Vector3(0,1.055,.017))
			for a in [-1,1]:
				block(register,Vector3(.237*a,0,0),Vector3(.475,.038,.608),"6b3a22")
				block(register,Vector3(.229*a,.021,0),Vector3(.449,.033,.585),"e6cf95",.07)
				for j in 9:block(register,Vector3(.219*a,.039,-.04+j*.032),Vector3(.373,.002,.002),"695c4e")
			task_book=attached_words(register,"晚自习留堂登记簿",Vector3(0,.041,-.16),.086,"822513",0.,true)
			task_book.rotation.x=-PI/2
			attached_words(register,"应到 45 人     点名人：林晓薇",Vector3(0,.042,.067),.049,"39291e").rotation.x=-PI/2
			register_light=omni(v+Vector3(0,1.72,-.32),"ffd895",.176,1.82)
			var items_node=pivot(tray,Vector3(0,.065,.22))
			model("key",Vector3(-.283,0,0),0.,items_node).rotation.x=-PI/2
			model("torch",Vector3(.139,.014,.008),PI*.5,items_node)
			model("cell",Vector3(.486,0,.01),0.,items_node).rotation.z=PI/2
			tray.set_meta("loot",items_node)
		"office":
			var desk=model("study_desk",v,PI)
			var red_box=model("lockbox",Vector3(0,.829,.03),0,desk)
			case_lid=red_box.find_child("Lid",true,false)
			office_loot=pivot(red_box,Vector3(0,.097,.03))
			model("camera",Vector3(-.118,0,0),PI,office_loot)
			model("passcard",Vector3(.154,.038,.04),0.,office_loot).rotation.x=-1.21
			cylinder(self,v+Vector3(.68,1.22,.04),.017,.019,.715,"856743")
			cylinder(self,v+Vector3(.68,1.67,.04),.12,.286,.251,"c48137",.62)
			spares.append(omni(v+Vector3(.47,1.511,-.22),"ffbe58",.68,2.54))
			words("机密档案",v+Vector3(0,.964,-.255),PI,.062,"fbdeae")
		"basin":sink(v)
		_:model(k,v,ang)

func chapter():
	for i in 2:
		var x=Rules.center(i).x
		box(x,1.074,-9.295,6.22,.081,.232,"684326",2)
		for j in 6:box(x-1.72+j*.16,1.132,-9.342,.095,.023,.022,"d7d4b8")
		for j in [-1,1]:
			for q in 2:
				var xb=x+j*(2.08+q*3.69)
				for b in 9:box(xb+.084*b,2.01, -21.48+.093*cos(2.53*b),.124,2.49,.123,"436052" if b%2 else "5c766a")
			box(x+6.822*j,2.41,-12.27,.065,1.085,1.51,"cba15e")
			words("奖   状",Vector3(x+6.765*j,2.59,-12.27),-PI*.5*j,.255,"992517",true)
			words("优秀班集体",Vector3(x+6.756*j,2.24,-12.27),-PI*.5*j,.169,"473221")
		if i==0:
			clue_labels.append([0,words("",Vector3(x,2.175,-9.294),PI,.301,"d7decf",true),"考前调座表    林晓薇  第 %d 排"])
			words("班长的排数是她的两倍",Vector3(x,1.694,-9.292),PI,.255,"c4cabe",true)
			var pos=Vector3(x,3.054,-21.68)
			cylinder(self,pos,.418,.418,.156,"3d3029").rotation.x=PI/2
			cylinder(self,pos+Vector3(0,0,.081),.376,.376,.023,"bdbdad").rotation.x=PI/2
			for j in range(1,13):
				words(str(j),pos+Vector3(.307*sin(j*PI/6.),.307*cos(j*PI/6.),.105),0,.082,"271e15")
			hour=pivot(self,pos+Vector3(0,0,.111))
			minute_hand=pivot(self,pos+Vector3(0,0,.122))
			block(hour,Vector3(0,.099,0),Vector3(.031,.201,.014),"30221d")
			block(minute_hand,Vector3(0,.138,0),Vector3(.019,.284,.014),"73201c")
	for i in Rules.RACKS.size():
		var r=Rules.RACKS[i]
		var node=pivot(self,Vector3(r.x,r.y*4.,r.z+sign(r.z)*1.38))
		var rack=pivot(node,Vector3.ZERO)
		var o=model("study_desk",Vector3(0,0,0),PI/2,rack)
		o.scale=Vector3(.306,1.,.858)
		var top=model("study_desk",Vector3(0,1.07,0),PI/2,rack)
		top.scale=o.scale
		for j in [-1,1]:
			block(rack,Vector3(.42*j,.951,0),Vector3(.039,1.9,.096),"b59959")
			var plank=block(rack,Vector3(j*.454,1.18,0),Vector3(.039,.51,.258),"66574a")
			plank.rotation.x=.21
			attached_words(plank,"封",Vector3(j*.024,0,0),.19,"391413",PI/2*j,true)
		rack_nodes.append(node)
	for j in range(22):
		var link=block(self,Vector3(-28.48,3.027-.111*j,3.68),Vector3(.044,.142,.033),"d5ae6d")
		link.rotation.y=j*.5*PI
		chain.append(link)
	shutter_light=omni(Vector3(-28.93,.27,5.4),"ffad52",1.21,4.5)
	# The road continues through the shutter. The pavement catches the orange street lamps.
	box(-34.,-.121,5.4,10.4,.218,21.,"555450",1)
	box(-38.61,2.,5.4,.32,4.23,22.07,"5a4e43",0)
	for j in range(15):
		var z=-3.+j*1.25
		box(-38.35,1.71,z,.12,1.546,.87,"352f2b",2)
		box(-38.27,1.73,z,.08,1.36,.72,"e0974b" if j%3 else "586b70",5,.84)
		box(-38.19,1.69,z,.065,.093,.79,"4c3524")
		box(-38.19,1.69,z,.063,1.341,.052,"4c3524")
		box(-34.,.007,z,.092,.012,.742,"f2c391")
	for z in [3.86,7.88]:
		cylinder(self,Vector3(-32.46,1.48,z),.054,.094,2.96,"3f4038")
		cylinder(self,Vector3(-32.46,2.56,z),.148,.148,.478,"ffc47f",3.14)
		cylinder(self,Vector3(-32.46,2.88,z),.044,.291,.146,"423a39")
		spares.append(omni(Vector3(-32.06,2.42,z),"ffa33f",5.54,7.89))
	spares.append(spot(self,Vector3(-30.76,1.76,5.33),"ffb664",5.37,11.,29.,true))
	spares[-1].rotation=Vector3(-.36,-PI*.5,0)

	for i in 9:
		var c=Rules.center(i)
		var s=sign(c.y)
		var y=Rules.level(i)*4.
		var lights=[]
		for j in [-1,1]:
			var pos=Vector3(c.x+j*4.65,y+2.848,8.794*s)
			var lens=cylinder(self,pos,.073,.079,.14,"751911",.51)
			var beam=omni(pos-Vector3(0,.067,s*.221),"75251c",.19,1.41)
			var spill=omni(Vector3(pos.x,y+.172,8.86*s),"84b4ad",.12,1.17)
			var sparks=dust(self,Vector3(pos.x+.76,y+.12,8.78*s),true)
			sparks.amount=12
			sparks.emitting=false
			sparks.scale=Vector3.ONE*.53
			sparks.process_material.gravity=Vector3(0,-3.,.32)
			lights.append([lens,beam,spill,sparks])
		signal_lights.append(lights)

func control_box(i,pos,a):
	var o=model("fuse_box",pos,a)
	o.visible=i in [4,5,7]
	var bulb=block(o,Vector3(.486,.48,.31),Vector3(.137,.068,.047),"cf3522",3.)
	var light=omni(pos+Vector3(0,0,.76*cos(a)),"ffd8a4",1.07,2.63)
	var flap=o.find_child("Flap",true,false)
	fixtures.append([o,bulb,light,flap,o.find_child("Needle",true,false)])
	attached_words(flap,"合上开关凑准\n220V 后拉总杆" if i!=7 else "装栓后合闸",Vector3(.64,.13,-.048),.092,"9c2815",PI,true)
	attached_words(flap,"当 心 触 电",Vector3(.661,.154,.056),.114,"902713",0.,true)
	attached_words(o,"总  闸" if i==7 else "分 控   0"+str(i+1),Vector3(0,.826,.15),.148,"e8ca95")
	var parts=[]
	for k in 4:
		var lever=o.find_child("Lever"+str(k),true,false)
		var text=attached_words(o,["支路一","支路二","支路三","总杆"][k],Vector3(-.44+.303*k,-.483,.243),.063,"f9dfb0")
		parts.append([lever,text])
	lever_nodes.append(parts)
	if i==7:
		main_lever=parts[3][0]
		block(main_lever,Vector3(0,0,.274),Vector3(.243,.062,.08),"a62114")
		entry_card=block(o,Vector3(.499,.231,.172),Vector3(.178,.281,.065),"222524")
		attached_words(o,"主栓",Vector3(.499,.233,.211),.067,"ffbf66")
	for j in 8:
		var angle=deg_to_rad(-62.+j*17.)
		var pt=Vector3(-.09,.159,.219)
		var mark=block(o,pt+Vector3(.247*sin(angle),.247*cos(angle),0),Vector3(.029 if j==5 else .008,.043,.005),"169044" if j==5 else "443928")
		mark.rotation.z=-angle
		attached_words(o,str((j-1)*55),pt+Vector3(.319*sin(angle),.311*cos(angle),.002),.039,"166738" if j==5 else "302b23")
	voltage_marks.append(attached_words(o,"0 V",Vector3(.49,.053,.235),.064,"ffe0ac"))
	var sparks=GPUParticles3D.new()
	o.add_child(sparks)
	sparks.position=Vector3(0,0,.37)
	sparks.amount=31
	sparks.lifetime=.405
	sparks.explosiveness=.91
	sparks.one_shot=true
	sparks.emitting=false
	var pm=ParticleProcessMaterial.new()
	pm.direction=Vector3(0,1,.77)
	pm.initial_velocity_min=1.76
	pm.initial_velocity_max=3.4
	pm.spread=69
	sparks.process_material=pm
	var b=BoxMesh.new()
	b.size=Vector3(.011,.051,.013)
	b.material=mat("9addff",6.)
	sparks.draw_pass_1=b
	spark.append(sparks)

func debris(v):
	var bits=GPUParticles3D.new()
	add_child(bits)
	bits.position=v
	bits.amount=76
	bits.lifetime=1.28
	bits.one_shot=true
	bits.explosiveness=.97
	var pm=ParticleProcessMaterial.new()
	pm.direction=Vector3.UP
	pm.initial_velocity_min=2.7
	pm.initial_velocity_max=6.4
	pm.spread=74
	pm.angle_min=-180.
	pm.angle_max=180.
	pm.scale_min=.29
	pm.scale_max=1.07
	pm.particle_flag_rotate_y=true
	pm.angular_velocity_min=-480.
	pm.angular_velocity_max=480.
	bits.process_material=pm
	var b=BoxMesh.new()
	b.size=Vector3(.018,.029,.167)
	b.material=mat("bd884d",.27)
	bits.draw_pass_1=b
	bits.finished.connect(bits.queue_free)
	bits.restart()

func body(ghost,index):
	var root=pivot(self,Vector3.ZERO)
	var rig=model("watchman" if ghost else "student",Vector3.ZERO,0.,root)
	root.set_meta("g",ghost)
	var joints={}
	for k in ["Hips","Head","Torso","ArmR","ArmL","ForearmR","ForearmL","LegL","LegR","CalfL","CalfR","FootL","FootR"]:
		joints[k]=rig.find_child(k,true,false)
	root.set_meta("rig",joints)
	if ghost:
		for k in ["DeadEye","Tresses","Hem0","Hem1","Hem2"]:joints[k]=rig.find_child(k,true,false)
		joints.DeadEye.visible=false
		var l=omni(Vector3.ZERO,"aecbd8",1.1,2.84)
		l.reparent(root,false)
		l.position=Vector3(.54,1.88,-.86)
		l.light_volumetric_fog_energy=.54
		root.set_meta("fire",l)
		root.set_meta("ash",dust(root,Vector3(0,1.18,0)))
		root.set_meta("smoke",dust(root,Vector3(0,.83,0),false,true))
	else:
		var flashlight=model("torch",Vector3(0,-.342,-.029),0.,joints.ForearmR)
		flashlight.rotation.x=-1.49
		flashlight.scale=Vector3.ONE*.71
		root.set_meta("held",flashlight)
	return root

func pose(a,p,dt):
	var r=a.get_meta("rig")
	var k=minf(1.,dt*14.)
	var phase=t*(14. if p.run else (6. if p.low else 9.))
	var stride=sin(phase)*(.71 if p.run else .486) if p.move else 0.
	if p.g:
		var hurt=p.stun>0
		var spasm=sin(t*107.) if fmod(t,2.58)<.176 or hurt else 0.
		var flying=p.chase or p.run
		var lunge=clampf(p.wind/.45+p.swing/.29,0.,1.)
		r.Hips.position.y=1.38+.049*sin(t*2.13)
		r.Torso.rotation.x=lerp_angle(r.Torso.rotation.x,(-.34 if flying else -.064)-.31*lunge+.055*spasm,k)
		r.Torso.rotation.z=.042*sin(t*1.92)+.052*spasm
		r.Head.rotation=Vector3(-.61 if current.watch>0 else (.213 if flying else -.073),.16*spasm,-deg_to_rad(32.)+.124*spasm)
		r.DeadEye.visible=p.wind>0 or p.lock>0 or p.chase or p.swing>0
		r.Tresses.rotation.x=lerp_angle(r.Tresses.rotation.x,.026*sin(t*2.4)-(.18 if flying else 0.),k)
		for j in 3:
			var hem=r["Hem"+str(j)]
			hem.rotation.x=lerp_angle(hem.rotation.x,(-.24 if flying else -.025)+.048*sin(t*2.8+j),k)
			hem.rotation.z=.052*sin(t*1.61+j)
		for side in [-1,1]:
			var arm=r.ArmR if side<0 else r.ArmL
			var wrist=r.ForearmR if side<0 else r.ForearmL
			arm.rotation.x=lerp_angle(arm.rotation.x,1.16 if hurt else (.129+2.19*lunge+.08*sin(t*1.68+side)),k)
			arm.rotation.z=side*(-.32 if hurt else .126+.059*spasm)
			wrist.rotation.x=1.92 if hurt else .109+.064*sin(t*2.+side)
			wrist.rotation.z=-side*.27 if hurt else 0.
		a.get_meta("fire").light_energy=.69 if p.lock<=0 else 1.44
		a.get_meta("smoke").emitting=hurt
		return
	var down=p.down>0
	var prone=p.hide>=0 and current.lockers[p.hide][2]=="table"
	var crouch=p.low and not down
	var jumping=absf(p.vy)>.01
	var y=.195 if down or prone else (.592 if crouch else .904)
	r.Hips.position.y=lerpf(r.Hips.position.y,y+abs(stride)*.041,k)
	r.Torso.rotation.x=lerpf(r.Torso.rotation.x,-1.45 if prone else (-.67+.12*sin(t*6.) if down else (-.32 if crouch or p.run else -.055)),k)
	r.Head.rotation.x=1.12 if prone else .062*sin(t*2.)
	var held_item=p.slot if p.slot>0 and p.slots[p.slot]>0 else 0
	a.get_meta("held").visible=p.light and held_item==0
	for s in [-1,1]:
		var key="L" if s>0 else "R"
		var knee=(1.95 if s==1 else 1.45) if down else (.876+stride*s*.45 if crouch else .114+stride*s)
		var bend=(-1.475 if s==1 else -.132) if down else (-1.72 if crouch else -.12-.48*maxf(0,stride*s))
		if jumping:
			knee=1.09+s*.42
			bend=-1.28
		if prone:
			knee=-1.27
			bend=-.43
		r["Leg"+key].rotation.x=lerp_angle(r["Leg"+key].rotation.x,knee,k)
		r["Calf"+key].rotation.x=lerp_angle(r["Calf"+key].rotation.x,bend,k)
		r["Foot"+key].rotation.x=lerp_angle(r["Foot"+key].rotation.x,-knee-bend,k)
		var hold=(p.light and held_item==0 or held_item>0) and s<0
		var arm=2.53 if prone else ((1.02+.3*sin(t*5.)*s) if down else (1.18 if hold or p.reach>0 else -stride*s*.73))
		r["Arm"+key].rotation.x=lerp_angle(r["Arm"+key].rotation.x,arm,k)
		r["Forearm"+key].rotation.x=lerp_angle(r["Forearm"+key].rotation.x,.437 if down else (.58 if hold or p.run else .194),k)

func apparition(menu):
	var kind=current.vision
	var remaining=current.phantom
	var showing=not menu and current.result=="" and (remaining>0 or current.scare>0)
	phantom_body.visible=showing
	mirror_image.visible=showing and kind==Rules.Vision.MIRROR
	mirror_line.visible=not menu and current.water<=5.200001 and current.water>1.2
	mirror_lamp.visible=not menu and current.tripped and current.chapter==1 and not current.mirror_dark()
	mirror_smoke.emitting=mirror_image.visible and remaining<.24
	if not showing:return
	var loc=current.phantom_pos
	phantom_body.position=Vector3(loc.x,loc.y*4.,loc.z)
	var rig=phantom_body.get_meta("rig")
	var heading=PI if loc.z>0 else 0.
	var fade=1.
	match kind:
		Rules.Vision.CROSSING:
			heading=-2.11
			phantom_body.position.x+=.83*(1.-remaining/1.1)
			fade=smoothstep(0.,.22,remaining)*smoothstep(0.,.09,1.1-remaining)
		Rules.Vision.MIRROR:
			heading=0.
			fade=smoothstep(0.,.18,remaining)
		Rules.Vision.WINDOW:
			heading=PI if loc.z>0 else 0.
			fade=smoothstep(0.,.12,remaining)
		Rules.Vision.PIANO:
			heading=0.
			fade=smoothstep(0.,.16,remaining)
	phantom_body.rotation.y=heading
	for part in phantom_parts:part.transparency=1.-fade
	var light=phantom_body.get_meta("fire")
	light.light_energy=(1.95 if kind==Rules.Vision.CROSSING else 1.1)*fade
	if kind in [Rules.Vision.CROSSING,Rules.Vision.WINDOW]:light.position.z=.76
	else:light.position.z=-.86
	phantom_body.get_meta("smoke").emitting=kind==Rules.Vision.MIRROR and remaining<.24
	rig.Hips.position.y=1.38+.046*sin(t*2.17)
	rig.Head.rotation=Vector3(-.37+.06*sin(t*15.),clampf((.68-current.scare)*6.,0.,1.)*PI if current.scare>0 else 0.,-.54)
	rig.DeadEye.visible=current.scare>0 or kind==Rules.Vision.PIANO
	rig.Tresses.rotation.x=-.12 if kind==Rules.Vision.CROSSING else .02*sin(t*2.4)
	for j in 3:rig["Hem"+str(j)].rotation.x=.052*sin(t*2.8+j)

func tick(dt,menu):
	shutter_light.visible=not menu and current.power
	key_light.visible=false
	t+=dt
	for fan in fans:fan.rotation.y+=dt*.65
	var phase=fmod(t+5.44,8.72)
	var blink=phase>8.29 and phase<8.68
	lobby_ghost.visible=menu and blink
	lobby_ghost.position=Vector3(.74,0,-7.73+(phase-8.25)*3.43)
	if menu:
		cam.position=Vector3(-15.84+.143*sin(t*.155),1.53,-6.357)
		cam.rotation=Vector3(.022+sin(t*.62)*.003,-1.39+sin(t*.279)*.019,-.012)
		cam.fov=61.
		hand.visible=false
		torch.visible=false
		fill.visible=false
		glow.visible=false
	var powered=not menu and (current.power or current.tour)
	var outage=not menu and not powered
	if menu or current.tour:
		was_tripped=false
		trip_fade=0.
	elif current.tripped and not was_tripped:
		was_tripped=true
		trip_fade=0. if current.chapter>1 or t==3. else 1.22
		if trip_fade>0. and spark.size()>0:spark[0].restart()
	elif not current.tripped:
		was_tripped=false
		trip_fade=0.
	if trip_fade>0.:trip_fade=0. if current.chapter>1 else maxf(0.,trip_fade-dt)
	var study_on=not menu and not current.tour and (not current.tripped or trip_fade>0.)
	var study_k=1.
	if not study_on:study_k=0.
	elif current.tripped:
		var u=trip_fade/1.22
		study_k=(u*.85 if sin(u*41.)>-.15 else u*.08)*(1. if u>.16 else u/.16)
	elif current.unlocked:
		study_k=.88+.12*sin(t*19.)-(.28 if fmod(t,2.1)<.09 else 0.)
	var cut=not menu and current.blackout>0.
	morning.visible=dawn
	world.ambient_light_color=Color("ffe5c9" if dawn else ("14191c" if outage else "99a9ad"))
	world.ambient_light_energy=1.26 if dawn else (.016 if outage else (.116 if menu else .298))
	world.background_color=Color("ffe8c2" if dawn else "040609")
	world.fog_light_color=Color("f9deb8" if dawn else ("080b0d" if outage else "202c30"))
	world.fog_light_energy=.74 if dawn else (.05 if outage else .18)
	world.volumetric_fog_ambient_inject=0.
	world.volumetric_fog_density=.004 if dawn else .022
	world.fog_density=.052 if dawn else .012
	for l in spares:l.visible=not outage and not cut
	study_fill.visible=study_on and not cut and not dawn
	study_fill.light_energy=.54*study_k
	for j in clothes.size():
		var c_node=clothes[j]
		var to_cam=cam.position-c_node.position
		var dist_c=to_cam.length()
		var look_dot=(-cam.global_basis.z).dot((-to_cam).normalized()) if dist_c>.01 else 1.
		if not menu and outage and dist_c<11.5 and absf(to_cam.y)<2.8 and look_dot<.28:
			c_node.rotation.y=lerp_angle(c_node.rotation.y,atan2(to_cam.x,to_cam.z),minf(1.,dt*2.6))
		var rustle=2.8 if not menu and dist_c<4.8 and look_dot>.85 else 1.
		c_node.rotation.z=.04*rustle*sin(t*1.17*rustle+j*1.42)
		c_node.rotation.x=.051*rustle*cos(t*1.76*rustle+j*3.)
	for j in drip.size():drip[j].position.y=drip[j].get_meta("start")-1.74*pow(fmod(t*1.35+j*.39,1.),2.)
	fire_door.visible=not menu and current.chapter==1 and not current.tour
	for door in stair_gates:door.visible=not menu and current.chapter<3 and not current.tour
	cover.visible=menu or not current.art
	portrait.visible=not cover.visible
	secret.position.z=move_toward(secret.position.z,-16.92 if menu or not current.letter else -16.56,dt)
	for j in shards.size():shards[j].visible=menu or not (current.glass_mask&(1<<j))
	waterfall.visible=not menu and current.water>0
	if waterfall.visible:
		waterfall.scale.x=1.06+.38*sin(t*27.)
		waterfall.rotation.z=.051*sin(t*18.)
		basin_water.scale.x=clampf((7.-current.water)*.84,.075,1.)
		basin_water.scale.z=basin_water.scale.x
		fog_words.scale.y=clampf((6.2-current.water)*1.48,.01,1.)
	basin_water.visible=not menu and current.washed
	fog_words.visible=basin_water.visible and current.water<6.15
	apparition(menu)
	var spirit=current.ghost_actor()
	var pending=not menu and current.result=="" and spirit!=null and spirit.blink>0
	var bot=current.actors.get(Rules.BOT)
	var dissolving=not menu and current.result=="" and bot!=null and (bot.mist>0 or current.manifest>19.35 or (powered and current.clock>89.4))
	black_mist.emitting=pending
	afterimage.emitting=pending or dissolving
	if dissolving:afterimage.position=pt(bot.v,bot.f*4.+1.1)
	if pending:
		black_mist.position=Vector3(current.dark_loc.x,1.+4.*current.dark_loc.y,current.dark_loc.z)
		afterimage.position=pt(spirit.v,spirit.f*4.+1.)
	playing_box.visible=not menu and (current.lure>0 or current.watch>0)
	if playing_box.visible:
		playing_box.position=Vector3(current.lure_pos.x,current.lure_pos.y*4.+.035,current.lure_pos.z)
		playing_box.rotation.y=t*2.3
	for j in ripples.size():
		var ring=ripples[j]
		ring.visible=playing_box.visible
		var f=fmod(t*.6+j*.333,1.)
		ring.position=playing_box.position
		ring.scale=Vector3(2.4*f+.01,.36,2.4*f+.01)
		ring.transparency=f
	for j in doors.size():
		var angle=(95. if j%2 else 30.) if menu else current.angles[j]
		var side=1. if j%2==0 else -1.
		doors[j].rotation.y=-side*sign(current.doors[j][1].get_center().y)*deg_to_rad(angle)
	for lock in locks:lock.visible=not menu and not current.unlocked
	window_cover.visible=not menu and not current.tour and not current.unlocked
	var emergency=powered and not dawn and current.result=="" and current.directed()
	var red=fmod(current.clock,1.36)<.68
	var signal_color=Color("ff3926" if red else "45eb98")
	for j in signal_lights.size():
		var alert=outage and current.tripped and not cut and (((j==3 and not current.record) or (j in [4,5] and (current.boxes[j]==0 or (j==5 and not current.card)))) and current.chapter==2 or (current.chapter==3 and j in [6,7,8]))
		for row in signal_lights[j]:
			for obj in row:obj.visible=alert or emergency
			row[0].material_override=mat(("da2715" if red else "21bb6c"),2.1) if emergency else mat("751911",.51)
			row[1].light_color=signal_color if emergency else Color("75251c")
			row[2].light_color=signal_color if emergency else Color("84b4ad")
			if emergency:
				row[1].light_energy=2.2
				row[2].light_energy=1.08
				row[3].emitting=false
			elif alert:
				row[1].light_energy=.17+.15*sin(6.*t+j)
				row[2].light_energy=.37 if fmod(t+j,3.7)<.137 else .017
				row[3].emitting=row[2].light_energy>.2
	for i in lamps.size():
		var lamp=lamps[i]
		var p=lamp[0].position
		var room_id=Rules.ROOMS.find(Rules.where(Vector2(p.x,p.z),int(p.y>4)))
		var in_study=study_on and room_id==0
		var lit=lamp[1] if menu else (not outage or in_study or (room_id in range(7) and current.boxes[room_id]>=6.))
		if blink and menu:lit=sin(t*52.)>.39
		var twitch=not menu and current.tripped and not dawn and spirit!=null and fmod(t,2.58)<.176 and p.distance_to(pt(spirit.v,spirit.f*4.+1.5))<9. and sin(117*t)>.2
		var flicker=outage and not in_study and i%13==4 and fmod(t+.81*i,4.97)<.24 and sin(83*t)>.02
		lamp[0].light_color=Color("aed7bb" if outage and not in_study else "c4dcd4")
		var base_e=2.84*study_k if in_study else (1.34 if menu else 2.84)
		lamp[0].light_energy=(3. if current.blackout>.156 else 0.) if cut else ((0. if twitch else base_e) if lit else (.25 if flicker or twitch else 0.))
		if emergency and not cut:
			lamp[0].light_color=signal_color
			lamp[0].light_energy=1.23+.46*absf(sin(current.clock*4.62))
		if outage and not menu:
			var loc=current.phantom_pos
			var distance=p.distance_to(Vector3(loc.x,3.17+loc.y*4.,loc.z))
			if current.mirror_dark() and p.x>21 and p.z< -9:lamp[0].light_energy=0.
			if current.vision==Rules.Vision.CROSSING and distance<4.3 and current.phantom>.82:
				lamp[0].light_energy=3.25 if sin(current.phantom*54.)>.05 else 0.
			if current.vision==Rules.Vision.WINDOW and distance<5. and current.phantom<.21:
				lamp[0].light_energy=1.68 if current.phantom>.12 else 0.
			if current.manifest>18.65 and p.y<4 and absf(p.z)<9.:
				lamp[0].light_energy=2.7 if sin(current.manifest*24.+i)>.14 else 0.
		for o in lamp[2]:o.material_override=mat("c2e3cb",2.16 if lit else .76) if lamp[0].light_energy>0 else mat("555e59")
	for i_m in shadows.size():
		var m=shadows[i_m]
		var study_moon=i_m==0 and study_on
		m.visible=(not outage or study_moon) and not cut and m.position.distance_to(cam.position)<25.
		if study_moon:m.light_energy=3.21*study_k
		elif not outage:m.light_energy=3.21
	for j in range(2):
		var raised=0. if menu else (current.gate if j==0 else float(current.side>0))
		shutters[j].position.y=raised*2.977+.034
		night_lights[j].visible=not cut
		night_lights[j].light_color=signal_color if emergency else Color("6e0f0a" if outage else "94544a")
	for j in chain.size():chain[j].position.y=3.027-.111*j-fmod(current.gate*5.,.111)
	iron_gate.visible=not current.rail or menu
	if not menu:
		for row in clue_labels:row[1].text=row[2]%(current.seat if row[0]==0 else current.year)
		minute_hand.rotation.z=-current.codes[1]*PI/6.
		hour.rotation.z=-(9+current.codes[1]/12.)*PI/6.
		tray.position.z=move_toward(tray.position.z,.35 if current.drawer_open else 0.,dt*1.13)
		tray.get_meta("loot").visible=current.drawer_open and not current.class_key
		register_light.visible=study_on
		register_light.light_energy=.24*study_k
		case_lid.rotation.x=move_toward(case_lid.rotation.x,-1.93 if current.box_open else 0.,dt*5.3)
		office_loot.visible=current.box_open and not current.card
	for i in rack_nodes.size():
		var node=rack_nodes[i]
		var state=0 if menu else current.barricades[i]
		var r=Rules.RACKS[i]
		var q=move_toward(absf(node.rotation.x),PI*.5 if state else 0.,dt*4.)
		node.rotation.x=-q*sign(r.z)
		node.position.y=r.y*4.+sin(q)*.33
		node.position.z=r.z+sign(r.z)*(1.38-.51*sin(q))
		node.visible=state!=2
		for label in node.get_child(0).get_children():
			if label is Label3D:label.visible=state==0
	for i in fixtures.size():
		var list=fixtures[i]
		if i not in [4,5,7]:
			list[2].visible=false
			continue
		reset_levers[i]=maxf(0.,reset_levers[i]-dt)
		var done=(current.power if i==7 else current.boxes[i]>=6.) if not menu else false
		var broken=not menu and not done and (i==7 or current.boxes[i]>=0.)
		var c="81eb86" if done else ("ea5828" if broken else "4c4941")
		list[1].material_override=mat(c,3.2 if broken or done else .08)
		var viewing=false
		if not menu:
			for a in current.actors.values():
				if a.panel==i and i<7:viewing=true
		var open=viewing or done or i==7
		list[3].rotation.y=move_toward(list[3].rotation.y,-2.72 if open else 0.,dt*7.3)
		list[2].light_color=Color("ffedcc" if open else c)
		list[2].light_energy=0. if cut else (.72 if viewing else (.08 if broken else .035))
		if i==7 and not menu:entry_card.material_override=mat("3cba6a" if current.swiped else "222524",.36)
		var voltage=220 if done else (current.voltage(i) if not menu and i<7 else 0)
		voltage_marks[i].text="%d V"%voltage
		list[4].rotation.z=lerpf(list[4].rotation.z,deg_to_rad(45.-17.*voltage/55.)+.008*sin(t*14.),minf(1.,dt*12.))
		var green=current.helper(i) if viewing else -1
		for j in 4:
			var part=lever_nodes[i][j]
			var on=(done or reset_levers[i]>0) if j==3 else (not menu and ((current.repaired()>j) if i==7 else (current.switches[i]&(1<<j))!=0))
			if i==7 and j<3:part[1].modulate=Color("75f395" if on else "fcad73")
			part[0].rotation.x=move_toward(part[0].rotation.x,(-.875 if on else .875)*(-1. if j==3 else 1.),dt*10.7)
			if not menu and i<7 and j<3:
				part[1].text="%+dV"%current.volts[i][j]
				part[1].modulate=Color("65ff91" if j==green else "ffe7b1")
		if broken and outage and not open and fmod(t+i*1.625,5.8)<dt:spark[i].restart()
	for i in drawers.size():
		var slide=drawers[i]
		var open=not menu and current.slides[i]
		slide.position.z=move_toward(slide.position.z,.35 if open else 0.,dt*1.17)
		var item=current.loot[i] if open else 0
		if slide.get_meta("item",-1)==item:continue
		slide.set_meta("item",item)
		if slide.has_meta("thing"):
			slide.get_meta("thing").queue_free()
			slide.remove_meta("thing")
		if item>0:
			var o=model(items[item-1],Vector3(0,.054,.216),0.,slide)
			o.rotation.x=-PI/2
			slide.set_meta("thing",o)
			var l=OmniLight3D.new()
			l.position=Vector3(0,0,.26)
			l.light_color=Color("ffcc78" if item==7 else "b9ae86")
			l.light_energy=.04
			l.light_volumetric_fog_energy=0.
			l.omni_range=1.19
			o.add_child(l)
	for id in drops.keys():
		var b=current.actors.get(id)
		if menu or current.result!="" or b==null or (b.grabbed<=0 and b.down<=0):
			drops[id].queue_free()
			drops.erase(id)
	if not menu:
		for id in current.actors:
			var b=current.actors[id]
			if current.result!="" or (b.grabbed<=0 and b.down<=0):continue
			if not drops.has(id):
				var obj=model("torch",pt(b.v,Rules.height_at(b.v,b.f)+b.jh))
				spot(obj,Vector3(0,0,-.246),"ffe3ac",3.43,9.,21.,false)
				obj.set_meta("age",0.)
				drops[id]=obj
			var obj=drops[id]
			var age=obj.get_meta("age")+dt
			obj.set_meta("age",age)
			var delta=Vector2(.66,-.2).rotated(-b.yaw)*(1.-exp(-2.*age))
			var q=b.v+delta
			if not current.walkable(q,b.f,false,b.jh):q=b.v
			obj.position=pt(q,Rules.height_at(q,b.f)+b.jh+.084+maxf(0.,1.1-4.9*age*age)+.134*absf(sin((age-.474)*11.))*exp(-3.*maxf(0.,age-.474)))
			obj.rotation=Vector3(.27*exp(-2*age)*sin(age*15),b.yaw+3.2*(1.-exp(-2.*age)),8.*(1.-exp(-2.*age)))

	
func hands(p,dt,offset,lag):
	hand.visible=not (p.g or p.hide>=0 or p.down>0 or p.grabbed>0 or p.panel>=0 or p.assist or p.fracture>0 or (p.slot==0 and not p.has_lamp))
	var item=p.slot if p.slot>0 and p.slots[p.slot]>0 else 0
	if p.motion==6 and p.reach>0:item=1
	if p.burn>0:item=2
	if item!=held:
		held=item
		for i in range(equipment.size()):equipment[i].visible=i==item
		hand.position.y=-.36
	var reach=sin(PI*clampf(p.reach/.48,0.,1.))
	var pos=Vector3(.301,-.206+offset*.41,-.389)
	if item==0:pos.x=.275
	if p.burn>0:pos+=Vector3(-.079,.048,0.)
	if p.patch>0:pos.x-=.063+.028*sin(t*9.)
	hand.position=hand.position.lerp(pos,minf(1.,dt*16.))
	hand.rotation=Vector3(.126+lag.y*.65+.012*sin(t*1.62),.34+lag.x*.69,-.124+.09*reach)
	ember.visible=p.burn>.11
	ember.emitting=ember.visible
	equipment[2].scale.y=clampf(p.burn*1.75,.01,1.) if p.burn>0 else 1.
	key_light.visible=hand.visible
	key_light.light_color=Color("ffba74" if p.burn>0 else ("ff9f58" if item==2 else "d5d7d6"))
	key_light.light_energy=.48 if p.burn>0 else (.42 if (p.light and item==0) or not current.tripped else (.34 if item==2 else (.22 if item>0 else .064)))
	var beam_on=p.light and item==0 and not (current.mirror_dark() and not p.f and p.v.x>21 and p.v.y< -9) and not p.g and p.panel<0 and p.grabbed<=0 and current.blackout<=0
	if beam_on:
		torch_warm=1. if dt<=0. or trip_fade<=0. else move_toward(torch_warm,1.,dt*3.4)
	else:
		torch_warm=0.
	torch.visible=beam_on
	fill.visible=beam_on
	var dim=p.battery<.25
	var flicker=(.37+.14*sin(t*47.) if sin(t*13.)>.23 else .24) if dim else 1.
	if p.stalk>0.:
		flicker*=(.18+.74*maxf(0.,sin(t*67.))) if sin(t*19.)>-.18 else .06
	flicker*=torch_warm
	fill.light_energy=.85*flicker
	torch.light_energy=7.2*flicker
	torch.light_color=Color("ff9252" if dim else "ffe6b3")
	fill.light_color=torch.light_color
	torch.rotation=Vector3(.016+lag.y*.48+.006*sin(t*1.82),.043+lag.x*.58,.0)
	fill.rotation=torch.rotation
	glow.visible=true
	glow.position=cam.position
	glow.light_energy=2.28 if p.g else (.082 if item>0 and not beam_on else .03)
	glow.omni_range=10.1 if p.g else (2.25 if item>0 and not beam_on else .95)

func inspect(i):
	var o=fixtures[i][0]
	cam.global_transform=o.global_transform*Transform3D(Basis.IDENTITY,Vector3(-.62,0,2.34))
	cam.fov=50.

func switch_pick(i,point):
	var o=fixtures[i][0]
	var best=INF
	var j=-1
	for k in 4:
		var center=cam.unproject_position(o.to_global(Vector3(-.44+.303*k,-.207,.319)))
		var unit=absf(cam.unproject_position(o.to_global(Vector3(-.34+.303*k,-.207,.319))).x-center.x)*10.
		var d=(point-center)/unit
		if absf(d.y)<.262 and absf(d.x)<.148 and absf(d.x)<best:
			best=absf(d.x)
			j=k
	return j

func dust(parent,at,fire=false,smoke=false):
	var particles=GPUParticles3D.new()
	parent.add_child(particles)
	particles.position=at
	particles.lifetime=.32 if fire else (.69 if smoke else 1.2)
	particles.amount=65 if fire else (103 if smoke else 43)
	particles.emitting=not fire and not smoke
	particles.local_coords=fire
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(.061,.092,.009) if fire else Vector3(.31,.61,.25)
	pm.gravity=Vector3(.06,1.13,.016)
	pm.direction=Vector3(0,1,0)
	pm.spread=41.
	pm.initial_velocity_min=.13
	pm.initial_velocity_max=.51
	pm.scale_min=.17
	pm.scale_max=1.19
	pm.angle_min=-35
	pm.angle_max=35
	var fade=Gradient.new()
	fade.colors=PackedColorArray([Color("fb3917" if fire else "141819bd"),Color("ffbd55" if fire else "050507cf"),Color("7b290000" if fire else "08090a00")])
	fade.offsets=PackedFloat32Array([0.,.38,1.])
	var tex=GradientTexture1D.new()
	tex.gradient=fade
	pm.color_ramp=tex
	particles.process_material=pm
	var quad=QuadMesh.new()
	quad.size=Vector2(.032,.125) if fire else (Vector2(.49,.54) if smoke else Vector2(.009,.055))
	var material=StandardMaterial3D.new()
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo=true
	material.disable_fog=smoke
	if smoke:material.albedo_color=Color("060609df")
	var soft=GradientTexture2D.new()
	soft.width=48
	soft.height=48
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(.99,.5)
	var grad=Gradient.new()
	grad.colors=PackedColorArray([Color(1,1,1,.93 if fire else .71),Color(1,1,1,0)])
	soft.gradient=grad
	material.albedo_texture=soft
	quad.material=material
	particles.draw_pass_1=quad
	return particles

func sink(v):
	box(v.x,.49,v.z,3.17,.96,.88,"727b76")
	box(25,1.86,-21.78,3.1,1.51,.09,"452e25",6)
	box(25,1.86,-21.723,2.98,1.39,.037,"567074",4)
	for j in [-1,0,1]:
		box(25+j,.972,-21.34,.84,.02,.57,"283638")
		cylinder(self,Vector3(25+j,1.18,-21.64),.026,.027,.41,"737978")
		cylinder(self,Vector3(25+j,1.383,-21.48),.025,.026,.35,"707574").rotation.x=PI/2
		cylinder(self,Vector3(25+j,1.34,-21.31),.034,.031,.13,"584437")
		block(self,Vector3(25+j,1.43,-21.62),Vector3(.173,.023,.027),"6d3727")
	basin_water=block(self,Vector3(25,.99,-21.34),Vector3(.811,.013,.56),"54120e")
	waterfall=cylinder(self,Vector3(25,1.139,-21.31),.015,.031,.29,"841c12")
	fog_words=pivot(self,Vector3(25,1.88,-21.688))
	block(fog_words,Vector3.ZERO,Vector3(2.95,1.363,.01),"94a5a0")
	for k in 70:
		var stain=sphere(basin_water,Vector3(rng.randf_range(-.38,.38),.008,rng.randf_range(-.24,.24)),Vector3(.029,.005,.019),"481411" if k%3 else "6e231a")
		stain.scale.x*=rng.randf_range(.36,1.9)
	attached_words(fog_words,"南翼　右下第三颗铆钉",Vector3(.02,.066,.017),.238,"731c17",0,true).rotation.z=.049
	mirror_line=attached_words(fog_words,"你也把我忘了吗……",Vector3(.37,-.36,.026),.137,"6f171a",0,true)
	mirror_line.rotation.z=-.053
	for j in 41:
		var h=rng.randf_range(.04,.47)
		var x=rng.randf_range(-1.01,1.01)
		block(fog_words,Vector3(x,-h*.5+.05*x,.015),Vector3(.003 if j%4 else .007,h,.003),"5c2521" if j%4==0 else "809893")

func haunted():
	fire_door=pivot(self,Vector3(0,0,-5.09))
	for x in [-19.7,0,19.7]:
		block(fire_door,Vector3(x,1.91,0),Vector3(3.83,3.82,.14),"283934")
		for j in 6:
			block(fire_door,Vector3(x, .29+.58*j,-.085),Vector3(3.71,.055,.05),"4b544f")
			sphere(fire_door,Vector3(x+1.41,.29+.58*j,-.138),Vector3(.024,.024,.025),"98503b")
		attached_words(fire_door,"南 翼",Vector3(x,2.34,-.11),.31,"abafa2",PI,true)
	for a in [-1,1]:
		var gate_node=pivot(self,Vector3(a*26.44,0,-5.83))
		stair_gates.append(gate_node)
		for j in 16:block(gate_node,Vector3(-1.57+j*.21,1.65,0),Vector3(.045,3.32,.044),"464843")
		for y in [.52,2.15]:block(gate_node,Vector3(0,y,0),Vector3(3.26,.072,.049),"603f2e")
		attached_words(gate_node,"二 楼",Vector3(0,2.42,-.073),.19,"bdb79e",PI)
	for f in [0,1]:
		for j in range(66):
			var x=rng.randf_range(-19,19)
			var z=rng.randf_range(-20.,-5.93)
			box(x,f*4.+.009,z,rng.randf_range(.056,.238),.004,rng.randf_range(.071,.32),"99998a",3,0,rng.randf_range(-1.6,1.6))
			if j%3==0:box(x+.16,f*4.+.019,z,.059,.022,.017,"d7d4c0",3,0.,x)
	for x in [-20.,-6.7,8.96,18.87]:
		var arrow=words("→" if x<15 else "↘",Vector3(x,1.54,-8.817),0,.27,"91998c",true)
		arrow.rotation.z=.093*sin(x)
	for q in Rules.SHARDS:
		var heap=pivot(self,Vector3(q.x,q.y*4.+.018,q.z))
		shards.append(heap)
		for j in 52:
			var chip=block(heap,Vector3(rng.randf_range(-.79,.79),0,rng.randf_range(-.65,.65)),Vector3(.032,.009,rng.randf_range(.06,.23)),"739693",.043)
			chip.rotation=Vector3(.17,rng.randf()*PI,.32)
	for row in [[-9.1,0,-5.61],[-8.28,0,-5.73],[4.5,0,-5.69],[6.12,0,-5.64],[11.6,1,-5.53],[-4.2,0,5.62]]:
		var top=Vector3(row[0],2.91+4*row[1],row[2])
		var shirt=model("wet_shirt",top,.36+row[0]*.27)
		shirt.scale=Vector3.ONE*1.29
		clothes.append(shirt)
		block(self,top+Vector3(0,.434,0),Vector3(.016,.933,.016),"503a35")
		block(self,top,Vector3(1.67,.016,.016),"444638")
		drip.append(block(shirt,Vector3(.16,-.89,0),Vector3(.009,.038,.009),"a1b8b7"))
	for d in drip:
		d.reparent(self)
		d.position.x-=.08
		d.set_meta("start",d.position.y)
	portrait=pivot(self,Vector3(-17.1,5.31,-12.153))
	portrait.rotation.x=.18
	for k in [-1,1]:
		for j in 14:
			var len_y=.31+.05*sin(j*.4)
			var v=Vector3(k*.207+.11*sin(j*1.2),.039,.009+j*.0004)
			block(portrait,v,Vector3(.008,len_y,.002),"3f3833").rotation.z=.24*k+.26*sin(j*3.1)
		for j in 14:
			var a=TAU*j/14.
			block(portrait,Vector3(k*.167+.081*cos(a),.258+.096*sin(a),.016),Vector3(.007,.055,.003),"433e38").rotation.z=a
		for y in [-.17,-.25]:block(portrait,Vector3(k*.214,y,.018),Vector3(.023,.263,.003),"423930").rotation.z=k*.28
	for j in 11:block(portrait,Vector3(.323,.45-.087*j,.008),Vector3(.421,.008,.003),"726053").rotation.z=.13
	block(portrait,Vector3(.01,.088,.02),Vector3(.49,.018,.002),"5b4435").rotation.z=.3
	cover=model("wet_shirt",Vector3(-17.1,6.13,-12.02))
	cover.scale=Vector3(1.99,1.79,1.)
	secret=block(self,Vector3(3.1,4.55,-16.92),Vector3(.83,.125,.31),"40352c")
	model("key",Vector3(0,.091,0),.22,secret).rotation.x=PI/2
	block(self,Vector3(-3.1,5.128,-17.19),Vector3(.61,.397,.023),"c9c0a7").rotation.x=-.18
	words("送 别",Vector3(-3.1,5.204,-17.12),0,.068,"771612",true)
	model("tape",Vector3(-10.9,1.26,17.21),PI)
	block(self,Vector3(-10.9,1.33,17.17),Vector3(.465,.37,.022),"baa887")
	words("急诊记录",Vector3(-10.9,1.41,17.145),PI,.069,"621b12")
	block(self,Vector3(-14,.846,-13.46),Vector3(.47,.009,.34),"cec7ab").rotation.y=.21
	words("检讨",Vector3(-14,.858,-13.46),0,.08,"681911",true).rotation.x=-PI/2
