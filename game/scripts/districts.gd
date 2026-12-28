extends RefCounted

const Region=preload("res://scripts/outer_region.gd")
const XS := [0.0,48.0,96.0,144.0]
const ZS := [-91.5,-48.0,-19.0]
const CLINIC := Vector3(48,0,-21)
const STAGE := Vector3(183,0,-48)
const BENCH := Vector3(150.4,0,-80)
const MARKET := Vector3(48,0,-48)
var world:Node3D
var grid:=AStar3D.new()
var boat:=Node3D.new()
var tower_reel:=Node3D.new()
var water:MeshInstance3D


static func name_at(p:Vector3)->String:
	if p.x>=600: return "DEVGARH"
	if p.x>=402: return "KAAL RIDGE"
	if p.x>=203: return "JHEELPUR"
	if p.x<21: return "CAMPUS"
	if p.x<73: return "OLD MARKET"
	if p.x<122: return "NEON STRIP"
	return "RIVERSIDE"

func build(street:Node3D)->void:
	world=street
	for ix in XS.size():
		for iz in ZS.size():
			var id:=ix*3+iz
			grid.add_point(id,Vector3(XS[ix],0,ZS[iz]))
			if ix>0: grid.connect_points(id,id-3)
			if iz>0: grid.connect_points(id,id-1)
	grid.add_point(12,STAGE)
	grid.connect_points(10,12)
	ground()
	boulevards()
	blocks()
	bazaar()
	neon()
	riverfront()
	police_post()
	street_furniture()
	night_shift_stops()
	Region.build(world,grid)

func ground()->void:
	world.box(Vector3(87,-.16,-48),Vector3(138,.30,127),"bbac92")
	world.box(Vector3(192,-.16,-48),Vector3(25,.30,127),"b3a383")
	for x:float in [48.,96.,144.]:
		world.box(Vector3(x,-.045,-48),Vector3(12,.10,125),"59595a")
		for z in range(-104,11,6):
			if abs(z+48)>7 and abs(z+19)>7 and abs(z+91)>7: world.box(Vector3(x,.022,z),Vector3(.12,.018,2),"dbca9c")
	for z:float in ZS:
		world.box(Vector3(81.75,-.049,z),Vector3(148.5,.10,12),"59595a")
		for x in range(17,151,6):
			if abs(x-48)>7 and abs(x-96)>7 and abs(x-144)>7: world.box(Vector3(x,.024,z),Vector3(2,.02,.13),"dbca9c")
	for z in [-110.5,13.5]:
		world.collider_at(Vector3(108,1.8,z),Vector3(194,3.6,1),"wall")
		world.box(Vector3(111,1.04,z),Vector3(190,2.08,.55),"ab967d")
	# Continue the quay parapet right up to the two gate posts.
	for span in [[-69,86],[2,28]]:
		world.box(Vector3(203,1.1,span[0]),Vector3(.84,2.2,span[1]),"a47e60")
		world.box(Vector3(203,2.23,span[0]),Vector3(1,.17,span[1]),"dfc59e")
		for z in range(span[0]-span[1]/2,span[0]+span[1]/2,6):
			world.box(Vector3(203,1.2,z),Vector3(1.1,2.4,.62),"86604e")
	world.collider_at(Vector3(203,2,-69),Vector3(1,4,86),"wall")
	world.collider_at(Vector3(203,2,2),Vector3(1,4,28),"wall")

func panel(pos:Vector3,dims:Vector2,idx:int,angle:float)->void:
	if world.storefronts.size()==4:
		for sector in 4:
			var mat:=StandardMaterial3D.new()
			mat.albedo_texture=preload("res://art/districts.jpg")
			mat.uv1_scale=Vector3(.5,.5,1)
			mat.uv1_offset=Vector3((sector%2)*.5,floori(sector/2.0)*.5,0)
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			world.storefronts.append(mat)
	world.facade(pos,dims,4+idx,angle)

func blocks()->void:
	# Continuous arcades have traversable alleys between buildings.
	for band in 3:
		var cx:float=[32.,72.,120.][band]
		var width:float=[18.,30.,30.][band]
		for row in 4:
			var cz:float=[-103.,-70.,-33.5,-3.][row]
			var depth:float=[8.,25.,12.,16.][row]
			var theme:int=[0,1,3][band]
			if row==3 and band==2: theme=2
			var h:=6.8+((band+row)%3)*2.0
			var tint:String=["ac7047","454457","aa816a"][band]
			var pos:=Vector3(cx,h/2,cz)
			world.box(pos,Vector3(width,h,depth),tint)
			world.collider_at(pos,Vector3(width,h,depth),"building")
			world.box(Vector3(cx,h+.08,cz),Vector3(width+.5,.24,depth+.45),"c7b89c")
			world.box(Vector3(cx+2,h+1.1,cz),Vector3(width*.5,2.1,depth*.55),tint)
			for side in [-1,1]:
				for section in 2:
					var fx:=cx+width*(section*.5-.25)
					panel(Vector3(fx,h*.5,cz+side*(depth*.5+.055)),Vector2(width*.5,h),theme,0 if side>0 else PI)
				panel(Vector3(cx+side*(width*.5+.055),h*.5,cz),Vector2(depth,h),theme,side*PI*.5)
			# Rooftop tank, stair head and parapets.
			world.part(world,"tube",Vector3(cx-width*.31,h+1.1,cz+depth*.15),Vector3(2.2,2.2,2.2),"454749")
			world.box(Vector3(cx,h+.32,cz-depth*.5),Vector3(width,.5,.24),tint)
			if band==1:
				for height in [h*.52,h-.17]:
					world.box(Vector3(cx,height,cz),Vector3(width+.22,.09,depth+.22),"29cfc2" if row%2==0 else "eb589f")
	for i in 15:
		var x:=23.0+i*13.3
		var h:=8.0+float((i*11)%19)
		var z:float=-127-(i%3)*10
		world.box(Vector3(x,h*.5,z),Vector3(11,h,11),"7f8382" if i%2 else "9e8c83")
		for floor in range(2,int(h),3):
			world.box(Vector3(x,floor,z+5.54),Vector3(8.5,.72,.08),"697a79")

func sign_face(text:String,pos:Vector3,width:float,color:String,angle:=0.0)->void:
	world.part(world,"box",pos,Vector3(width,.98,.19),color,Vector3(0,angle,0))
	world.word(text,pos+Vector3(0,0,.13).rotated(Vector3.UP,angle),.012,"f8e8bd",angle)

func bazaar()->void:
	for x in [41.0,55.0]: world.box(Vector3(x,3,-83),Vector3(.72,6,.75),"956342")
	world.box(Vector3(48,6.1,-83),Vector3(15,.55,1),"bb9259")
	sign_face("MASALA CHOWK",Vector3(48,6.8,-83),10,"416451")
	for i in 6:
		var z:float=-88+i*6.4
		var x:=40.2 if i%2==0 else 55.8
		world.box(Vector3(x,.56,z),Vector3(2.3,1.12,2.9),"9f7250")
		world.collider_at(Vector3(x,.62,z),Vector3(2.3,1.24,2.9),"stand")
		for side in [-1,1]:
			world.part(world,"tube",Vector3(x+side*.98,1.33,z+1.17),Vector3(.08,2.66,.08),"866449")
		for strip in 7:
			world.box(Vector3(x-1.35+.45*strip,2.72,z),Vector3(.46,.095,3.48),"d9b674" if strip%2==0 else "ac5740")
		for sack in 3:
			world.part(world,"tube",Vector3(x,1.35,z-.77+sack*.76),Vector3(.64,.44,.64),"9a7e59")
			world.part(world,"cone",Vector3(x,1.66,z-.77+sack*.76),Vector3(.64,.31,.64),["d89938","9e4635","a59b62"][sack])
	for z in [-6,-30,-39,-58,-77]: world.tree(54.9,z)
	sign_face("SEVA CLINIC   +",Vector3(53,3,-22.5),7,"397867")

func neon()->void:
	for i in 9:
		var z:float=-92+i*10.8
		if absf(z+92)<7 or absf(z+48)<8 or absf(z+19)<8: continue
		world.box(Vector3(103.2,2.7,z),Vector3(.16,5.4,.16),"4e4957")
		world.box(Vector3(103,5.45,z),Vector3(1,.15,.31),"35d6ce")
		world.box(Vector3(89.1,.25,z+2),Vector3(.8,.50,2),"645665")
	sign_face("VIOLET ARCADE",Vector3(90,4.5,-23),8,"79386a")
	# Cassette monument above the high street.
	world.box(Vector3(103.8,4.8,-31),Vector3(.49,9.6,.49),"595466")
	world.add_child(tower_reel)
	tower_reel.position=Vector3(103.8,10,-31)
	world.part(tower_reel,"box",Vector3.ZERO,Vector3(5.8,3.0,.7),"533d69")
	world.part(tower_reel,"box",Vector3(0,.16,.38),Vector3(5.1,1.6,.1),"da649d")
	for x in [-1.3,1.3]: world.part(tower_reel,"tube",Vector3(x,.1,.5),Vector3(.87,.16,.87),"77d9bd",Vector3(PI/2,0,0))
	for z in [-65,-29]:
		for i in 13:
			var y:=5.7+.008*(i-6)*(i-6)
			world.box(Vector3(90+i,y,z),Vector3(1.02,.032,.035),"524350")
			world.part(world,"ball",Vector3(90+i,y-.16,z),Vector3(.20,.29,.20),"f7b861" if i%2 else "eb589f")

func street_furniture()->void:
	# Painted crossings, raised kerbs and shaded pavements give the junctions scale.
	for x:float in [48.,96.,144.]:
		for z:float in ZS:
			for stripe in 7:
				world.box(Vector3(x-4.35+stripe*1.45,.023,z+7.5),Vector3(.67,.018,1.9),"c6bfaa")
	for x:float in [39.8,56.,88.,104.,136.]:
		for span in [[-83.,-56.],[-40.,-27.]]:
			var middle:float=(span[0]+span[1])*.5
			var length:float=span[1]-span[0]
			world.box(Vector3(x,.048,middle),Vector3(3.4,.11,length),"a39686")
			for z in range(int(span[0])+1,int(span[1]),3):
				world.box(Vector3(x,.111,z),Vector3(3.37,.012,.035),"897e70")
	# The bell and cabinet are the sounds the player collects for Campus Radio.
	var bell:=Vector3(42.2,0,-96.4)
	world.box(bell+Vector3(0,.43,0),Vector3(.85,.86,.8),"936a49")
	world.part(world,"tube",bell+Vector3(0,1.55,0),Vector3(.07,1.4,.07),"655341")
	world.box(bell+Vector3(.23,2.21,0),Vector3(.54,.065,.07),"655341")
	world.part(world,"cone",bell+Vector3(.44,1.97,0),Vector3(.42,.41,.42),"c38e45")
	world.part(world,"ball",bell+Vector3(.44,1.73,0),Vector3(.12,.15,.12),"79543a")
	var cab:=Vector3(89.3,0,-54.5)
	world.box(cab+Vector3(0,.86,0),Vector3(.94,1.72,.81),"373147")
	world.box(cab+Vector3(0,1.94,0),Vector3(1.02,.46,.92),"874277")
	world.part(world,"box",cab+Vector3(0,1.44,.417),Vector3(.67,.53,.08),"35d6ce",Vector3(-.14,0,0))
	world.box(cab+Vector3(0,1.02,.47),Vector3(.95,.11,.34),"67546d")
	world.part(world,"ball",cab+Vector3(-.20,1.12,.47),Vector3(.08,.16,.08),"eb589f")
	world.word("CHIME",cab+Vector3(0,1.94,.48),.0045,"fbe0a9")
	world.collider_at(cab+Vector3(0,.95,0),Vector3(.96,1.90,.84),"cabinet")
	world.collider_at(bell+Vector3(0,.46,0),Vector3(.85,.92,.8),"bell")
	var dj:Node3D=world.person("7b354b","282934","tani")
	dj.position=Vector3(89.4,0,-25.5)
	dj.rotation.y=-2.6
	for side in [-1,1]:
		world.part(dj,"ball",Vector3(side*.102,1.59,.08),Vector3(.11,.29,.12),"3c2a2b")
		world.part(dj,"ball",Vector3(side*.099,1.47,.08),Vector3(.085,.15,.096),"a46139")
		world.part(dj,"ball",Vector3(side*.087,1.427,-.096),Vector3(.070,.093,.085),"201f2b")
	world.part(dj,"ball",Vector3(0,1.42,-.05),Vector3(.209,.045,.155),"4a464a")
	var desk:=Vector3(89.4,0,-26.5)
	world.box(desk+Vector3(0,.54,0),Vector3(1.52,1.08,.73),"9d7151")
	world.box(desk+Vector3(0,1.14,0),Vector3(1.10,.13,.55),"43464c")
	for x in [-.26,.26]:
		world.part(world,"tube",desk+Vector3(x,1.23,0),Vector3(.36,.055,.36),"a89d88")
		world.part(world,"tube",desk+Vector3(x,1.26,0),Vector3(.15,.03,.15),"353d45")
	world.collider_at(desk+Vector3(0,.55,0),Vector3(1.52,1.1,.73),"desk")
	for point in [Vector3(48,0,-91.5),Vector3(96,0,-19)]:
		for side in [-1,1]:
			var pole:Vector3=point+Vector3(side*5.8,2.25,0)
			world.part(world,"tube",pole,Vector3(.10,4.5,.10),"595359")
			world.box(pole+Vector3(-side*.65,1.59,0),Vector3(1.3,1.20,.055),"9d5258")
			world.word("FM",pole+Vector3(-side*.65,1.58,.04),.011,"ffdf93")
	for x:float in [48.,96.,145.]:
		for z:float in [-102.,-69.,-33.,2.]:
			var pole:=Vector3(x+6.7,3.7,z)
			world.part(world,"tube",pole,Vector3(.17,7.4,.17),"726b60")
			world.box(pole+Vector3(-1.15,3.61,0),Vector3(2.4,.105,.12),"655c55")
			world.box(pole+Vector3(-2.19,3.51,0),Vector3(.56,.14,.34),"d4bc89")
			if z<0:
				var dz:=33.0 if z==-102 else (36.0 if z==-69 else 35.0)
				for i in 4:
					var slope:float=(i-1.5)*.085
					world.part(world,"box",Vector3(pole.x,7.12+absf(i-1.5)*.35,z+(i+.5)*dz/4),Vector3(.036,.036,dz*.252),"4c4644",Vector3(-slope,0,0))

func riverfront()->void:
	# Sloped banks sit below the promenade. Both sides are fenced except for the iron bridge.
	water=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(24,142)
	water.mesh=plane
	var shader:=Shader.new()
	shader.code="shader_type spatial;
render_mode cull_disabled;
void fragment(){
 vec2 p=UV*vec2(15.0,64.0);
 float swell=sin(p.y*1.7+TIME*0.7+1.6*sin(p.x*0.7));
 float ripple=sin(p.x*2.4+p.y*3.2-TIME*1.3+swell*2.0);
 float glint=smoothstep(0.88,1.0,ripple)*smoothstep(-0.35,1.0,swell);
 ALBEDO=mix(vec3(0.045,0.24,0.25),vec3(0.31,0.48,0.43),0.22+0.48*glint);
 ROUGHNESS=0.32; METALLIC=0.14;
}"
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	water.material_override=mat
	world.add_child(water)
	water.position=Vector3(168,-.57,-48)
	for x in [156.,179.7]:
		for segment in [[-110.,-52.7],[-43.3,14.]]:
			var cz:float=(segment[0]+segment[1])*.5
			var length:float=segment[1]-segment[0]
			world.collider_at(Vector3(x,.7,cz),Vector3(.5,1.5,length),"railing")
			for y in [.45,.94]: world.box(Vector3(x,y,cz),Vector3(.14,.13,length),"536a63")
			for z in range(int(segment[0])+1,int(segment[1]),3): world.box(Vector3(x,.55,z),Vector3(.19,1.1,.19),"686d63")
	world.box(Vector3(168,-.025,-48),Vector3(24.5,.12,9.5),"59595a")
	for x in range(158,180,5): world.box(Vector3(x,.052,-48),Vector3(2,.018,.13),"efc367")
	for side in [-1,1]:
		var z:float=-48+side*4.7
		world.collider_at(Vector3(168,.85,z),Vector3(24,1.7,.26),"railing")
		for h in [.9,3.8]: world.box(Vector3(168,h,z),Vector3(24.4,.18,.18),"587871")
		for i in 6:
			var x:=157.9+i*4
			world.box(Vector3(x,1.95,z),Vector3(.17,3.9,.17),"536d66")
			world.part(world,"box",Vector3(x+1.94,1.95,z),Vector3(.15,5.46,.15),"65847b",Vector3(0,0,(-1 if i%2 else 1)*.79))
	for i in 6:
		world.tree(151.8,-100+i*18)
		var z:float=-98+i*18
		world.box(Vector3(150.4,.55,z),Vector3(1.12,.18,2.5),"975e47")
		world.box(Vector3(150.9,.90,z),Vector3(.14,.71,2.5),"9d6c4c")
	world.box(Vector3(191,.36,-48),Vector3(8,.72,13),"805846")
	world.collider_at(Vector3(191,.36,-48),Vector3(8,.72,13),"stage")
	world.box(Vector3(194,3.0,-48),Vector3(.28,5.2,12),"436068")
	for z in [-53,-43]:
		world.box(Vector3(189,3.7,z),Vector3(.11,7.4,.11),"4b5253")
		world.box(Vector3(188,.98,z),Vector3(1.2,1.9,1.4),"303541")
	world.box(Vector3(191,7.1,-48),Vector3(8.4,.24,13.8),"934d54")
	sign_face("FERRY FM   /   LIVE",Vector3(189,5,-48),9,"454356",-PI/2)
	world.add_child(boat)
	world.part(boat,"ball",Vector3.ZERO,Vector3(3.4,1.47,9.1),"a34e38")
	world.part(boat,"box",Vector3(0,.68,.2),Vector3(2.8,.20,6.8),"cbab73")
	world.part(boat,"box",Vector3(0,1.26,.5),Vector3(2.3,1.10,4.7),"d8c69e")
	world.part(boat,"box",Vector3(0,1.55,.45),Vector3(2.32,.47,4.12),"526d72")
	world.part(boat,"box",Vector3(0,1.92,.5),Vector3(2.8,.17,5.2),"436861")
	# Four seeded, displaced rock shelves frame the river at the ends of the promenade.
	world.visuals.create_rock_outcrop(world,Vector3(185,-.12,-105),Vector2(5.2,7.0),8301)
	world.visuals.create_rock_outcrop(world,Vector3(198,-.12,-102),Vector2(6.8,5.8),8302)
	world.visuals.create_rock_outcrop(world,Vector3(185,-.12,8.5),Vector2(5.8,6.5),8303)
	world.visuals.create_rock_outcrop(world,Vector3(198,-.12,6.0),Vector2(6.6,5.6),8304)

func police_post()->void:
	world.box(Vector3(58,1.43,-11.1),Vector3(4.0,2.85,3.2),"d8c79e")
	world.collider_at(Vector3(58,1.43,-11.1),Vector3(4,2.85,3.2),"post")
	world.box(Vector3(58,1.75,-12.6),Vector3(2.8,.94,.05),"596f72")
	sign_face("NAGAR PATROL",Vector3(58,3.18,-12.7),4.8,"394957",PI)
	# Parallel parking bay beside the promenade, clear of the through lane.
	var p:=Vector3(153.6,0,-30)
	world.box(p+Vector3.DOWN*.01,Vector3(3,.08,6),"59595a")
	for edge in [-1,1]:
		world.box(p+Vector3(1.45*edge,.05,0),Vector3(.09,.02,6),"ddd2ae")
	world.box(p+Vector3(0,.85,0),Vector3(2.04,.93,4.16),"bcbeb3")
	world.box(p+Vector3(0,1.47,.21),Vector3(1.77,.74,2.46),"465b63")
	world.box(p+Vector3(0,1.91,.25),Vector3(1.95,.19,2.70),"b6c4bd")
	for x in [-1.,1.]:
		world.box(p+Vector3(x,1.02,0),Vector3(.08,.17,3.9),"375777")
		for z in [-1.28,1.22]: world.part(world,"tube",p+Vector3(x,.45,z),Vector3(.81,.25,.81),"333236",Vector3(0,0,PI/2))
	for i in 2: world.box(p+Vector3(-.3+i*.6,2.13,.1),Vector3(.55,.23,.22),"618bc7" if i else "d45662")
	world.collider_at(p+Vector3(0,.82,0),Vector3(2.1,1.6,4.2),"patrol_car")

func night_shift_stops()->void:
	# Curbside booking board and covered cassette exchange beside their mission stops.
	var board:=Vector3(102.7,0,-26.8)
	for dx in [-.78,.78]:
		world.box(board+Vector3(dx,1.15,0),Vector3(.09,2.3,.09),"43575a")
	sign_face("AAKHRI LOCAL",board+Vector3(0,2.05,0),2.4,"2c5d57")
	world.box(board+Vector3(0,.57,.3),Vector3(2.05,.16,.52),"bc976b")
	var stall:=Vector3(54.7,0,-97.8)
	world.box(stall+Vector3(0,.63,0),Vector3(1.65,1.24,.74),"68493c")
	for i in 8:
		world.box(stall+Vector3(-.66+.18*i,1.34,0),Vector3(.13,.26,.25),"dbc698" if i%2 else "5c7980")
	sign_face("TAPE EXCHANGE",stall+Vector3(0,1.95,-.2),2.15,"724738")

func animate(t:float)->void:
	tower_reel.rotation.y=t*.35
	boat.position=Vector3(168,-.36+sin(t*1.5)*.055,-76+sin(t*.061)*18)
	boat.rotation.z=sin(t*.8)*.025

func boulevards()->void:
	# Continuous paving between junctions. Keep stripes out of the turning lanes.
	for z:float in ZS:
		for x in [10.,40.,56.,88.,104.,136.]:
			for i in 8:
				world.box(Vector3(x,.04,z-4.55+i*1.3),Vector3(1.65,.018,.58),"e0d8c0")
		for x in [24.,72.,120.]:
			for side in [-1,1]:
				var edge:float=z+side*5.62
				world.box(Vector3(x,.026,edge),Vector3(28,.014,.11),"eee0bd")
				world.box(Vector3(x,.025,z+side*6.79),Vector3(29,.09,1.55),"b9a588")
				world.box(Vector3(x,.095,z+side*6.12),Vector3(29,.11,.2),"d7c4a1")
				for i in 10:
					world.box(Vector3(x-13.5+3*i,.08,z+side*6.8),Vector3(.035,.012,1.5),"806e61")
				var at:=Vector3(x+side*9,.042,z-side*2.7)
				world.box(at,Vector3(2.35,.012,.14),"e5d8b7")
				for branch in [-1,1]:
					world.part(world,"box",at+Vector3(side*.72,0,branch*.29),Vector3(1,.016,.14),"e5d8b7",Vector3(0,branch*side*.64,0))
	for x in [48.,96.,144.]:
		for span in [[-108.,-100.],[-83.,-57.],[-39.,-28.],[-10.,10.]]:
			for side in [-1,1]:
				world.box(Vector3(x+side*5.64,.023,(span[0]+span[1])*.5),Vector3(.1,.015,span[1]-span[0]),"e3d9bb")
	# The eastbound boulevards use different shopfront colours and overhead signs.
	for entry in [[-91.5,"MASALA CHOWK","a95937"],[-48.,"FERRY ROAD","28665f"],[-19.,"VIOLET ARCADE","734068"]]:
		var z:float=entry[0]
		for side in [-1,1]:
			world.box(Vector3(18,3,z+side*6.5),Vector3(.21,6,.21),"394951")
			world.collider_at(Vector3(18,3,z+side*6.5),Vector3(.21,6,.21),"post")
		world.box(Vector3(18,5.9,z),Vector3(.32,.22,13.4),"394951")
		sign_face(entry[1],Vector3(17.8,5.65,z),8,entry[2],-PI/2)
		sign_face("NOVA CAMPUS",Vector3(18.2,5.65,z),8,"295753",PI/2)
	for z in [-103,-79,-63,-36,-7,6]:
		palm(Vector3(153,0,z),7+sin(z)*1.4)
	for x in [30,62,81,111,128]:
		palm(Vector3(x,0,-12.65),6.3+cos(x))
	# Lit canopy over the arcade's recessed frontage.
	world.box(Vector3(72,4.4,-26.6),Vector3(28,.38,2.1),"493949")
	for y in [4.23,4.62]:
		world.box(Vector3(72,y,-25.52),Vector3(28,.10,.11),"eb589f")
	for x in range(59,87,2):
		world.box(Vector3(x,4.1,-26),Vector3(.8,.11,.32),"29cfc2")
	sign_face("NISHA   /   CINEMA",Vector3(72,5.38,-26.3),11,"5a3759")

func palm(base:Vector3,h:float)->void:
	world.collider_at(base+Vector3.UP*1.6,Vector3(.36,3.2,.36),"tree")
	for i in 7:
		var radius:=.44-i*.026
		world.part(world,"tube",base+Vector3(0,h*(i+.5)/7,0),Vector3(radius,h/7+.03,radius),"846449")
	var top:=base+Vector3.UP*h
	for i in 11:
		var angle:=i*2.4+base.z
		var axis:=Vector3(cos(angle),0,sin(angle))
		var rise:=.4+sin(i*7.3)*.52
		for k in 3:
			var v:=k+.5
			var center:=top+axis*v+Vector3.UP*(rise*v-.24*v*v)
			world.part(world,"ball",center,Vector3(1.65,.16,.86-.18*k),"39715a" if i%2 else "6b8749",Vector3(0,-angle,atan(rise-.48*v)))
