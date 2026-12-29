extends Node
const School=preload("res://school.gd")
const Rules=preload("res://rules.gd")
const Room=preload("res://room.gd")
const INK=preload("res://fonts/ink.ttf")
const PALE="e5e4d9"
const MUTED="a6b8b7"
const RED="d15841"
const GOLD="f3ca79"
var room=Room.new()
var sim
var school
var ui
var bold
var front
var layer
var shade
var screen
var notice
var h={}
var screen_name=""
var nickname="走读生"
var addr=""
var code=""
var network_error=""
var show_net=false
var player_mesh={}
var previous={}
var sounds={}
var yaw=0.
var pitch=0.
var sensitivity=.00235
var bob=0.
var wait_step=0.
var pulse=0.
var elapsed=0.
var last_note=0
var note_time=0.
var intro=0.
var opening=0.
var hit=0.
var old_g=false
var paused=false
var target=0
var practice=false
var tour_mode=false
var exiting=false
var ambient
var drawing
var lag=Vector2.ZERO
var force_map=false
var last_hide=-1
var echoes=[]
var local_tip=""
var tip_time=0.
var alert=0.
var guide=0
var last_room=""
var intro_step=0
var previous_phase=false
var footsteps=0
var turn_yaw=0.
var hud_stamp=0.
var quiet=false
var photo=""
var server=false
var light_amount=1.0
var fxs=true
var testing=false
var dragging=false
var selected=1
var end_time=0.
var config=ConfigFile.new()

func _ready():
	sim=room.sim
	room.name="Room"
	add_child(room)
	var args=OS.get_cmdline_user_args()
	if "--server" in args or OS.has_feature("dedicated_server"):
		server=true
		var pin=arg("--pin","")
		if pin.is_empty(): pin=OS.get_environment("AFTERBELL_PIN")
		if not room.host("",true,pin,int(arg("--port","28661"))):
			printerr("UDP port unavailable")
			get_tree().quit(1)
		return
	if OS.has_feature("editor") and "--probe" in args:
		testing=true
		var qa=load("res://test_peer.gd").new()
		add_child(qa)
		qa.setup(room,args)
		return
	photo=arg("--photo","") if OS.is_debug_build() or OS.has_feature("editor") else ""
	if photo!="": AudioServer.set_bus_mute(0,true)
	config.load("user://prefs.cfg")
	nickname=config.get_value("play","name","走读生")
	addr=config.get_value("play","addr","")
	light_amount=config.get_value("play","brightness",1.)
	sensitivity=config.get_value("play","sense",.00235)
	quiet=config.get_value("play","quiet",false)
	fxs=config.get_value("play","details",true)
	if photo!="":light_amount=1.;fxs=true
	if quiet: AudioServer.set_bus_mute(0,true)
	Engine.max_fps=80
	ui=SystemFont.new()
	ui.font_names=["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Heiti SC"]
	bold=SystemFont.new()
	bold.font_names=ui.font_names
	bold.font_weight=600
	school=School.new()
	add_child(school)
	school.setup(sim,ui)
	apply_fx()
	room.changed.connect(refresh)
	room.begun.connect(begin_play)
	room.finished.connect(finish)
	room.kicked.connect(failure)
	layer=CanvasLayer.new()
	add_child(layer)
	get_tree().auto_accept_quit=false
	front=Control.new()
	layer.add_child(front)
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade=ColorRect.new()
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.material=ShaderMaterial.new()
	shade.material.shader=preload("res://veil.gdshader")
	front.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen=Control.new()
	front.add_child(screen)
	screen.custom_minimum_size=Vector2(1440,900)
	screen.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ambient=preload("res://sound.gd").new()
	add_child(ambient)
	ambient.setup(self)
	home()
	if photo!="": photos()

func arg(key,fallback):
	var args=OS.get_cmdline_user_args()
	var i=args.find(key)
	return args[i+1] if i>=0 and args.size()>i+1 else fallback

func store_prefs():
	if photo!="": return
	for p in [["name",nickname],["addr",addr],["brightness",light_amount],["sense",sensitivity],["quiet",quiet],["details",fxs]]:
		config.set_value("play",p[0],p[1])
	config.save("user://prefs.cfg")

func apply_fx():
	school.world.ssao_enabled=fxs
	school.world.volumetric_fog_enabled=fxs
	school.world.glow_enabled=fxs
	get_viewport().msaa_3d=Viewport.MSAA_2X if fxs else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=1. if fxs else .75

func sound(k,db=0.,rate=1.,v=null,f=0):
	if is_instance_valid(ambient):ambient.play(k,db,rate,v,f)

func style(bg,border="00000000",w=0):
	var b=StyleBoxFlat.new()
	b.bg_color=Color(bg)
	b.border_color=Color(border)
	b.set_border_width_all(w)
	b.set_content_margin_all(0)
	return b

func lay(o,x,y,w,ht):
	screen.add_child(o)
	o.position=Vector2(x,y)
	o.size=Vector2(w,ht)
	return o

func rect(x,y,w,ht,color):
	var r=ColorRect.new()
	r.color=Color(color)
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return lay(r,x,y,w,ht)

func label(txt,x,y,w,ht,fs=22,col=PALE,align=0,face=null):
	var n=Label.new()
	n.text=txt
	n.add_theme_font_override("font",ui if face==null else face)
	n.add_theme_font_size_override("font_size",fs)
	n.add_theme_color_override("font_color",Color(col))
	n.add_theme_color_override("font_shadow_color",Color("04090be0"))
	n.add_theme_constant_override("shadow_offset_y",2)
	if screen_name=="play" or screen_name=="help":
		n.add_theme_constant_override("outline_size",4)
		n.add_theme_color_override("font_outline_color",Color("0a0807bb"))
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.horizontal_alignment=align
	n.clip_text=true
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return lay(n,x,y,w,ht)

func button(txt,x,y,w,fn,primary=false,ht=58):
	var b=Button.new()
	if screen_name=="home":
		b.text=txt
		b.add_theme_font_override("font",INK)
		b.add_theme_font_size_override("font_size",36 if w>200 else 24)
		b.add_theme_color_override("font_color",Color("efe2c6" if primary else "c7cabc"))
		b.add_theme_color_override("font_hover_color",Color("fbce97"))
		b.add_theme_color_override("font_pressed_color",Color("da5435"))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.focus_mode=Control.FOCUS_NONE
		for key in ["normal","hover","pressed"]:b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		var underline=Line2D.new()
		underline.points=PackedVector2Array([Vector2(-5,ht-10),Vector2(w*.39,ht-14),Vector2(w*.64,ht-11)])
		underline.width=2.8
		underline.default_color=Color("cc4836")
		b.add_child(underline)
		underline.visible=false
		b.mouse_entered.connect(func():underline.visible=true;sound("click",-22,.67))
		b.mouse_exited.connect(func():underline.visible=false)
		b.pressed.connect(func():sound("click",-9);fn.call())
		return lay(b,x,y,w,ht)
	b.text=txt
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",21 if ht>46 else 17)
	b.add_theme_color_override("font_color",Color("f1ede1"))
	b.add_theme_color_override("font_hover_color",Color("fff9e9"))
	b.add_theme_stylebox_override("normal",style("973225ed" if primary else "322d25e4","be513c" if primary else "b9ad8685",1))
	b.add_theme_stylebox_override("hover",style("be4532" if primary else "4b4434","efae81" if primary else "96b5ad",1))
	b.add_theme_stylebox_override("pressed",style("63251d"))
	b.add_theme_stylebox_override("disabled",style("2735368f","556060",1))
	b.pressed.connect(func(): sound("click",-8);fn.call())
	return lay(b,x,y,w,ht)

func field(txt,hint,x,y,w,count):
	var a=LineEdit.new()
	a.text=txt
	a.placeholder_text=hint
	a.max_length=count
	a.add_theme_font_override("font",ui)
	a.add_theme_font_size_override("font_size",21)
	for key in ["normal","focus"]:
		var b=style("181610ed","ae8066" if key=="focus" else "526565",1)
		b.content_margin_left=16
		b.content_margin_right=16
		a.add_theme_stylebox_override(key,b)
	return lay(a,x,y,w,56)

func flush(page):
	screen_name=page
	screen.visible=true
	h={}
	for n in screen.get_children():
		screen.remove_child(n)
		n.queue_free()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="play" and photo=="" else Input.MOUSE_MODE_VISIBLE
	shade.material.set_shader_parameter("menu",0. if page=="play" else 1.)
	for key in ["tear","burn","blink","fear","ghost","slit","blood","flash"]: shade.material.set_shader_parameter(key,0.)
	if page!="play":
		school.hand.visible=false
		school.torch.visible=false
		school.fill.visible=false
		school.glow.visible=false

func eyebrow(title):
	rect(104,129,39,2,RED)
	label("雾 岭 中 学     /     "+title,126,82,566,42,17,"bdc6bc",0,bold)

func artwork(title,subtitle):
	eyebrow(subtitle)
	label(title,96,132,760,117,76,PALE,0,INK)

func home():
	if room.state=="leaving":return
	school.dawn=false
	paused=false
	if room.state=="playing" and room.role=="client":flush("leaving")
	await room.leave()
	if exiting:return
	clear_bodies()
	flush("home")
	eyebrow("夜 自 习")
	label("等等我",80,146,422,184,129,"efeee3",0,INK).rotation=-.055
	label("啊",455,105,204,218,162,"c44731",0,INK).rotation=.053
	rect(105,346,36,2,RED)
	label("第四遍铃响以后，别回头。",158,326,530,42,20,"c6ccc2")
	button("故事闯关 · 第一章起",104,410,378,solo,true,64)
	button("选章",491,418,145,chapters,false,52)
	button("好 友 联 机",104,510,322,online,false,64)
	button("自由探索",104,586,257,tour,false,54)
	button("玩法说明",104,677,154,help_page,false,52)
	button("设置",272,677,154,settings,false,52)
	label("单人闯关     /     好友联机  2 – 6 人",104,787,530,42,16,"9caaa3")
	label("第四遍铃声   0.5.1",1078,792,239,36,15,"9da9a1",2)
	button("退出",1255,76,94,close_game,false,42)
	if network_error!="":
		label(network_error,104,733,820,54,21,"ffac82")
		network_error=""

func chapters():
	flush("chapters")
	artwork("第四遍铃声","雾 岭 中 学 怪 谈")
	for j in 3:button("第"+["一","二","三"][j]+"章    "+Rules.CHAPTERS[j],103,311+j*93,424,solo.bind(false,j+1),j==0)
	label("从这一夜接着走。前一章留下的东西，都在书包里。",106,632,748,40,20,MUTED)
	button("返回",103,721,163,home)
func tour():
	solo(true)
func solo(safe=false,first=1):
	selected=first
	tour_mode=safe
	practice=true
	store_prefs()
	room.practice(nickname,first)
	if safe:
		sim.tour=true
		sim.unlocked=true
		sim.rail=true
		sim.class_key=true
		sim.actors[1].slots=[0,3,3,3,3]
		sim.actors[1].film=3
		sim.actors[1].has_lamp=true
		sim.start_gap=0.
		sim.actors.erase(-1)
		sim.final_score=1
		intro=0.
		h.top.text="自由探索 · 没有追兵，电量无限"
		note_time=5.

func online():
	flush("online")
	artwork("好友联机","私 人 房 间")
	label("你的昵称",104,260,400,36,18,MUTED)
	var n=field(nickname,"输入昵称",104,305,464,10)
	n.text_changed.connect(func(x): nickname=x)
	label("加入已有房间",104,384,350,38,18,MUTED)
	var a=field(addr,"服务器地址或房主 IP",104,432,464,95)
	var b=field(code,"六位房间号",104,504,214,6)
	a.text_changed.connect(func(x): addr=x.strip_edges())
	b.text_changed.connect(func(x): code=x.strip_edges())
	b.text_submitted.connect(func(_s): connect_room())
	button("加入房间",330,504,238,connect_room,true,56)
	rect(105,593,462,1,"69847c77")
	button("在本机创建房间",104,627,464,host_room)
	label("本机开房需在同一局域网，或有可访问的公网地址。",104,694,717,34,17,MUTED)
	label(network_error,104,739,820,36,19,"ffae82")
	network_error=""
	button("返回",104,794,129,home,false,46)

func named():
	nickname=nickname.strip_edges()
	if nickname.is_empty(): nickname="走读生"
	store_prefs()
	practice=false

func host_room():
	named()
	if not room.host(nickname):
		network_error="端口 28661 已被占用，请先关闭其他房间"
		online()

func connect_room():
	named()
	if addr.is_empty() or code.length()!=6 or not code.is_valid_int():
		network_error="请输入服务器地址和六位房间号"
		online()
		return
	flush("waiting")
	artwork("正在连接…","私 人 房 间")
	button("取消",104,355,198,home)
	var ip=addr.get_slice(":",0)
	var port=28661 if not addr.contains(":") else int(addr.get_slice(":",1))
	if port<1 or port>65535: failure("端口范围应为 1 至 65535"); return
	room.join(nickname,ip,code,port)

func failure(msg):
	network_error=msg
	home()

func refresh():
	if room.state=="reconnecting":
		flush("reconnecting")
		artwork("正在重连…","网 络 中 断")
		h.retry=label("",105,267,930,45,23,MUTED)
		button("取消并退出",104,355,236,home)
		return
	if room.state=="end": finish();return
	if room.state!="lobby": return
	clear_bodies()
	paused=false
	flush("lobby")
	artwork("房间  "+room.pin,"集 合 点")
	var local_host=room.role=="host"
	var address=addr
	if local_host:
		address="本机"
		for ip in IP.get_local_addresses():
			if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
				address=ip
				break
	label(("本机地址   " if local_host else "服务器   ")+address,104,261,675,40,20,MUTED)
	var cp=button("复制邀请",575,258,132,func(): DisplayServer.clipboard_set("《等等我啊》  地址 "+address+"  房间号 "+room.pin),false,43)
	cp.pressed.connect(func(): cp.text="已复制")
	var i=0
	for id in room.peers:
		var y=326+i*54
		rect(104,y,603,50,"25241ccb")
		label("%02d"%[i+1],124,y,80,50,17,"91a6a1")
		label(room.peers[id]+("  ·  你" if room.local==id else ""),187,y,355,50,21)
		label("房主" if room.leader==id else ("已准备" if room.ready_list[id] else "等待中"),510,y,161,50,19,GOLD if room.leader==id else MUTED,2)
		i+=1
	label(str(i)+" / 6     ·     满两人且全员准备后，房主可以开始",104,670,660,37,19,MUTED)
	var lead=room.local==room.leader
	var choice="合作闯关  ·  三章怪谈" if room.team else "对抗  ·  随机一人扮鬼"
	if lead:button(choice+"   ⇄",761,326,367,room.change_mode)
	else:label(choice,761,326,446,58,21,GOLD)
	var select_title="第"+["一","二","三"][room.first-1]+"章  "+Rules.CHAPTERS[room.first-1]
	if lead:button(select_title+"   ⇄",761,401,367,room.chapter_next)
	else:label(select_title,761,401,446,58,21)
	var go=button("开始游戏" if lead else ("取消准备" if room.ready_list[room.local] else "准备"),104,734,373,room.request,true)
	go.disabled=lead and not room.can_start()
	button("离开房间",496,734,211,home)

func help_page():
	flush("help")
	rect(0,0,1440,900,"100e0c8c")
	artwork("第四遍铃声","留 堂 生 须 知")
	var rows=[
		["留堂室","E 读簿子，低头看讲桌。班长坐哪排、后墙分针、没来的人，都是锁上的数。"],
		["调频台","电表拨到 220 V 再拉总杆。拖动广播指针，注意磁带背面的刻痕。"],
		["琴房","看完速写和报纸，在钢琴上依次点四个白键。WASD 或 Esc 随时起身。"],
		["随身物","1-4 取出器物会自动收起手电；按 F 随时切回手电，G 或右键使用，R 换电池。"],
		["夜自习禁忌","背后有人叫『等等我啊』时千万别回头！关灯静立或稳步朝前走，直到叹息散去。"],
		["求生","扑脸时左键闪光。躲藏时右键屏息四秒。Shift + E 摔门。摔伤后用绷带，倒地连按空格。"],
		["林晓薇","对抗模式左键扑抓，Q 瞬移，右键放幻影。按住 Tab 可随时翻看草图与随身记事。"]]
	for i in range(rows.size()):
		var y=235+49*i
		label(rows[i][0],104,y,141,42,22,GOLD,0,INK)
		label(rows[i][1],245,y,1105,42,20)
	label("救人时按住 E。西门开了，先回头看一眼。人到齐了再跨出去。",104,588,1188,36,20,GOLD)
	label("WASD  移动     Shift  冲刺     C  蹲下     F  手电     E  交互     空格  跳跃",104,642,1167,40,21,MUTED)
	label("Tab  草图     按住 Tab 时 Q 换层     V  呼救     Esc  菜单     F11  全屏",104,686,1134,40,21,MUTED)
	button("返回",104,764,201,home)

func settings():
	flush("settings")
	artwork("游戏设置","调 整")
	label("画面亮度",104,277,300,44)
	label("视角灵敏度",104,375,300,44)
	for i in range(2):
		var slider=HSlider.new()
		slider.min_value=.65 if i==0 else .00065
		slider.max_value=1.75 if i==0 else .005
		slider.step=.05 if i==0 else .00005
		slider.value=light_amount if i==0 else sensitivity
		lay(slider,104,328+i*98,412,32)
		if i==0: slider.value_changed.connect(func(v):light_amount=v)
		else: slider.value_changed.connect(func(v):sensitivity=v)
	button("音效    "+("关" if quiet else "开"),104,492,200,switch_sound)
	button("画质    "+("标准" if fxs else "流畅"),321,492,195,switch_fx)
	button("切换全屏   F11",104,568,412,fullscreen)
	button("保存并返回",104,709,412,back,true)

func switch_sound():
	quiet=not quiet
	AudioServer.set_bus_mute(0,quiet)
	settings()

func switch_fx():
	fxs=not fxs
	apply_fx()
	settings()

func fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func back():
	store_prefs()
	if paused: pause_page()
	else: home()

func hud():
	flush("play")
	h.task=label("",52,38,832,45,27,PALE,0,INK)
	h.role=label("",54,85,713,32,17,MUTED)
	h.top=label("",320,104,800,40,21,PALE,1,bold)
	h.state=label("",268,149,904,39,19,GOLD,1)
	h.status=label("",55,136,250,310,17,"d6c5ab")
	h.status.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	h.net=label("",750,10,635,32,16,MUTED,2)
	drawing=preload("res://drawing.gd").new()
	drawing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lay(drawing,0,0,1440,900)
	drawing.page=sim.actors[room.local].f

func begin_play():
	school.dawn=false
	dragging=false
	clear_bodies()
	paused=false
	var p=sim.actors[room.local]
	yaw=p.yaw
	pitch=p.pitch if room.resuming else -.211
	elapsed=0.
	wait_step=0.
	hit=0.
	bob=0.
	last_note=sim.notes.back()[0] if room.resuming and not sim.notes.is_empty() else 0
	old_g=p.g
	target=room.local
	intro=0. if room.resuming else 5.
	opening=2.25 if room.role=="practice" and not tour_mode and sim.chapter==1 and photo=="" else 0.
	previous={}
	last_hide=-1
	previous_phase=false
	last_room=""
	hud_stamp=0.
	echoes=[]
	tip_time=0.
	hud()
	school.cam.position=school.pt(p.v,1.6+Rules.height_at(p.v,p.f))
	school.cam.rotation=Vector3(0,yaw,0)
	school.cam.fov=73.
	sound("shut",-9,.79)

func pause_page():
	paused=true
	room.paused=room.role=="practice"
	room.command(Vector2.ZERO,yaw,0)
	flush("pause")
	artwork("课间休息" if room.paused else "游戏菜单","单人已暂停" if room.paused else "联机仍在进行")
	button("继续游戏",104,309,325,resume,true)
	button("设置",104,384,325,settings)
	if room.paused: button("重新开始",104,459,325,solo.bind(tour_mode,selected))
	button("退出到主菜单",104,534,325,home)

func resume():
	paused=false
	room.paused=false
	hud()

func finish():
	paused=false
	flush("end")
	clear_bodies()
	var free=sim.result==Rules.TRUE_END
	school.dawn=free
	end_time=0.
	school.phantom_body.visible=false
	school.cam.fov=65.
	if free:
		school.cam.position=Vector3(-25.1,1.58,5.25)
		school.cam.rotation=Vector3(.022,PI/2,0)
		sound("ghost_hum_tail",-12)
	else:
		sim.tripped=false
		sim.power=false
		sim.unlocked=false
		sim.opened[0]=false
		sim.opened[1]=false
		sim.angles[0]=0.
		sim.angles[1]=0.
		school.cam.position=Vector3(-14.22,1.24,-17.73)
		school.cam.rotation=Vector3(.06,PI,0)
		sound("bell",-5,.87)
	label("真 结 局" if free else "夜 自 习",102,179,502,46,22,GOLD,0,INK)
	label(sim.result,92,229,806,118,74,PALE,0,INK)
	var lines=["洗出来的照片上，她终于转过了脸。","校门外，卖豆浆的人刚刚生好炉子。","这一次，我等到她走完最后一级台阶。"] if free else ["粉笔在黑板上划了一下。","我又坐在初三一班。门从外面反锁着。","讲台上的留堂簿，墨还没干。"]
	for j in 3:label(lines[j],108,396+j*48,754,44,24,PALE,0,INK)
	if room.leader==room.local:
		button("再来一局" if practice else "返回房间",105,733,327,(solo.bind(true) if sim.tour else room.request),true)
	else: label("等待房主返回房间",105,733,340,57,21,MUTED)
	button("回到主菜单",451,733,235,home)

func clear_bodies():
	for node in player_mesh.values(): node.queue_free()
	player_mesh={}

func fmt(tm):
	var s=ceili(tm)
	return "%02d:%02d"%[s/60,s%60]

func close_game():
	if exiting: return
	exiting=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ambient.stop()
	screen_name="closing"
	await room.leave()
	await get_tree().create_timer(.16).timeout
	get_tree().quit()

func _exit_tree():
	# A forced engine exit bypasses close_game and its asynchronous fade.
	# Child players have already left the tree. Let the mixer drain pending stops.
	if is_instance_valid(ambient) and not exiting:
		OS.delay_msec(120)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(ambient): close_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen_name=="play" and photo=="": pause_page()

func _input(event):
	if server or testing or exiting or photo!="": return
	if event is InputEventKey and event.pressed and not event.echo:
		opening=0.
		if event.keycode==KEY_F11: fullscreen()
		if event.keycode==KEY_F3:show_net=not show_net
		if event.keycode==KEY_ESCAPE:
			match screen_name:
				"play":
					if sim.actors[room.local].panel>=0:room.act("close");dragging=false
					else:pause_page()
				"pause": resume()
				"settings": back()
				"help","online","waiting","chapters","reconnecting": home()
			return
		if screen_name=="play":
			room.latest[1]=yaw
			room.latest[3]=pitch
			match event.physical_keycode:
				KEY_F:room.act("lamp")
				KEY_E:room.act("slam" if event.shift_pressed and sim.actors[room.local].panel<0 else "use")
				KEY_SPACE:room.act("jump")
				KEY_V:room.act("call")
				KEY_Q:
					if drawing.chart:drawing.page=1-drawing.page
					else:room.act("fake")
				KEY_1:room.act("one")
				KEY_2:room.act("two")
				KEY_3:room.act("three")
				KEY_4:room.act("four")
				KEY_R:room.act("reload")
				KEY_G:room.act("item")
	if screen_name!="play":return
	var p=sim.actors.get(room.local)
	if p==null:return
	if p.panel>=0:
		if event is InputEventMouseMotion and p.panel==10 and dragging:
			var n=drawing.tuning_pick(drawing.get_global_transform_with_canvas().affine_inverse()*event.position)
			if n>=0 and n!=sim.frequency:room.act("tune"+str(n))
			return
		if event is InputEventMouseButton and not event.pressed:dragging=false
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:room.act("close")
			elif event.button_index==MOUSE_BUTTON_LEFT:
				var point=drawing.get_global_transform_with_canvas().affine_inverse()*event.position
				if p.panel==10:
					dragging=true
					var value=drawing.tuning_pick(point)
					if value>=0:room.act("tune"+str(value))
				elif p.panel==11:
					var key=drawing.key_pick(point)
					if key>0:room.act("key"+str(key))
				elif p.panel>=9:room.act("confirm")
				elif p.panel>=7:
					var act=drawing.wheel_pick(drawing.get_global_transform_with_canvas().affine_inverse()*event.position)
					if act!="":room.act(act)
				else:
					var j=school.switch_pick(p.panel,event.position)
					if j>=0:room.act("confirm" if j==3 else "flip"+str(j))
		return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and p.grabbed<=0:
		if event.screen_relative.length()>3.:opening=0.
		lag+=Vector2(event.screen_relative.x,-event.screen_relative.y)*.0018
		lag=lag.limit_length(.21)
		yaw=wrapf(yaw-event.screen_relative.x*sensitivity,-PI,PI)
		pitch=clamp(pitch-event.screen_relative.y*sensitivity,-1.30,1.25)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and p.hide<0:room.act("ring" if p.g else "item")
		if event.button_index==MOUSE_BUTTON_LEFT:
			if p.out:next_view()
			elif p.grabbed>0:room.act("counter")
			elif p.g:
				room.latest[1]=yaw
				room.act("attack")

func next_view():
	var ids=[]
	for i in sim.actors:
		var p=sim.actors[i]
		if not p.out and not p.g: ids.append(i)
	if ids.is_empty(): return
	target=ids[(ids.find(target)+1)%ids.size()]

func _physics_process(_delta):
	if server or testing or screen_name!="play": return
	var d=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var flags=1 if Input.is_key_pressed(KEY_SHIFT) else 0
	if Input.is_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C): flags|=2
	if Input.is_physical_key_pressed(KEY_E):flags|=4
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):flags|=8
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):flags|=16
	room.command(d.limit_length(),yaw,flags,pitch)

func animate(dt,local_view):
	if room.role=="client":room.motion.render_tick(dt)
	for id in player_mesh.keys():
		if not sim.actors.has(id) or player_mesh[id].get_meta("g")!=sim.actors[id].g:
			player_mesh[id].queue_free()
			player_mesh.erase(id)
	var index=0
	for id in sim.actors:
		var p=sim.actors[id]
		index+=1
		if id==room.local: continue
		if not player_mesh.has(id):
			var inst=school.body(p.g,index)
			player_mesh[id]=inst
			inst.position=school.pt(p.v,Rules.height_at(p.v,p.f)+p.jh)
			var tag=school.words(p.name,Vector3.ZERO,0,.15,"d9e8d6")
			tag.reparent(inst,false)
			tag.name="Nick"
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.position=Vector3(0,2.05,0)
			var beam=SpotLight3D.new()
			inst.add_child(beam)
			beam.name="Beam"
			beam.spot_angle=24
			beam.spot_range=7.3
			beam.light_color=Color("ffe3b4")
			beam.light_energy=1.27
			beam.position=Vector3(.24,1.19,-.41)
			beam.rotation.x=-.17
			inst.set_meta("step",.15)
		var a=player_mesh[id]
		var table=p.hide>=0 and sim.lockers[p.hide][2]=="table"
		a.visible=p.blink<=0 and (not p.g or sim.ghost_active()) and not ((p.hide>=0 and not table) or p.out or id==local_view)
		var desired=school.pt(p.v,Rules.height_at(p.v,p.f)+p.jh)
		var pose=room.motion.remote(id) if room.role=="client" else []
		if not pose.is_empty():
			a.position=room.motion.smooth_remote(a.position,pose[0],dt)
			a.rotation.y=lerp_angle(a.rotation.y,pose[1],minf(1.,dt*30.))
		else:
			a.position=desired if a.position.distance_to(desired)>3. else a.position.lerp(desired,min(1.,dt*19))
			a.rotation.y=lerp_angle(a.rotation.y,p.yaw,min(1.,dt*18))
		if table:a.position=school.pt(sim.lockers[p.hide][1],4.*p.f)
		school.pose(a,p,dt)
		a.get_node("Nick").visible=p.hide<0 and not p.g and not sim.actors[room.local].g and p.v.distance_to(sim.actors[local_view].v)<9.
		a.get_node("Nick").position.y=1.47 if p.down>0 else (1.55 if p.low else 1.99)
		a.get_node("Nick").text=("救援 · " if p.down>0 else "")+p.name
		var p_item=p.slot if p.slot>0 and p.slots[p.slot]>0 else 0
		a.get_node("Beam").visible=p.light and p_item==0 and not (sim.mirror_dark() and not p.f and p.v.x>21. and p.v.y< -9.)
		var until=a.get_meta("step")-dt
		if not p.g and p.move and a.visible and until<=0 and not p.low:
			until=.31 if p.run else .48
			if sim.broadcast<=0:sound("stairs" if Rules.stair(p.v) else "step",-5,.82 if p.g else 1.,p.v,p.f)
		a.set_meta("step",until)

func _process(dt):
	if server or testing or school==null or exiting:return
	var menu=room.state not in ["playing","end"]
	school.tick(dt,menu)
	school.world.tonemap_exposure=light_amount*(.87 if menu else 1.)
	if screen_name=="reconnecting":
		var left=maxi(0,ceili((room.reconnect_until-Time.get_ticks_msec())/1000.))
		h.retry.text="正在尝试回到本局，剩余 %d 秒。请保持游戏打开。" % left
	if screen_name=="end":
		end_time+=dt
		shade.material.set_shader_parameter("blink",1.-smoothstep(.16,1.26,end_time))
		screen.modulate.a=smoothstep(.24,1.4,end_time)
		ambient.mix_tracks(dt,false)
		return
	screen.modulate.a=1.
	if screen_name!="play" or not sim.actors.has(room.local):
		ambient.mix_tracks(dt,true)
		return
	elapsed+=dt
	var me=sim.actors[room.local]
	if me.out and (not sim.actors.has(target) or sim.actors[target].out or sim.actors[target].g):next_view()
	var p=sim.actors.get(target,me)
	animate(dt,target)
	var predicted=room.role=="client" and target==room.local and not room.motion.actor.is_empty()
	h.net.text=""
	if show_net:h.net.text="%d FPS" % Engine.get_frames_per_second()
	if room.role=="client":
		var silence=Time.get_ticks_msec()-room.last_packet
		if silence>400:h.net.text="网络波动  ·  %.1f 秒未收到更新" % (silence/1000.)
		elif show_net:
			h.net.text+="    往返 %d ms    更新间隔 %d ms    近期最长 %d ms" % [room.rtt,room.gap_ms,room.max_gap_ms]
	var gait=room.motion.actor if predicted else p
	var active=gait.move and gait.vy==0 and p.down<=0 and p.hide<0
	bob+=dt*(15. if gait.run else 9.) if active else 0.
	wait_step-=dt
	if active and wait_step<=0 and not p.g:
		if sim.broadcast<=0:
			var k=["step","step2","step3","step4"][footsteps%4]
			if Rules.stair(p.v):k="stairs"
			sound(k,-17 if gait.low else (-4 if gait.run else -8),randf_range(.91,1.07))
			footsteps+=1
		wait_step=.318 if gait.run else (.61 if gait.low else .444)
	var offset=sin(bob*2.)*(.041 if gait.run else .021) if active else .008*sin(elapsed*2.)
	if p.sprain and active:offset-=.145*pow(maxf(0,sin(bob*.67)),2.)
	var head=.546+.12*p.reach/.19 if p.down>0 else (1.093 if gait.low else 1.61)
	var v=room.motion.position(p) if predicted else p.v
	var slit=false
	if p.hide>=0:
		var l=sim.lockers[p.hide]
		slit=l[2] in ["locker","stall"]
		v=l[1]-Vector2(0,l[3]*(.56 if slit else .11))
		if l[2]=="table":head=.293
		if p.hide!=last_hide:
			turn_yaw=0. if l[3]==1 else PI
			yaw=turn_yaw
			pitch=0.
		yaw=turn_yaw+clampf(wrapf(yaw-turn_yaw,-PI,PI),-1.12,1.12)
		pitch=clampf(pitch,-.4,.4)
	last_hide=p.hide
	var height=Rules.height_at(v,room.motion.actor.f)+room.motion.actor.jh if predicted else Rules.height_at(p.v,p.f)+p.jh
	var fall=p.fracture>0.
	var knee=sin(PI*clampf(p.land/(1.35 if fall else .235),0.,1.)) if p.land>0 else 0.
	var pos=school.pt(v,height+head+offset-knee*(1.19 if fall else .126))
	var camera=school.cam
	var mode=Input.MOUSE_MODE_VISIBLE if me.panel>=0 or photo!="" else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode!=mode:Input.mouse_mode=mode
	camera.position=camera.position.lerp(pos,1.-exp(-dt*(72 if predicted else 34))) if camera.position.distance_to(pos)<1.9 else pos
	camera.rotation=Vector3(pitch-knee*(.52 if fall else .02),yaw if not me.out else p.yaw,knee*1.14 if fall else .016*knee)
	camera.fov=lerp(camera.fov,78. if gait.run else 71.,minf(dt*6.,1.))
	if me.panel in range(7):school.inspect(me.panel)
	if p.grabbed>0 and player_mesh.has(p.attacker):
		var ghost=player_mesh[p.attacker]
		var face=ghost.get_meta("rig").Head
		var aim=face.to_global(Vector3(.022,-.022,-.134))
		var dir=Vector3.FORWARD.rotated(Vector3.UP,ghost.rotation.y)
		camera.position=aim+dir*.54+Vector3(0,-.059,0)
		camera.look_at(aim-Vector3.UP*.045)
		camera.fov=34.+12.*pow(p.grabbed,5.)
		camera.rotation+=Vector3(sin(elapsed*79.)*.022,sin(elapsed*56.)*.017,cos(elapsed*43.)*.046)*p.grabbed
	if sim.scare>0 and sim.spook_id==room.local:
		var head_node=school.phantom_body.get_meta("rig").Head
		var point=head_node.to_global(Vector3(.03,0,-.155))
		var front_dir=-head_node.global_basis.z
		camera.position=point+front_dir*(.39+smoothstep(.25,.68,sim.scare)*1.73)
		camera.look_at(point)
		camera.fov=46.
	var glimpse_letter=me.panel==17 and sim.vision==Rules.Vision.PIANO
	if glimpse_letter:
		camera.position=Vector3(2.62,5.68,-13.93)
		camera.look_at(Vector3(2.76,5.81,-8.))
		camera.fov=39.
	if p.stun>0 and p.g:camera.rotation.z=.21*sin(7.*elapsed)
	shade.material.set_shader_parameter("blood",1. if p.grabbed>0 else (.91 if p.sprain else (.56 if p.hurt and not p.g else 0.)))
	var burst=clampf(p.flash*3.3,0.,1.)
	if p.g and p.stun>0:burst=maxf(burst,clampf((p.stun-.8)*.51,0.,1.))
	if p.g and p.wind>0 and not me.out:
		camera.fov-=1.6*(1.-p.wind/.45)
		camera.rotation.z-=.073*(1.-p.wind/.45)
	if p.g and p.swing>0:camera.rotation.x-=.156*sin(p.swing/.29*PI)
	shade.material.set_shader_parameter("flash",burst)
	shade.material.set_shader_parameter("tear",clampf(sim.blackout*9.,0.,1.))
	shade.material.set_shader_parameter("burn",p.burn)

	lag=lag.lerp(Vector2.ZERO,1.-exp(-dt*11))
	school.hands(p,dt,offset,lag)
	if opening>0:
		opening=maxf(0.,opening-dt)
		var k=smoothstep(0.,2.25,opening)
		camera.position=pos+Vector3(-1.714*k,.32*sin(k*PI),-7.76*k)
		camera.rotation=Vector3(lerpf(pitch,-.024,k),PI+.165*k,-.014*sin(k*PI))
		school.hand.visible=false
	screen.visible=opening<=0. and not glimpse_letter
	var nearest=55.
	var seen=false
	var info=""
	drawing.listening=[]
	for j in sim.actors:
		var a=sim.actors[j]
		if p.g!=a.g and not a.out and sim.ghost_active():
			var d=a.v.distance_to(p.v)
			if a.f!=p.f:d=sqrt(d*d+16.)
			nearest=minf(nearest,d)
			if a.blink<=0 and d<12. and a.hide<0 and p.hide<0 and a.f==p.f and sim.visible(p.v,a.v,p.f) and sim.start_gap<=0.:seen=true
			if p.g and sim.sense>0 and sim.detected(a):drawing.listening.append([a.v,str(a.f+1)+"楼"])
		if not p.g and a.down>0 and j!=room.local:
			info+=a.name+"  ·  "+Rules.where(a.v,a.f)+"\n"
	if p.g and sim.reveal>0 and sim.actors.has(sim.exposed):drawing.listening.append([sim.actors[sim.exposed].v,"回声 %.1f 秒"%sim.reveal])
	if p.g and sim.noise_time>0:drawing.listening.append([Vector2(sim.noise_loc.x,sim.noise_loc.z),"异响 "+str(int(sim.noise_loc.y)+1)+"F"])
	if p.g and sim.roll_echo>0:
		drawing.listening.append([Vector2(sim.roll_pos.x,sim.roll_pos.z),"点名 "+str(int(sim.roll_pos.y)+1)+"F"])
	h.status.text=info
	ambient.mix_tracks(dt,false,nearest,seen,p.panic,p.hold,p.hurt and not p.g)
	hit=maxf(0,hit-dt*1.43)
	if old_g!=me.g:
		intro=4.
		old_g=me.g
	if previous.get("down",0)<=0 and me.down>0:hit=1.
	previous.down=me.down
	var stalk_fear=.52 if not p.g and p.stalk>0. else 0.
	shade.material.set_shader_parameter("fear",maxf(maxf(.36*p.panic+clampf(1.-nearest/8.,0,1)*.38,hit),stalk_fear) if not p.g else .07)
	shade.material.set_shader_parameter("ghost",1. if p.g else 0.)
	shade.material.set_shader_parameter("slit",1. if slit else 0.)
	shade.material.set_shader_parameter("blink",.97 if p.g and sim.start_gap>0 else maxf(hit*.67,minf(p.mist,1.)))
	for item in sim.notes:
		if item[0]<=last_note:continue
		last_note=item[0]
		if item[1]!="":
			h.top.text=item[1]
			note_time=3.25
		var point=item[3]
		var kind=item[2]
		var directional=kind.begins_with("piano_note") or kind in ["bone_sprain","faucet_blood","ghost_hum_tail","glass_crunch","talisman_burn","music_box_lullaby","weep","barricade_drop","barricade_smash","jump","roll_land","windup","door_slam_stun","lever","drawer_slide","piano","open","shut","locked","pop","locker_in","locker_out","land","roll","alarm","wait","here","mimic","click","gasp","wire"]
		if kind in ["here","wait","mimic"] and p.v.distance_to(point)<25. and p.v.distance_to(point)>.22:
			echoes.append([point,elapsed+3.,"呼声"])
		if kind=="barricade_smash":school.debris(school.pt(point,item[4]*4.+.47))
		if kind=="pop":
			for i in range(sim.panels.size()):
				if sim.panels[i][1].distance_to(point)<3.:
					school.spark[i].restart()
					school.reset_levers[i]=.24
		match kind:
			"white_drift":
				sound("short_static",-17,1.98,point,0)
				sound("sigh",-16,1.12,point,0)
			"mirror_pulse":
				if not p.f and p.v.distance_to(Rules.SINK)<7.:
					sound("pulse",-8,1.53)
					sound("ear_ring",-28)
				sound("sigh",-17,.83,point,0)
			"window_weep":sound("weep",-12,.97,point,0)
			"glass_echo":
				sound("sigh",-6,.81,point,0)
				sound("short_static",-9,.92,point,0)
			"radio_burst":sound("short_static",-3,.89)
			"long_sigh":sound("sigh",-5,.64,point,item[4])
			"chalk":sound("chalk",-6,.92,point,0)
			"stalk_whisper":
				sound("wait",-2,.91,point,item[4])
				sound("step3",-4,.84,point,item[4])
				sound("ear_ring",-24,1.06)
		if kind=="blink_glitch":sound("interference",-3,1.55,point,item[4])
		sound(kind,-1,1.,point if directional else null,item[4])
	for row in echoes.duplicate():
		if row[1]<elapsed:echoes.erase(row)
		else:drawing.listening.append([row[0],row[2]])
	intro-=dt
	note_time-=dt
	tip_time-=dt
	if note_time<=0.:
		h.top.text=""
	h.state.text=""
	if me.out:h.state.text=("回到留堂室" if me.hits>=3 else "已离校")+"   /   观战 "+p.name+"   ·   左键切换"
	elif me.down>0:h.state.text="V 呼救"
	elif me.safe>0 and sim.ghost_active():h.state.text="暂时安全  ·  %d 秒"%ceili(me.safe)
	elif me.g and sim.start_gap>0:h.state.text="她在等教室的门打开"
	elif sim.sense>0 and not me.g:h.state.text="正在被索敌" if sim.detected(me) else "成功避开侦测"
	elif me.hide>=0:h.state.text="屏息中" if me.hold else "右键屏息"
	elif sim.manifest>0:h.state.text="关灯躲好，按住右键屏息四秒"
	elif sim.watch>0:h.state.text="她在听。  %.1f"%sim.watch
	elif sim.side>0:h.state.text="东侧门即将关闭   %d 秒"%ceili(sim.side)
	elif tip_time>0:h.state.text=local_tip
	if sim.roll_time>0 and sim.actors.has(sim.roll_target) and not me.out and me.down<=0.:
		var who=sim.actors[sim.roll_target].name
		var left="晚点名   %d 秒   ·   "%ceili(sim.roll_time)
		if me.g:h.state.text=left+"听清是谁答到，留意声源"
		elif room.local==sim.roll_target:h.state.text=left+"你被点名了！请同学按 V 替你答到，否则位置会暴露"
		else:h.state.text=left+"按 V 替 "+who+" 答到，会暴露你的位置 4 秒"
	drawing.prompt=sim.interaction(room.local)
	var where_now="林晓薇" if me.g else ("%dF  ·  "%(p.f+1)+Rules.where(p.v,p.f))
	if where_now!=last_room:
		last_room=where_now
		hud_stamp=2.8
	else:
		hud_stamp=maxf(0.,hud_stamp-dt)
	var urgent=me.g or sim.tour or not sim.directed() or sim.power or sim.clock<180.
	h.task.text=where_now
	h.task.modulate.a=1. if urgent else clampf(hud_stamp*1.1,0.,1.)
	h.role.text=("自由探索" if sim.tour else (("西门  " if sim.power and sim.directed() else "")+fmt(sim.clock)))+"    /    "+("眩晕" if me.stun>0 else ("巡楼" if me.g else ["留堂生","轻伤","重伤","失踪"][me.hits]))
	if me.g:h.role.text+="    Q 瞬移 %ds    右键 幻影 %ds"%[ceili(me.bell),ceili(me.fake)]
	h.role.modulate.a=1. if (urgent or me.hits>0) else clampf((hud_stamp-1.2)*.8,0.,1.)
	if me.grabbed>0 or me.panel>=0 or me.mist>0 or sim.transition>0:
		h.task.text=""
		h.role.text=""
		h.top.text=""
		h.state.text=""
	drawing.tick(self,me)

func shot(file):
	if room.state=="playing" and sim.actors.has(room.local):
		var local_actor=sim.actors[room.local]
		local_actor.pitch=pitch
		local_actor.yaw=yaw
	await get_tree().create_timer(.54).timeout
	await RenderingServer.frame_post_draw
	var saved=get_viewport().get_texture().get_image().save_png(photo+"/"+file+".png")
	assert(saved==OK)
	print("shot ",file)

func photos():
	await get_tree().create_timer(1.2).timeout
	school.t=3.
	await shot("menu")
	chapters()
	await shot("chapters")
	seed(4026)
	solo()
	room.paused=true
	sim.transition=0.
	var a=sim.actors[1]
	var b=sim.actors[-1]
	a.v=Vector2(-15.7,-20.58)
	pitch=-.065
	yaw=-2.93
	await shot("study")
	a.v=Vector2(-14,-12.4)
	yaw=PI
	pitch=-.21
	sim.action(1,"use")
	a.panel=9
	await shot("register")
	a.panel=7
	await shot("dial")
	a.panel=-1
	sim.unlocked=true
	sim.class_key=true
	sim.trip()
	sim.drawer_open=true
	a.safe=0.
	a.v=Vector2(-18.7,-7.11)
	b.v=Vector2(21.,-11.)
	a.light=false
	yaw=-PI/2
	pitch=-.107
	await shot("dark")
	a.light=true
	await shot("torch")
	a.yaw=yaw
	a.pitch=pitch
	sim.hazard(1,a)
	assert(sim.vision==Rules.Vision.CROSSING)
	sim.systems(.51)
	await shot("crossing")
	sim.systems(.61)
	a.v=Vector2(25.05,-19.39)
	yaw=0.
	pitch=-.15
	sim.action(1,"use")
	sim.systems(1.8)
	sim.systems(.4)
	assert(sim.vision==Rules.Vision.MIRROR)
	await shot("mirror_flash")
	sim.systems(.8)
	await shot("mirror")
	sim.water=0.
	sim.advance(2)
	sim.transition=0.
	sim.systems(3.1)
	a.v=Vector2(-3.1,6.71)
	a.yaw=atan2(a.v.x+14.,a.v.y-8.48)
	yaw=a.yaw
	a.pitch=-.04
	pitch=a.pitch
	sim.hazard(1,a)
	assert(sim.vision==Rules.Vision.WINDOW)
	sim.systems(.2)
	await shot("window")
	sim.systems(.4)
	a.v=Vector2(-11.,15.57)
	yaw=PI
	pitch=-.147
	sim.record=true
	await shot("clinic")
	a.panel=13
	await shot("record")
	a.panel=-1
	a.safe=0.
	a.v=Vector2(0.,19.54)
	yaw=PI
	pitch=0.
	a.panel=4
	await shot("repair")
	sim.boxes[4]=6.
	sim.boxes[5]=6.
	a.v=Vector2(0,14.)
	sim.tape=true
	a.panel=10
	sim.panel_action(a,"tune994")
	sim.tune_time=7.6
	await shot("radio")
	sim.systems(8.)
	assert(sim.manifest>0 and sim.listened)
	a.v=Vector2(0.,7.1)
	yaw=atan2(a.v.x-b.v.x,a.v.y-b.v.y)
	pitch=-.034
	sim.systems(.42)
	await shot("manifest")
	sim.withdraw()
	sim.systems(1.)
	a.v=Vector2(14,15.96)
	yaw=PI
	pitch=-.39
	sim.box_open=true
	await shot("archive")
	sim.card=true
	sim.advance(3)
	a.safe=0.
	sim.transition=0.
	a.f=1
	a.v=Vector2(-17.1,-10.65)
	yaw=0.
	pitch=-.147
	sim.art=true
	await shot("sketch")
	a.v=Vector2(3.1,-15.4)
	yaw=0.
	pitch=-.21
	sim.score=true
	sim.art=true
	a.panel=11
	sim.panel_action(a,"key"+str(sim.motif[0]))
	await shot("piano")
	a.panel=16
	await shot("news")
	a.panel=11
	for k in range(1,4):sim.panel_action(a,"key"+str(sim.motif[k]))
	assert(sim.vision==Rules.Vision.PIANO and a.panel==17)
	sim.systems(.44)
	await shot("gaze")
	sim.systems(.62)
	a.panel=-1
	a.v=Vector2(14,-19.76)
	yaw=0.
	pitch=-.05
	await shot("master")
	a.panel=-1
	force_map=true
	drawing.page=1
	await shot("map")
	force_map=false
	a.yaw=0.
	sim.action(1,"use")
	sim.action(1,"use")
	assert(sim.power and sim.ghost_active())
	a.v=Vector2(16.,-7.)
	yaw=PI/2
	pitch=-.04
	sim.clock=88.7
	await shot("alarm_red")
	sim.clock=87.97
	await shot("alarm_green")
	a.f=0
	b.f=0
	a.v=Vector2(-18.7,-7.11)
	yaw=-PI/2
	pitch=-.107
	b.chase=false
	b.v=Vector2(-13.71,-7.04)
	b.yaw=PI/2
	await shot("wraith")
	b.chase=true
	b.wind=.158
	b.v=Vector2(-15.41,-7.06)
	await shot("pursuit")
	b.wind=0.
	b.chase=false
	b.v=Vector2(-17.6,-7.1)
	a.film=3
	a.slots=[0,3,0,2,1]
	sim.grab(b,a)
	assert(a.grabbed==1. and a.attacker==-1)
	a.grabbed=.63
	await shot("grab")
	sim.flash_camera(a,true)
	a.flash=0.
	a.reach=0.
	a.safe=0.
	a.slot=1
	b.v=Vector2(-14.37,-7.12)
	await shot("camera")
	b.stun=0.
	a.slots[2]=2
	a.slot=2
	await shot("talisman")
	sim.use_item(a)
	a.burn=.62
	await shot("fire")
	a.burn=0.
	a.safe=0.
	a.slot=3
	sim.use_item(a)
	await shot("music_box")
	sim.lure=0.
	sim.alarms.clear()
	a.slot=4
	a.sprain=true
	a.hurt=true
	await shot("sprain")
	a.sprain=false
	a.hurt=false
	a.slot=0
	b.bell=0.
	b.stun=0.
	sim.blink(b,a)
	assert(b.blink>0.)
	sim.blackout=0.
	b.blink=.32
	await shot("blink")
	b.blink=0.
	b.stun=0.
	b.fake=0.
	b.v=Vector2(-28.,-11.2)
	sim.haunt(b,a)
	assert(sim.phantom>0)
	await shot("phantom")
	sim.phantom=0.
	b.v=Vector2(-11.2,-7.3)
	a.slot=0
	a.f=0
	a.v=Vector2(-26.5,5.31)
	yaw=PI/2
	pitch=.02
	sim.letter=true
	sim.main=1.
	sim.power=true
	sim.gate=1.
	sim.reconciled=true
	sim.leave_school(a,true)
	room.state="end"
	finish()
	await get_tree().create_timer(1.52).timeout
	await shot("dawn")
	sim.result=Rules.BAD_END
	finish()
	await get_tree().create_timer(1.48).timeout
	await shot("loop")
	home()
	print("PHOTOS OK")
	close_game()
