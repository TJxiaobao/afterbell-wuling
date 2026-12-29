extends Control
const R=preload("res://rules.gd")
const ink=Color("3a3328")
const sepia=Color("bdac8a")
const tip=Color("eed597")
const red=Color("9b3927")
const paper=Color("e0d1a9")
var game
var player
var page=0
var chart=false
var listening=[]
var echoes=[]
var hint=""
func text_at(t,pos,sz=16,col=ink,font=null,centered=false):
	if font==null:font=game.ui
	var p=pos
	if centered:p.x-=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	if not chart and not paper_mode:
		draw_string_outline(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color("090907cd"))
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func tick(g,p):
	game=g
	player=p
	chart=Input.is_key_pressed(KEY_TAB) or g.force_map
	if not chart:page=p.f
	var dt=get_process_delta_time()
	var s=g.sim
	if not p.g and not s.tour:
		var lines=note_lines(s)
		var sig=str(s.chapter)+"|"+" / ".join(lines)
		if last_clue_sig=="":
			last_clue_sig=sig
		elif sig!=last_clue_sig:
			last_clue_sig=sig
			clue_echo=lines[-1] if lines.size()>1 and s.chapter==1 and not s.drawer_open else "  ".join(lines)
			clue_fade=4.2 if g.photo=="" else 0.
	if clue_fade>0.:clue_fade=maxf(0.,clue_fade-dt)
	queue_redraw()
var prompt=[]
var blend=0.
var last_prompt=[]
var paper_mode=false
var last_clue_sig=""
var clue_echo=""
var clue_fade=0.
var seen_stalk=false
const BLUE=Color("2d485b")
const PEN=Color("9c291b")
const CENTER=Vector2(720,450)

func note_lines(s):
	if s.chapter==1:
		if s.washed:return ["她的校牌背面，刻着一行小字。","北廊东头，南翼门右下的暗销。"]
		if s.class_key:return ["校牌满是泥。","东头洗手间里，有水声。"]
		if s.drawer_open:return ["铁盒开了。钥匙底下","好像还有一块校牌。"]
		var lines=["钥匙在讲台铁盒里。低头才看见。"]
		lines.append("班长坐哪排？黑板上写过。" if s.known[0]<0 else "她调到第 %d 排。班长呢？"%s.seat)
		lines.append("后墙的钟停在几点？" if s.known[1]<0 else "钟停在九点过 %d 分。每五分一格。"%s.known[1])
		lines.append("点名册上少了几个人？" if s.known[2]<0 else "应到四十五人，来了 %d 个。"%s.known[2])
		return lines
	if s.chapter==2:
		if s.card:return ["铜钥匙上，刻着一个贰字。","北廊两头的楼梯都上了锁。"]
		if s.box_open:return ["红铁箱开了。","盒盖背面，竟有我的签名。"]
		if s.listened:
			return ["保送第一名，排在最前面。","中庭旗杆上，是哪一届？" if s.known[5]<0 else "%d 年校庆。前一年呢？"%s.year,"教务处的红箱上也有这道封条。"]
		if not s.record:return ["校牌背面有个红十字。","医务室的屏风后，纸翻了一页。"]
		if not s.tape:return ["四号床的钥匙还插在锁眼里。","屏风夹层里有东西。"]
		if s.repaired()<2:return ["磁带仓不转。值班簿上说，","广播站、教务处各有一路电。","电箱都在后墙。"]
		return ["广播台能用了。","磁带上刻着 99.4。"]
	if not s.letter:
		if not s.art:return ["画室的白布下面，","露出一角铅笔画。"]
		if not s.score:return ["白纸的撕口，恰好对得上","琴房左边谱架下的旧报纸。"]
		return ["四个染了血的音。","我把手放在右边那架琴上。"]
	if not s.power:return ["信封里滚出一枚保险栓。","二楼东头，总配电室。"]
	if s.gate<.99:return ["第四遍了。","西门的卷帘还拉得动吗？"]
	if s.solo and not s.reconciled:return ["那年我没回头。","这次，给她拍张照吧。","或者让她听完八音盒。"]
	return ["我数过门口的脚印。","这一次，谁也不能落下。"]

func memo(s,origin=Vector2(1098,43),tilt=.026):
	var lines=note_lines(s)
	var ht=69+lines.size()*28
	draw_set_transform(origin,tilt)
	var pts=PackedVector2Array([Vector2.ZERO,Vector2(302,0),Vector2(302,ht)])
	var rng=RandomNumberGenerator.new()
	rng.seed=521
	for i in range(50,-1,-1):pts.append(Vector2(i*6,ht-rng.randf_range(0,9)))
	draw_colored_polygon(pts,Color("cebe98ed"))
	for j in 1150:
		var v=Vector2(rng.randf_range(2,300),rng.randf_range(3,ht-9))
		draw_line(v,v+Vector2(1,0),Color("6443192d"),1.5)
	draw_rect(Rect2(92,-8,93,19),Color("caa569a4"))
	draw_line(Vector2(25,4),Vector2(25,ht-9),Color("92352669"),1.)
	for j in 4:draw_circle(Vector2(12,24+j*31),4,Color("33281ed9"))
	paper_mode=true
	text_at(["一","二","三"][s.chapter-1]+"  /  "+R.CHAPTERS[s.chapter-1],Vector2(37,38),24,PEN,game.INK)
	for i in lines.size():
		draw_line(Vector2(19,51+i*28),Vector2(294,51+i*28),Color("47667364"))
		text_at(lines[i],Vector2(34,73+i*28),17,BLUE,game.INK)
	paper_mode=false
	draw_set_transform(Vector2.ZERO)

func document(s,i):
	var story={
		9:["晚自习留堂簿","二〇〇三年六月十七日　雨。应到 45 人，实到 %d 人。"%(45-s.codes[2]),"讲桌的铁盒换了锁。班长坐第几排，分针指着几，","空了几张椅子。照这个次序拨。钥匙也在里头。","","三年前中考前夜，林晓薇从琴房掉下去。","晚自习只打三遍铃。要是听见第四遍，背后又有人","叫你『等等我啊』，千万别回头。"],
		12:["撕碎的检讨书","我不该替她交那封信。我保证，今后不再提保送的事。","班长让我再抄一遍。上面那句『替』，他说也得划掉。","","背面有一行铅笔字。","九点过 %d 分，她掉了下去。后墙的钟停了。"%(5*s.codes[1]),"五分钟算一格，从十二往右数。","","最后一笔划破了三层纸。"],
		13:["雾岭中学　急诊记录","六月十七日　林晓薇　女　初三一班　留观床 04。","20 时 52 分，两腕环形抓痕，指甲下有蓝色布纤维。","病人说，有人从背后拧住她的手，抢一封信。","","21 时 40 分，同一姓名又登记了一次。坠落伤。","第一行被人用修正液涂过，干透后能从背面读出。","","屏风暗袋的锁孔里，塞着四号床的钥匙。"],
		14:["校庆表彰栏","雾岭中学　%d 年校庆留影"%s.year,"照片背后写着『保送材料仍照老例封存』。","从左往右，先写原来的名次，再写校庆前一年的末两位。","","相纸起了泡。有个人被剪走了，只剩一双白袜子。"],
		15:["背面有铅笔印的速写","玻璃里映出一个背书包的人。他在往下拽卷帘门。","走廊那头，一个女孩赤着脚追出来。","我认得那个破书包。左边的带子是我妈用鞋线缝的。","","那声『等等我啊』还没喊完，我就把门拉到底了。","画纸背后粘着半张谱。右上角写着『琴房』。"],
		16:["雾岭晚报　火灾十周年","二〇一〇年六月十七日　旧教学楼原址。","十年前的今天，线路短路。起火后西门紧闭，北楼坍塌。","当晚留堂的学生无人幸存。值班表停在二十一时四十分。","","名单的末尾，是我的名字。","我又翻了一遍留堂簿。二〇〇三年的日期，全是我写的。","","谱架上的四处血点，已经干成了黑色。"],
		17:["举报信原件","我叫林晓薇。公示那天，我的名字还在第一行。","复印件上已经换成了副班长。请核对盖章前的那一份。","","门外有人拧钥匙。原件我夹在琴腹里了。","你走得快，到了西门，等等我啊。","","信纸抖开，一枚主保险栓落进我手心。"],
		18:["保送材料调查卷宗","原始名册第一名　林晓薇。","更正名册第一名　副班长。更正栏无本人签字。","","证人说，琴房门口有三个人扭在一起。","附页『学生自愿放弃』，落款比坠楼晚了两天。","","箱底一台相机，还剩三张。背带上拴着楼梯的铜钥匙。"]
	}
	var lines=story[i]
	draw_rect(Rect2(-600,-500,2640,2000),Color("080905ae"))
	draw_set_transform(Vector2(309,186),-.016)
	draw_rect(Rect2(-11,-11,846,543),Color("4c3025"))
	draw_rect(Rect2(0,0,824,521),paper)
	draw_rect(Rect2(10,10,804,501),Color("74543365"),false,1.)
	for j in 11:draw_line(Vector2(37,94+j*36),Vector2(785,94+j*36),Color("81745871"))
	paper_mode=true
	text_at(lines[0],Vector2(414,72),39,ink,game.INK,true)
	for j in range(1,lines.size()):text_at(lines[j],Vector2(54,89+j*36),22,BLUE if j<5 else ink,game.ui)
	text_at("〔  单击收好  〕",Vector2(688,483),17,PEN,game.INK,true)
	paper_mode=false
	draw_set_transform(Vector2.ZERO)

func tuning_pick(at):
	var dial=Vector2(974,550)
	if at.distance_to(dial)<100:
		var angle=wrapf((at-dial).angle()+PI*.5,-PI,PI)
		return clampi(980+roundi(angle*100./2.49),880,1080)
	if Rect2(325,310,790,123).has_point(at):return clampi(880+roundi((at.x-340.)/3.8),880,1080)
	return -1

func subtitle(s):
	if s.tuned and s.tune_time<15.6:
		var t=s.tune_time
		if t<3.3:return "保送名额被改成了副班长……"
		if t<6.6:return "他们把我骗上二楼琴房抢原件……"
		if t<10.8:return "走读生，我看见你在楼梯口，等等我啊！"
		if t<12.6:return "帮我打开门……"
		return "我是第一名。名次在前，校庆前一年的末两位在后。"
	if s.water>1.2 and s.water<5.2 and player.v.distance_to(R.SINK)<5.:return "你也把我忘了吗……"
	if player.stalk>0.:
		var line="……背后有脚步声。留堂簿上写过——千万别回头。" if not seen_stalk else "……她在你背后叫你。别回头，关灯或往前走……"
		if player.stalk<1.2:seen_stalk=true
		return line
	if clue_fade>0. and player.panel<0 and s.transition<=0.:return clue_echo
	return ""

func cabinet():
	draw_rect(Rect2(-600,-500,2640,2000),Color("0808059d"))
	draw_rect(Rect2(253,215,950,512),Color("020202c0"))
	for j in 502:
		var col=.18+.01*sin(j*.8)+.008*cos(.25*j)+.012*sin(j*2.69)
		draw_line(Vector2(247,199+j),Vector2(1193,199+j),Color(col*1.24,col*.87,col*.69),1.5)
	draw_rect(Rect2(255,205,930,488),Color("ad91604c"),false,2.)
	draw_rect(Rect2(276,223,888,451),Color("161c1b"))
	for x in [291,1149]:
		for y in [239,659]:
			draw_circle(Vector2(x,y),6,Color("736b58"))
			draw_line(Vector2(x-4,y+2),Vector2(x+4,y-2),Color.BLACK,2)

func radio(s):
	cabinet()
	text_at("雾 岭 中 学　 广 播 站",Vector2(318,273),24,paper,game.INK)
	text_at("牡丹     FM   ·   994 型",Vector2(870,272),18,sepia)
	draw_rect(Rect2(312,296,816,140),Color("918168"),false,3.)
	for j in 127:
		var col=.71+.15*sin(j*.026)
		draw_line(Vector2(319,302+j),Vector2(1121,302+j),Color(col,col*.81,col*.54),1.5)
	paper_mode=true
	for j in 101:
		var x=340+j*7.6
		draw_line(Vector2(x,405),Vector2(x,405-(29 if j%5==0 else 13)),ink,1.5)
		if j%10==0:text_at(str(88+j/5),Vector2(x,356),20,ink,game.bold,true)
	var dial=Vector2(974,550)
	var x=340.+(s.frequency-880)*3.8
	draw_line(Vector2(x,307),Vector2(x,424),Color("981a11"),4)
	draw_circle(Vector2(x,317),6,PEN)
	paper_mode=false
	for j in 19:
		draw_line(Vector2(321,469+j*9),Vector2(673,469+j*9),Color("060807"),5.)
		draw_line(Vector2(321,472+j*9),Vector2(673,472+j*9),Color("494e44"),1.5)
	for j in 51:
		var a=-2.49+.0996*j
		draw_line(dial+Vector2.UP.rotated(a)*87,dial+Vector2.UP.rotated(a)*(98 if j%5 else 105),sepia,1.7)
	for j in range(84,0,-1):
		var l=.21+.07*cos(j*.8)+(.42 if j>75 else .04*cos(j*.05))
		draw_circle(dial,j,Color(l,l*.97,l*.86))
	draw_line(dial+Vector2.UP.rotated((s.frequency-980)*.0249)*47,dial+Vector2.UP.rotated((s.frequency-980)*.0249)*77,tip,5.)
	draw_circle(Vector2(767,502),8,Color("e34328" if s.tuned else "57281b"))
	text_at("%.1f MHz"%(s.frequency*.1),Vector2(778,562),26,tip,game.bold,true)
	text_at("放音" if s.tuned else "调谐",Vector2(777,608),19,sepia,game.INK,true)
	text_at("拖动指针或旋钮　　WASD / Esc 起身",Vector2(720,746),19,paper,null,true)

func key_pick(at):
	if not Rect2(333,395,776,248).has_point(at):return 0
	return 1+clampi(floori((at.x-333)/97.),0,7)

func piano(s):
	cabinet()
	draw_set_transform(Vector2(463,209),-.021)
	draw_rect(Rect2(0,0,515,161),paper)
	for j in 5:draw_line(Vector2(22,84+j*12),Vector2(492,84+j*12),Color("77643d63"))
	paper_mode=true
	text_at("送  别",Vector2(258,50),32,ink,game.INK,true)
	text_at("长亭外，古道边",Vector2(73,71),15,BLUE,game.INK)
	for j in 4:
		var x=110+j*95
		draw_circle(Vector2(x,107),23,Color("78201652"))
		draw_circle(Vector2(x+19,96),5,Color("782016a3"))
		text_at(key_name(s.motif[j]),Vector2(x,119),36,PEN,game.INK,true)
		if player.keys_played>j:draw_line(Vector2(x-18,141),Vector2(x+18,141),BLUE,3.)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(322,382,797,271),Color("45150e"))
	for j in 8:
		var x=333+j*97
		var depressed=player.last_key==j+1 and player.reach>0
		draw_rect(Rect2(x,393,95,251),Color("806e58"))
		for i in 240:
			var l=.76+.14*sin(i*.012)-.26*exp(-.05*i)-(.16 if depressed else 0.)+.016*sin(i*3.37+j)
			draw_line(Vector2(x,395+i),Vector2(x+94,395+i),Color(l,l*.96,l*.84),1.2)
		text_at(key_name(j+1),Vector2(x+47,609),29,ink,game.INK,true)
	for j in [1,2,4,5,6]:
		var x=333+j*97
		draw_rect(Rect2(x-28,391,57,151),Color("141311"))
		draw_rect(Rect2(x-25,391,49,141),Color("30302a"))
		draw_line(Vector2(x-22,398),Vector2(x-22,532),Color("625d4d"),2.)
	paper_mode=false
	text_at("按下四处血印所指的白键　　WASD / Esc 起身",Vector2(720,748),19,paper,null,true)

func key_name(n):return "1′" if n==8 else str(n)

func wheel_pick(at):
	for i in 3:
		if absf(at.x-(573+147*i))<62 and absf(at.y-450)<134:
			return ("up" if at.y<450 else "dn")+str(i)
	return ""

func dial(s,i):
	var base=(i-7)*3
	draw_rect(Rect2(-600,-500,2640,2000),Color("0b0905a6"))
	draw_rect(Rect2(413,248,619,403),Color("0b0906d8"))
	draw_rect(Rect2(420,254,600,385),Color("573423" if i==7 else "892a1b"))
	draw_rect(Rect2(425,259,590,375),Color("edbb7549"),false,2.)
	for x in [449,989]:
		for y in [280,608]:
			draw_circle(Vector2(x,y),10,Color("ae8959"))
			draw_line(Vector2(x-5,y-4),Vector2(x+5,y+4),ink,3)
	text_at("初三一班    ·    班长的铁盒" if i==7 else "教务处    ·    封存卷宗",Vector2(720,307),30,paper,game.INK,true)
	for j in 3:
		var x=573+147*j
		draw_rect(Rect2(x-64,323,128,254),Color("181a16"))
		for y in range(-120,120):
			var l=.32+.5*cos(y*.012)+.14*cos(y*.051)+.026*sin(y*17.)
			draw_line(Vector2(x-51,450+y),Vector2(x+51,450+y),Color(l,l*.952,l*.827),1.16)
		paper_mode=true
		for k in [-1,0,1]:
			text_at(str(posmod(s.wheels[base+j]+k,10)),Vector2(x,450-k*85+(23 if not k else 13)),67 if not k else 36,ink,game.bold,true)
		paper_mode=false
		for y in [408,492]:draw_line(Vector2(x-52,y),Vector2(x+52,y),PEN,2.)
	for j in [-1,1]:
		var x=720+j*258
		draw_colored_polygon(PackedVector2Array([Vector2(x,432),Vector2(x-j*20,450),Vector2(x,468)]),tip)
	text_at("左键拨动   ·   右键离开",Vector2(720,614),18,paper,null,true)

func reticle():
	blend=move_toward(blend,0. if prompt.is_empty() else 1.,get_process_delta_time()*9.)
	if not prompt.is_empty():last_prompt=prompt
	draw_circle(CENTER,2.+blend,Color("ffffffad"))
	if blend<=.01 or last_prompt.is_empty():return
	var k=last_prompt[0]
	var c=Color(1.,.896,.693,blend)
	var o=CENTER+Vector2(0,29)
	draw_circle(o,17*blend,Color(.08,.067,.04,.61*blend))
	match k:
		"dial","no":
			draw_rect(Rect2(o+Vector2(-8,-1),Vector2(16,11)),c,false,1.9)
			draw_arc(o+Vector2.UP,6,PI,TAU,16,c,2.,true)
		"fix","master":
			draw_circle(o,7,c,false,3.,true)
			for j in 8:draw_line(o+Vector2.UP.rotated(j*PI/4)*8,o+Vector2.UP.rotated(j*PI/4)*11,c,3.)
		"door":
			draw_rect(Rect2(o+Vector2(-7,-10),Vector2(14,20)),c,false,1.7)
			draw_circle(o+Vector2(3,0),1.9,c)
		"look","push","leave","lift":
			draw_line(o-Vector2(0,10),o+Vector2(0,9),c,2.)
			for j in [-1,1]:draw_line(o+Vector2(0,9),o+Vector2(j*8,1),c,2.)
		_:
			draw_circle(o+Vector2(0,3),7,c)
			for j in 4:draw_line(o+Vector2(-5+j*3.5,3),o+Vector2(-5+j*3.5,-8-2*sin(j)),c,2.6)
			draw_line(o+Vector2(-4,7),o+Vector2(-11,-3),c,3.)
	var prefix="" if k=="no" else ("按住 E  " if k in ["save","lift","assist"] else "E  ")
	var suffix="   Shift+E 撞门" if k=="door" and not player.g and last_prompt[2] in ["开门","关门"] else ""
	text_at(prefix+last_prompt[2]+suffix,Vector2(720,505+blend*12),19,c,game.bold,true)

func _draw():
	if player==null:return
	var p=player
	var s=game.sim
	if p.grabbed>0:
		if p.film>0:
			text_at("点击左键 · "+"闪光脱身",Vector2(720,592),34+roundi(3*sin(game.elapsed*24)),tip,game.bold,true)
			draw_line(Vector2(540,613),Vector2(540+360*p.grabbed,613),tip,4)
		return
	if chart:
		draw_plan(s,p)
		return
	if p.panel==10:radio(s)
	elif p.panel==11:piano(s)
	elif p.panel>=9:document(s,p.panel)
	elif p.panel in [7,8]:dial(s,p.panel)
	elif p.panel<0 and p.down<=0:reticle()
	var caption=subtitle(s)
	if caption!="":
		var ca=clampf(clue_fade*1.3,0.,1.) if caption==clue_echo and player.stalk<=0. else 1.
		draw_rect(Rect2(260,773,920,48),Color(.027,.027,.027,.7*ca))
		var c_col=Color("e8a08e") if player.stalk>0. else paper
		c_col.a=ca
		text_at(caption,Vector2(720,806),21,c_col,game.INK if caption==clue_echo or player.stalk>0. else game.ui,true)
	if p.panel>=0:
		if p.panel in [7,8]:memo(s)
		if p.panel<7:text_at("拨杆相加，凑满 220 V 再拉总杆。",Vector2(720,790),21,paper,null,true)
		return
	if s.transition>0 and not s.tour:
		var alpha=clampf(minf(s.transition*1.8,(3.-s.transition)*2.),0.,1.)
		draw_rect(Rect2(-600,-500,2640,2000),Color(0.,.007,.009,alpha*.79))
		text_at("第"+["一","二","三"][s.chapter-1]+"章    "+R.CHAPTERS[s.chapter-1],Vector2(720,430),56,Color(.89,.84,.74,alpha),game.INK,true)
		text_at(["二〇〇三年六月十七日   梅雨","她的名字被刮掉了。","二十一点四十分。还是这个时间。"][s.chapter-1],Vector2(720,487),23,Color(.79,.74,.65,alpha),game.INK,true)
		return
	if p.down>0 or p.rescue>0 or p.assist:
		var value=p.struggle if p.down>0 else (p.rescue/1.2 if p.rescue>0 else s.gate)
		if p.down>0:text_at("连按 Space  ·  挣扎",Vector2(720,562),23,tip,game.bold,true)
		draw_line(Vector2(591,584),Vector2(849,584),ink,8)
		draw_line(Vector2(591,584),Vector2(591+258*value,584),tip,5)
		if p.assist:draw_line(Vector2(733,575),Vector2(733,593),Color.WHITE,2.)

	var bar=p.breath if p.hide>=0 else p.stamina
	if bar<.998:
		draw_line(Vector2(573,807),Vector2(867,807),Color("2f2723"),6)
		draw_line(Vector2(573,807),Vector2(573+294*max(0.,bar),807),Color("e6e1cd"),3)
	if not p.g and p.has_lamp and not p.out:
		var col=Color("c8c5b6")
		for i in range(1,5):
			var x=886+128*(i-1)
			var tint=tip if i==p.slot else (col if p.slots[i]>0 else Color("777970"))
			draw_line(Vector2(x,861),Vector2(x+117,861),tint,2. if i==p.slot else 1.)
			text_at(str(i)+" "+R.ITEMS[i]+" "+str(p.slots[i]),Vector2(x,851),16,tint)
		var active_item=p.slot>0 and p.slots[p.slot]>0
		var help=(R.USES[0]+"   ·   1-4 取出随身物") if not active_item else ("G / 右键  "+R.USES[p.slot]+"   ·   F 切回手电")
		if caption=="":text_at(help,Vector2(1134,811),17,tip,game.ui,true)
		draw_rect(Rect2(55,833,56,19),tip,false,1.7)
		draw_rect(Rect2(111,838,4,9),tip)
		draw_rect(Rect2(59,837,p.battery*48,11),tip if p.battery>.24 else Color("ea6942"))
		text_at("R  换电池 ×"+str(p.cells)+"    Tab  草图与记事",Vector2(131,850),16,col)
		if p.patch>0:
			text_at("包扎中  %.1f"%p.patch,Vector2(720,606),21,paper,null,true)
			draw_line(Vector2(602,622),Vector2(602+236*(1.-p.patch/2.2),622),tip,3.)
		elif p.sprain:text_at("脚踝出血    4 选绷带，G 包扎",Vector2(54,793),18,Color("d67562"))
	if p.wind>0:draw_arc(CENTER,35,0.,TAU*(1.-p.wind/.45),54,Color("ee9b6b"),3,true)
	for row in listening:
		var diff=(row[0]-p.v).rotated(game.yaw)
		if diff.length()<.09:continue
		var d=diff.normalized()
		var at=Vector2(720,442)+d*Vector2(529,294)
		var tint=Color("ff986a") if p.g else Color("eed8ac")
		for j in range(3):
			var a=d.angle()
			draw_arc(at,18.+j*8.+4.*sin(game.elapsed*5.),a-.67,a+.67,20,tint,2.,true)
		text_at(row[1],at+Vector2(0,6),16,tint,game.bold,true)
func draw_plan(s,p):
	paper_mode=true
	draw_rect(Rect2(-400,-400,2240,1700),Color("070b0b9f"))
	draw_rect(Rect2(223,61,1014,812),Color("100e0dc9"))
	draw_rect(Rect2(212,49,1016,812),paper)
	var r=RandomNumberGenerator.new()
	r.seed=7438
	for j in range(2000):
		var a=Vector2(r.randf_range(215,1225),r.randf_range(51,857))
		draw_line(a,a+Vector2(2,.52),Color("764d291b"),1.4)
	for j in range(1,4):
		var x=212+j*254
		draw_line(Vector2(x,49),Vector2(x,860),Color("83604530"),4.)
		draw_line(Vector2(x+3,49),Vector2(x+3,860),Color("fff0c090"),2.)
	for a in [Vector2(236,72),Vector2(1201,72),Vector2(236,837),Vector2(1201,837)]:draw_circle(a,4,ink)
	text_at("雾岭中学    教学楼草图",Vector2(280,117),36,ink,game.INK)
	text_at("第 "+str(page+1)+" 层   /   按 Q 换层",Vector2(790,114),20,red)
	draw_line(Vector2(280,141),Vector2(1154,141),ink,2.)
	var z=Vector2(720,466 if page==0 else 621)
	var scale_xy=Vector2(14.65,12.14)
	for a in s.decor:
		if a[0]!=page:continue
		var b=a[2]
		var area=Rect2(z+b.position*scale_xy,b.size*scale_xy)
		if a[1]=="wall":draw_rect(area,ink)
		elif a[1] in ["rail","grill"]:draw_rect(area,Color("68766a"))
		else:draw_rect(area,Color("92775244"))
	for j in range(9):
		if R.level(j)!=page:continue
		var pos=z+R.center(j)*scale_xy
		text_at(R.ROOMS[j],pos+Vector2(0,6),19,ink,game.bold,true)
	for a in [-1,1]:
		var pos=z+Vector2(24.76*a,-1.5)*scale_xy
		for j in range(-5,6):draw_line(pos+Vector2(-41,j*8),pos+Vector2(41,j*8),Color("96795777"),2.)
		text_at("西梯" if a<0 else "东梯",pos+Vector2(0,4),17,red,game.bold,true)
		if page==0:
			text_at("西门" if a<0 else "侧门",z+Vector2(27*a,5.8)*scale_xy,18,red,game.bold,true)
			text_at("值班室" if a<0 else "旧厕",z+Vector2(25*a,15)*scale_xy,16,ink,null,true)
	if not page:text_at("中   庭",z,22,ink,game.INK,true)
	for i in [4,5]:
		if page or not (s.seen_rooms&(1<<i)):continue
		var at=z+s.panels[i][1]*scale_xy*Vector2(1,.884)
		text_at("已通电" if s.boxes[i]>=6. else "电表",at,16,BLUE,game.INK,true)
	if not page:
		for pos in [-25,25]:
			text_at("器材间" if pos<0 else "洗手间",z+Vector2(pos,-15)*scale_xy,15,ink,null,true)
	for clue in [[s.washed,0,R.SINK,"校牌"],[s.known[5]>0,0,R.HONOR,"校庆"],[s.art,1,R.ART,"速写"],[s.letter,1,R.PIANO,"信"]]:
		if clue[0] and clue[1]==page:text_at(clue[3],z+clue[2]*scale_xy+Vector2(0,17),18,BLUE,game.INK,true)
	if p.f==page:
		var u=z+p.v*scale_xy
		draw_circle(u,9,Color("a12e14"))
		draw_line(u,u+Vector2.UP.rotated(-game.yaw)*26,red,6)
		text_at("你",u+Vector2(14,6),17,red,game.bold)
	text_at("背面有二楼。纸上深蓝色的字，是我后来添的。",Vector2(280,805),20,BLUE,game.INK)
	paper_mode=false
	if not p.g and not s.tour:memo(s,Vector2(1126,42),.02)
