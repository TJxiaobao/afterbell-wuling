extends RefCounted
const ROOMS=["初三（一）班","初三（二）班","图书阅览室","医务室","广播站","教务处","美术室","音乐教室","总配电室"]
const WEST=Vector2(-28.7,5.4)
const EAST=Vector2(28.7,5.4)
const MAIN=Vector2(14,-21.56)
const SIDE=Vector2(21.25,-7.)
const STAIR=24.8
const H=4.
const DESK=Vector2(-14,-11.25)
const OFFICE=Vector2(14,17.3)
const SINK=Vector2(25,-21.15)
const FIRE=Vector2(19.7,-5.05)
const MED=Vector2(-10.9,17.3)
const RADIO=Vector2(0,15.7)
const HONOR=Vector2(0,-.85)
const ART=Vector2(-17.1,-12.45)
const PIANO=Vector2(3.1,-17.3)
const SCORE=Vector2(-3.1,-17.3)
const CONFESSION=Vector2(-14,-13.48)
const SHARDS=[Vector3(-2,0,-7.45),Vector3(11.2,0,6.69),Vector3(7.5,1,-6.85),Vector3(-8.3,0,7.16)]
const CHAPTERS=["反锁的留堂室","99.4 赫兹的遗言","第四遍下课铃"]
const CLUES=[Vector3(-14,2.08,-9.29),Vector3(-14,3.05,-21.57),Vector3(-14,1.36,-11.24)]
var chapter=1
const RACKS=[Vector3(-16.91,0,-7),Vector3(-6,0,-7),Vector3(10,0,-7),Vector3(-10,0,7),Vector3(9,0,7),Vector3(4,1,-7)]
var barricades=[0,0,0,0,0,0]
var angles=[]
var speeds=[]
var unlocked=false
var coop=false
var solo=false
var tour=false
const ITEMS=["手电筒","闪光相机","朱砂护身符","发条八音盒","止血绷带","干电池"]
const USES=["F   开关手电","强光定身 3.8 秒","退鬼四米，护身五秒","引她停留七秒","包扎 2.2 秒，止血治扭伤"]
var solids=[[],[]]
var grid=[AStarGrid2D.new(),AStarGrid2D.new()]
var decor=[]
var doors=[]
var opened=[]
var panels=[]
var caches=[]
var lockers=[]
var marked=[]
var rail=false
var buckets=[{},{}]

static func center(i):
	return Vector2((i%3-1)*14.,15.5 if i>=3 and i<6 else -15.5)
static func rect(x,z,w,d):
	return Rect2(x-w*.5,z-d*.5,w,d)
static func level(i): return int(i>=6)
static func stair(v): return abs(v.x)>21.4 and abs(v.x)<28.35 and v.y>=-6.0 and v.y<3.1
static func height_at(v,f):
	if not stair(v): return H*f
	var q=clampf((v.y+6.)/7.,0.,1.)
	return 2.*q if abs(v.x)>=STAIR else H-2.*q

func cell(v): return Vector2i(floori(v.x*.25),floori(v.y*.25))
func register_rect(dst,r,data):
	var a=cell(r.position-Vector2.ONE*.42)
	var b=cell(r.end+Vector2.ONE*.42)
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var k=Vector2i(x,z)
			if not dst.has(k):dst[k]=[]
			dst[k].append(data)

func put(f,kind,x,z,w,d,h=3.95,draw_it=true):
	var r=rect(x,z,w,d)
	solids[f].append([r,h])
	register_rect(buckets[f],r,[r.grow(.293),h if kind!="stairs" else 5.])
	if draw_it: decor.append([f,kind,r,h])

func door(f,x,z):
	var r=rect(x,z,2.1,.18)
	doors.append([f,r,r.grow(.305)])
	opened.append(true)
	angles.append(95.)
	speeds.append(240.)

func hideout(f,x,z,type,dir):
	lockers.append([f,Vector2(x,z),type,dir])
	put(f,type,x,z,1.76,.84,2.17)

func _init():
	for f in [0,1]:
		put(f,"wall",0,-22,58.36,.25)
		for a in [-1,1]:
			put(f,"wall",29*a,(-9.5 if f else 0),.23,(25.1 if f else 44.))
			put(f,"wall",21*a,-15.5,.22,13.)
			# The two levels share the landing, but have independent entry lanes.
			put(f,"stairs",a*21.42,-1.5,.18,9.,1.07,false)
			put(f,"stairs",a*28.24,-1.5,.18,9.,1.07,false)
			put(f,"stairs",a*24.8,-2.54,.16,7.13,1.17,false)
			put(f,"stairs",a*24.84,3.07,7.,.17,1.1,false)
			put(f,"stairs",a*(26.52 if f else 23.1),-6.,3.35,.1,1.15,false)
		if f:
			put(1,"rail",0,-5.,42.8,.16,1.0)
			put(1,"rail",-19.95,-5.1,.12,.28,1.23)
			for a in [-1,1]: put(1,"rail",a*28.6,-5.,.76,.18,1.12)
	put(0,"wall",0,22,58.3,.25)
	for a in [-1,1]:
		put(0,"wall",a*21,15.5,.22,13)
		for b in [-1,1]:
			put(0,"wall",a*7,15.5*b-4.1*b,.2,4.8)
			put(0,"wall",a*7,15.5*b+1.55*b,.2,2.85)
			put(0,"wall",a*7,21.4*b,.2,1.18)
		put(1,"wall",a*7,-13.5,.2,9.)
		put(1,"wall",a*7,-21,.2,2.)
		# Every low parapet is climbable, including the side returns.
		for b in [-1,1]:
			put(0,"grill",a*10,b*5,16,.15,1.0)
			put(0,"grill",a*18,b*3.55,.17,3.04,1.0)
		put(0,"tree",6*a,1.25*a,1.5,1.5,3.6)
		put(0,"board",12.7*a,-1.36*a,3.75,.48,2.05)
		put(0,"wall",a*22.32,9,2.63,.18)
		put(0,"wall",a*27.42,9,3.2,.18)
		put(0,"wall",a*22.5,-9,3.1,.18)
		put(0,"wall",a*27.6,-9,2.83,.18)
		put(1,"wall",a*25,-9,8.,.18)
		put(0,"drawer",a*26,-14,1.7,.84,.89)
		if a<0:hideout(0,-25.,-21.39,"locker",-1)
		else:put(0,"basin",25,-21.38,3.15,.84,.95)
		caches.append([0,Vector2(26*a,-14),0])
		hideout(0,25.*a,21.37,"stall" if a>0 else "locker",1)
	put(0,"flag",0,0,1.9,1.4,1.)
	put(0,"notice",0,-.85,2.42,.12,1.97)
	for x in [22.2,24.15,26.18,28.1]: put(0,"partition",x,17,.12,3.8,2.)
	put(0,"sink",22,12,1.1,3.3,.95)
	put(0,"drawer",-25,13,1.7,.84,.89)
	caches.append([0,Vector2(-25,13),0])
	put(0,"drawer",26,12,1.7,.84,.89)
	caches.append([0,Vector2(26,12),0])
	for i in range(9):
		var f=level(i)
		var c=center(i)
		var x=c.x
		var s=sign(c.y)
		put(f,"wall",x,s*9,7.2,.2)
		for a in [-1,1]:
			put(f,"wall",x+6.35*a,9*s,1.3,.2)
			door(f,x+4.65*a,9*s)
		hideout(f,x+4.4,21.37*s,"locker",s)
		if i<7: panels.append([f,Vector2(x,s*21.52)])
		if i<2:
			put(f,"stage",x,-10.67,6.02,2.84,.24)
			put(f,"lectern",x,-11.25,1.72,.85,1.28)
			for col in [-1,0,1]:
				for row in range(4):
					var xx=x+col*3.63+.124*sin(row*16.+col*4.5+x)
					var z=-13.48-row*1.61+.093*cos(x+row*3.72+col*4.8)
					put(f,"study_desk",xx,z,2.18,.994,.82)
					put(f,"chair",xx,z-.774,.58,.46,.94)
					if col and row==1:lockers.append([f,Vector2(xx,z),"table",1])
			for a in [-1,1]:put(f,"fallen",x+a*1.81,-16.72+a*1.14,.72,.88,.61)
			put(f,"water",x-6.21,-10.14,.64,.66,1.54)
			put(f,"bucket",x-5.98,-21.24,.5,.5,.49)
		else:
			for a in [-1,1]:
				for row in range(2):
					var unit=["","","shelf","bed","console","crt","easel","piano","relay"][i]
					if i==7 and row==0:unit="study_desk"
					if i==4 and row==1:unit="crt"
					if i==3 and a==1 and row==1:unit="screen"
					if i in [4,5] and row==0:unit="study_desk"
					var xx=x+3.1*a
					var z=s*(12.45+row*4.85)
					var high=2.24 if unit in ["shelf","screen","relay","easel"] else (1.38 if unit in ["crt","piano"] else .82)
					put(f,unit,xx,z,3.5 if unit=="shelf" else (2.18 if unit=="study_desk" else 2.68),1.1,high)
					if unit in ["screen","study_desk"]:lockers.append([f,Vector2(xx,z),"table" if unit=="study_desk" else unit,s])
			if i==5:put(f,"office",x,17.3,2.23,1.01,1.02)
			if i==4:put(f,"console",x,15.7,2.66,1.04,1.13)
			if i==6:
				for n in [-1,0,1]:put(f,"shrouded",x+5.73,-15.2+n*2.09,.74,.65,1.64)
			if i==3:
				put(f,"skeleton",x-5.78,16.41,.64,.49,1.79)
				put(f,"medicine",x+2.01,21.31,1.63,.66,2.16)
		for a in [-1,1]:
			var v=Vector2(x+2.2*a,10.15*s) if i>=2 else Vector2(x+a*2.17,-21.19)
			caches.append([f,v,i+1])
			put(f,"drawer",v.x,v.y,1.7,.83,.89)
	for a in [-1,1]:
		for b in [-1,1]:
			for gap in [14.66,18.85]:
				decor.append([0,"lintel",rect(a*7,b*gap,.26,1.94),2.61])
	# Classroom one has a single connecting window. A locked shutter protects the solo opening.
	put(0,"wall",-7,-14.66,.21,2.01)
	put(0,"window",-7,-18.85,.21,3.94,.91)
	for f in range(2):
		var g=grid[f]
		g.region=Rect2i(-58,-44,117,89)
		g.cell_size=Vector2(.5,.5)
		g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		g.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		g.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		g.update()
		for x in range(-58,59):
			for z in range(-44,45):
				var v=Vector2(x,z)*.5
				if stair(v) or not walkable(v,f,true,.25):g.set_point_solid(Vector2i(x,z))
		for i in RACKS.size():
			if RACKS[i].y!=f:continue
			var r=rack_rect(i).grow(.36)
			for x in range(ceili(r.position.x*2),floori(r.end.x*2)+1):
				for z in range(ceili(r.position.y*2),floori(r.end.y*2)+1):g.set_point_solid(Vector2i(x,z))
		for i in doors.size():
			if doors[i][0]!=f:continue
			for n in 6:
				var pos=Vector2i((hinge(i).lerp(leaf_end(i,95.),n*.2)*2).round())
				g.set_point_solid(pos)

func hinge(i):
	var c=doors[i][1].get_center()
	return c-Vector2(1.01 if i%2==0 else -1.01,0)
func leaf_end(i,degrees):
	var c=doors[i][1].get_center()
	var side=1. if i%2==0 else -1.
	return hinge(i)+Vector2(side*2.02*cos(deg_to_rad(degrees)),sign(c.y)*2.02*sin(deg_to_rad(degrees)))
func rack_rect(i):
	var r=RACKS[i]
	return rect(r.x,r.z if barricades[i] else r.z+sign(r.z)*1.38,.92,3.52 if barricades[i] else .66)
func ground(v,f):
	var top=0.
	for shape in buckets[f].get(cell(v),[]):
		if shape[0].has_point(v):top=maxf(top,shape[1])
	if not f and not unlocked and abs(v.x+7)<.42 and abs(v.y+18.85)<2.:return 4.
	return top
func walkable(v,f,bypass=false,feet=0.):
	if abs(v.x)>28.59 or abs(v.y)>21.56 or (f and v.y> -4.62 and not stair(v)):return false
	if ground(v,f)>feet+.002:return false
	if not bypass:
		if not accessible(v,f):return false
		for j in range(doors.size()):
			if doors[j][0]!=f or v.distance_squared_to(doors[j][1].get_center())>8.:continue
			var closest=Geometry2D.get_closest_point_to_segment(v,hinge(j),leaf_end(j,angles[j]))
			if closest.distance_to(v)<.344:return false
		for i in RACKS.size():
			if RACKS[i].y==f and barricades[i]!=2 and rack_rect(i).grow(.28).has_point(v):return false
		if f and not rail and abs(v.x-SIDE.x)<.39 and v.y< -4.88 and v.y> -9.1:return false
	return true

func accessible(v,f):
	if tour:return true
	if f:return chapter>=3
	if chapter==1 and v.y> -5.42:return false
	if chapter<3 and stair(v) and v.y> -5.72:return false
	return true

func crosses(r,a,b):
	var low=0.
	var high=1.
	for axis in range(2):
		var delta=b[axis]-a[axis]
		if abs(delta)<.00001:
			if a[axis]<r.position[axis] or a[axis]>r.end[axis]:return false
		else:
			var p=(r.position[axis]-a[axis])/delta
			var q=(r.end[axis]-a[axis])/delta
			low=maxf(low,minf(p,q))
			high=minf(high,maxf(p,q))
			if low>high:return false
	return true

func visible(a,b,f=0,ht=1.48):
	if not tour and not f and chapter==1 and maxf(a.y,b.y)>-5.1 and minf(a.y,b.y)<-5.1:return false
	for part in solids[f]:
		if part[1]>=ht and crosses(part[0],a,b):return false
	for j in range(doors.size()):
		if doors[j][0]==f and Geometry2D.segment_intersects_segment(a,b,hinge(j),leaf_end(j,angles[j]))!=null:return false
	for j in RACKS.size():
		if barricades[j]==1 and f==RACKS[j].y and crosses(rack_rect(j),a,b):return false
	if not unlocked and not f and crosses(rect(-7,-18.85,.2,4.),a,b):return false
	return true

func grid_pos(v,f):
	var c=Vector2i((v*2.).round())
	if grid[f].region.has_point(c) and not grid[f].is_point_solid(c):return c
	for r in range(1,7):
		for dy in range(-r,r+1):
			for dx in range(-r,r+1):
				var test=c+Vector2i(dx,dy)
				if grid[f].region.has_point(test) and not grid[f].is_point_solid(test):return test
	return c

func path_on(v,u,f):
	return grid[f].get_point_path(grid_pos(v,f),grid_pos(u,f))

func route(v,f,u,to_f):
	# Join the floor grids at the foot and top of the stair. Crossing a stair switches the floor only on its landing.
	if f==to_f:return path_on(v,u,f)
	var a=1 if rail and v.x+u.x>0. else -1
	var x0=23.1 if f else 26.5
	var x1=49.6-x0
	var p=path_on(v,Vector2(a*x0,-7),f)
	p.append(Vector2(a*x0,2.))
	p.append(Vector2(a*x1,2.))
	p.append(Vector2(a*x1,-7.))
	p.append_array(path_on(p[-1],u,to_f))
	return p

static func where(v,f):
	if stair(v): return "东楼梯" if v.x>0 else "西楼梯"
	if abs(v.y)>9. and abs(v.x)<21:
		return ROOMS[clampi(roundi(v.x/14)+1,0,2)+(6 if f else (3 if v.y>0 else 0))]
	if f: return "二楼连廊"
	if abs(v.x)>21 and v.y< -9.:return "洗手间" if v.x>0 else "器材间"
	if abs(v.x)>21 and v.y>9.:return "旧厕" if v.x>0 else "值班室"
	if abs(v.x)>18.:return "西门厅" if v.x<0 else "东门厅"
	if abs(v.y)<5:return "中庭"
	return "北教学廊" if v.y<0 else "南行政廊"
