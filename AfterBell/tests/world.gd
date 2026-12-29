extends SceneTree
var s=preload("res://school.gd").new()
var sim=preload("res://rules.gd").new()
func _initialize(): run.call_deferred()
func run():
	root.add_child(s)
	var font=SystemFont.new()
	font.font_names=["PingFang SC"]
	s.setup(sim,font)
	s.tick(.5,true)
	var a=s.body(false,1)
	s.pose(a,sim.create_actor("t",Vector2.ZERO,false),.55)
	await create_timer(1.6).timeout
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/campus.png")
	quit()
