extends RefCounted

# Centre, frontage, depth, height and facade from the original district atlas.
const BLOCKS:=[
	[221,-35,14,13,7,0],[238,-36,16,16,10,3],[264,-34,11,12,6,0],
	[277,-35,14,14,9,0],[292,-35,13,14,7,3],[303,-34,7,12,12,0],
	[229,-2,29,15,9,3],[263,-3,12,13,8,0],[282,-1,19,16,11,3],
	[302,-4,14,12,6,0],[268,-61,21,14,9,3],[292,-60,16,12,6,0],
	[233,-68,22,28,10,0],[269,-91,20,15,8,3],[296,-91,22,16,11,0],
	[332,-3,17,15,6,3],[366,-35,19,13,8,0],[385,-36,15,14,6,3],
	[610,-4,16,12,12,3],[634,-2,22,16,17,1],[662,-3,19,14,11,3],
	[621,-41,28,20,9,1],[624,-88,34,19,7,3],[665,-37,24,14,7,1],
	[708,-5,31,12,9,3],[745,-35,16,16,13,1],[748,-76,12,32,11,3]
]
const LANES:=[
	[250,-19,250,-76],[250,-76,315,-76],[315,-76,315,-19],
	[250,-48,315,-48],[346,-19,346,-49],[600,-19,600,-68],
	[600,-68,649,-68],[649,-68,649,-19],[694,-19,694,-49],
	[728,-19,728,-48],[728,-48,738,-48],[738,-48,738,-100]
]

static func build(w:Node3D)->void:
	for b in BLOCKS:
		var x:float=b[0]
		var z:float=b[1]
		var width:float=b[2]
		var depth:float=b[3]
		var h:float=b[4]
		var tint:String=["b47752","48505c","9b7471","b29276"][b[5]]
		var pos:=Vector3(x,h*.5,z)
		var dims:=Vector3(width,h,depth)
		w.box(pos,dims,tint)
		w.collider_at(pos,dims,"building")
		for side:int in [-1,1]:
			var n:=ceili(width/12.)
			for i in n:
				var dx:=width*((i+.5)/n-.5)
				w.districts.panel(pos+Vector3(dx,0,side*(depth*.5+.055)),Vector2(width/n,h),b[5],0 if side>0 else PI)
			w.districts.panel(pos+Vector3(side*(width*.5+.055),0,0),Vector2(depth,h),b[5],PI*.5*side)
		w.box(Vector3(x,h+.12,z),Vector3(width+.6,.26,depth+.6),"d5c4a9")
		w.box(Vector3(x+width*.21,h+.95,z),Vector3(width*.32,1.9,depth*.46),tint)
		w.part(w,"tube",Vector3(x-width*.25,h+1.15,z),Vector3(2,2.3,2),"444449")
		if x<400: w.balcony(x+width*.5,-1,z,h*.62)
	for lane in LANES:
		var a:=Vector3(lane[0],0,lane[1])
		var b:=Vector3(lane[2],0,lane[3])
		var span:=(b-a).abs()
		w.box((a+b)/2,span+Vector3(8,.05,8),"59595a")
		for i in range(4,int(span.length()),6):
			w.box(a+a.direction_to(b)*i+Vector3.UP*.04,span.normalized()*1.6+Vector3(.12,.02,.12),"dbca9c")
	for span in [[207,244],[257,308],[322,339],[353,396],[606,642],[656,686],[701,721],[734,756]]:
		var mid:float=(span[0]+span[1])*.5
		for side:int in [-1,1]:
			var z:float=-19+side*7.65
			w.box(Vector3(mid,.04,z),Vector3(span[1]-span[0],.11,3.4),"b2a18b")
			for x in range(span[0],span[1],3):
				w.box(Vector3(x,.105,z),Vector3(.045,.015,3.38),"897e70")
			for x in range(span[0]+2,span[1],19):
				w.part(w,"tube",Vector3(x,3.1,z),Vector3(.16,6.2,.16),"485355")
				w.box(Vector3(x,6.12,z-side*.85),Vector3(.18,.15,1.9),"485355")
				w.box(Vector3(x,6,z-side*1.7),Vector3(.54,.12,.85),"ffe4a8")
	for x in [250,315,346,600,649,694,728]:
		for i in 7: w.box(Vector3(x-4.2+i*1.4,.065,-25),Vector3(.7,.02,1.7),"d6ccae")
	jheelpur(w)
	devgarh(w)
	skyline(w)

static func jheelpur(w:Node3D)->void:
	for x in [243,257]:
		w.box(Vector3(x,3.1,-28),Vector3(.85,6.2,.9),"aa633e")
		w.part(w,"ball",Vector3(x,6.6,-28),Vector3(1.4,1.6,1.4),"d8a858")
	w.box(Vector3(250,6,-28),Vector3(15.5,.5,1.2),"cca475")
	w.districts.sign_face("JHEELPUR   /   GHAT BAZAAR",Vector3(250,6.65,-28),12,"35655c")
	for i in 6:
		var x:=262+i*8.1
		var color:String=["bf553f","357269","d18b39"][i%3]
		for j in 10:
			w.part(w,"box",Vector3(x-2.7+j*.6,3,-26.2),Vector3(.61,.13,3.4),color if j%2 else "f1d6a0",Vector3(.18,0,0))
		w.box(Vector3(x,1,-26.4),Vector3(4.4,.9,1.3),"865d40")
		w.collider_at(Vector3(x,.72,-26.4),Vector3(4.4,1.45,1.3),"stand")
		for j in 5:
			w.part(w,"ball",Vector3(x-1.6+j*.8,1.52,-26.4),Vector3(.72,.42,.95),["da8032","a8452b","848c43"][j%3])
	for x in [263,284,302,329]:
		for i in 17:
			var y:=5.5+.018*(i-8)*(i-8)
			w.box(Vector3(x,y,-27+i),Vector3(.054,.045,1.04),"514453")
			w.part(w,"cone",Vector3(x,y-.25,-27+i),Vector3(.06,.54,.48),["d95341","e9b34c","388983"][i%3],Vector3(PI,0,0))
	# A long, low pavilion and stepped landing frame the west side of the water.
	for i in 5:
		w.box(Vector3(322+i*.8,.38-.1*i,-73),Vector3(.85,.85,16),"c99163")
	for x in [319,322]:
		for z in [-80,-74,-68]:
			w.part(w,"tube",Vector3(x,2.35,z),Vector3(.37,4.7,.37),"dfba8b")
	w.box(Vector3(320.5,4.7,-74),Vector3(5.8,.4,15),"b1593d")
	for z in [-78,-70]:
		w.part(w,"ball",Vector3(320.5,4.9,z),Vector3(4,3.6,4),"d6a15e")
		w.part(w,"cone",Vector3(320.5,7,z),Vector3(.48,1.4,.48),"916133")
	for x in [334,358,363]:
		w.part(w,"ball",Vector3(x,-.36,-77+x%4),Vector3(1.65,.78,5),"995434")
		w.box(Vector3(x,.01,-77+x%4),Vector3(1.18,.08,3.6),"e2ab66")
	for x in [215,238,264,290,330,361,383]: w.tree(x,-10)

static func devgarh(w:Node3D)->void:
	# The headworks have a gantry crane, freight yard, and a dam with six spillways.
	w.districts.sign_face("DEVGARH   /   WATER WORKS",Vector3(621,5.1,-30.72),15,"325762")
	for x in [608,637]:
		for z in [-57,-63]:
			w.box(Vector3(x,5,z),Vector3(.52,10,.52),"b57e35")
		w.box(Vector3(x,10,-60),Vector3(.86,1,7),"c79646")
	for z in [-57,-63]:
		w.box(Vector3(622,10.6,z),Vector3(37,.95,.58),"d9a045")
		for x in range(605,641,3):
			w.part(w,"box",Vector3(x,11.55,z),Vector3(3.45,.17,.22),"a56e33",Vector3(0,0,.52 if x%2 else -.52))
	w.box(Vector3(627,10,-60),Vector3(3.5,2,7),"435762")
	w.part(w,"tube",Vector3(627,7,-60),Vector3(.08,5,.08),"433d3e")
	w.box(Vector3(627,4.6,-60),Vector3(1.4,.45,.5),"ce883b")
	for i in 7:
		var x:=658+i*11
		w.box(Vector3(x,4.5,-98),Vector3(2,9,7),"9b998b")
		if i<6:
			w.box(Vector3(x+5.5,3.2,-98),Vector3(9,6.4,3),"466474")
			for y in range(1,7): w.box(Vector3(x+5.5,y,-96.4),Vector3(9,.12,.28),"809299")
	w.box(Vector3(691,9,-98),Vector3(72,.6,8),"bdb4a0")
	w.collider_at(Vector3(691,4.6,-98),Vector3(72,9.2,7),"dam")
	w.districts.sign_face("DEV TAL   •   04",Vector3(691,9.75,-94),11,"874c33")
	for i in 9:
		var x:=606+i%3*10
		var z:float=-102-floori(i/3.)*3.4
		w.box(Vector3(x,1.4,z),Vector3(9,2.8,3),["914733","396372","997e48"][i%3])
		w.collider_at(Vector3(x,1.4,z),Vector3(9,2.8,3),"freight")
		for j in 11: w.box(Vector3(x-4+j*.8,1.4,z+1.53),Vector3(.1,2.6,.1),"514e4c")
	for x in [604,639,668,712,734]:
		for z in [-10,-28]:
			w.box(Vector3(x,4,z),Vector3(.21,8,.22),"565450")
			w.box(Vector3(x,7.7,z),Vector3(.24,.19,3.6),"524d49")
			for k in 3: w.box(Vector3(x+13,7.65,z+k-1),Vector3(26,.038,.038),"433f40")

static func skyline(w:Node3D)->void:
	# The visible skyline continues past the collision boundary on both sides.
	for side in [-1,1]:
		var edge:float=16 if side==1 else -112
		w.box(Vector3(485,-.6,edge+side*70),Vector3(570,1,140),"838a65")
		mountain_backdrop(w,edge,side)
		for i in 34:
			var x:=214+i*16.5
			var z:float=edge+side*(25+fmod(i*23.6,21))
			if x<400 or x>610:
				var floors:=3+i%4
				var height:float=floors*2.9
				w.box(Vector3(x,height/2,z),Vector3(12,height,12),"aa846c" if x<400 else "738183")
				for floor_id in floors:
					w.box(Vector3(x,2+floor_id*2.9,z-side*6.05),Vector3(10,1,.18),"54575a")
				w.part(w,"tube",Vector3(x-2,height+1,z),Vector3(2.3,2,2.3),"565254")
		for x in range(215,760,8):
			var z:float=edge+side*(2+fmod(x*.43,5))
			if x<400 or x>600:
				w.part(w,"tube",Vector3(x,2,z),Vector3(.52,4,.52),"5e4538")
				for j in 4:
					w.part(w,"ball",Vector3(x+sin(j*4.1)*2,3.9+fmod(x*.71+j,3),z+cos(j*4.1)*2),Vector3(4.5,4+fmod(x*.7,2),5),"50694c" if (x+j)%3 else "768051")
	for i in 9:
		w.part(w,"ball",Vector3(788,-4,-110+17*i),Vector3(46,38+i%3*12,62),"727966")
	for x in [666,709]:
		for dx in [-1.6,1.6]:
			w.part(w,"box",Vector3(x+dx,16,-101),Vector3(.24,15,.24),"575c60",Vector3(0,0,dx*.076))
		for y in [18,21,23]:
			w.box(Vector3(x,y,-101),Vector3(9,.25,.32),"53595b")
		for i in 7:
			for sign_x in [-1,1]:
				w.part(w,"box",Vector3(x,10+i*2,-101),Vector3(3.8,.13,.16),"56585a",Vector3(0,0,sign_x*.54))
	for k in [-3,0,3]:
		for i in 43:
			w.box(Vector3(666.5+i+k,21+.005*(i-21)*(i-21),-101),Vector3(1.08,.055,.055),"454745")
	for x in [613,622,631]:
		w.box(Vector3(x,.85,-54),Vector3(6,1.7,2.6),"804734")
		w.collider_at(Vector3(x,.85,-54),Vector3(6,1.7,2.6),"cargo")
		for j in 6: w.box(Vector3(x-2.5+j,.88,-55.35),Vector3(.09,1.58,.12),"d7af78")
	for x in [643,655,674,708,720,737]:
		w.part(w,"tube",Vector3(x,3,-92),Vector3(.18,6,.18),"575552")
		w.box(Vector3(x,6,-92),Vector3(1.4,.58,.35),"fce1a5")

static func mountain_backdrop(w:Node3D,edge:float,side:int)->void:
	var noise:=FastNoiseLite.new()
	noise.seed=781+side
	noise.frequency=.032
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 156:
		for iz in 22:
			for offset:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
				var x:=178.0+4*(ix+offset.x)
				var d:=4.0*(iz+offset.y)
				var z:=edge+side*(9+d)
				var ridge:=smoothstep(0,52,d)*(1.0-.8*smoothstep(57,89,d))
				var h:=ridge*(33+17*sin(x*.052)+noise.get_noise_2d(x,z)*28)-1
				mesh.set_color(Color("556655").lerp(Color("928779"),smoothstep(9,40,h)))
				mesh.add_vertex(Vector3(x,h,z))
	mesh.generate_normals(side>0)
	var peaks:=MeshInstance3D.new()
	peaks.mesh=mesh.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	peaks.material_override=material
	w.add_child(peaks)
