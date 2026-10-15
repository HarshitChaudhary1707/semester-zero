extends Node3D

const Districts=preload("res://scripts/districts.gd")
var districts:=Districts.new()
const Cast = preload("res://scripts/cast.gd")
const Delivery = preload("res://scripts/delivery.gd")
const CREAM = "f4dda9"
const INK = "332c3a"
const SKIN = "b77951"
const TEAL = "458b84"
const GOLD = "e3a930"
const BRICK = "b96649"
var materials := {}
var shapes := {}
var chunks := {}
var baking := false
var cars: Array[Node3D] = []
var scooter: Node3D
var wheels:Array[Node3D]=[]
var fork:Node3D
var pot: Node3D
var canopy: StandardMaterial3D
var storefronts: Array[StandardMaterial3D] = []
var kabir: Node3D
var iyer: Node3D
var pickups := [Vector2(-4.0,-34.0),Vector2(3.4,-73.0)]
var time := 0.0
var env:=Environment.new()
var sky_mat:=ProceduralSkyMaterial.new()
var sun:=DirectionalLight3D.new()
var evening:=false

func shade(hex: String) -> StandardMaterial3D:
	if not materials.has(hex):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.95
		if hex in ["9a9c95","c9c8bb","b9bbb3","aba99e","91958e","b6b5a6"]:
			m.metallic=.56
			m.roughness=.36
		elif hex in ["29cfc2","35d6ce","eb589f","77d9bd"]:
			m.emission_enabled=true
			m.emission=Color(hex)
			m.emission_energy_multiplier=.48
		elif hex==TEAL:
			m.metallic=.15
			m.roughness=.43
		materials[hex] = m
	return materials[hex]

func part(root: Node3D, kind: String, pos: Vector3, dims: Vector3, color: String, rot := Vector3.ZERO) -> void:
	if not shapes.has(kind):
		var mesh: PrimitiveMesh
		match kind:
			"ball":
				var sphere := SphereMesh.new()
				sphere.radial_segments = 16
				sphere.rings = 10
				mesh = sphere
			"tube", "cone":
				var tube := CylinderMesh.new()
				tube.radial_segments = 18
				tube.rings = 0
				tube.height = 1
				tube.top_radius = 0.08 if kind == "cone" else 0.5
				mesh = tube
			_: mesh = BoxMesh.new()
		shapes[kind] = mesh
	var basis := Basis.from_euler(rot).scaled_local(dims)
	var trans := Transform3D(basis, pos)
	if baking and root == self:
		var key := kind + ":" + color
		if not chunks.has(key): chunks[key] = []
		chunks[key].append(trans)
	else:
		var item := MeshInstance3D.new()
		item.mesh = shapes[kind]
		item.material_override = shade(color)
		root.add_child(item)
		item.transform = trans

func box(p: Vector3,s: Vector3,c: String) -> void:
	part(self,"box",p,s,c)

func word(value: String, pos: Vector3, px: float, color := CREAM, angle := 0.0) -> void:
	var label := Label3D.new()
	label.text = value
	label.font = preload("res://art/type/Display.ttf")
	label.font_size = 64
	label.pixel_size = px
	label.outline_size = 0
	label.modulate = Color(color)
	label.double_sided = false
	add_child(label)
	label.position = pos
	label.rotation.y = angle

func _ready() -> void:
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat.sky_top_color = Color("7299ae")
	sky_mat.sky_horizon_color = Color("d2dce0")
	sky_mat.ground_horizon_color = Color("edbc92")
	sky_mat.sun_angle_max = 9
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.5
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6eee6")
	env.ambient_light_energy = 0.58
	env.fog_enabled = true
	env.fog_light_color = Color("efcba6")
	env.fog_density = 0.0028
	env.fog_sky_affect = .08
	sky_mat.sky_curve=.19
	var environment_node := WorldEnvironment.new()
	environment_node.environment = env
	add_child(environment_node)
	sun.rotation_degrees = Vector3(-39,-33,0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	add_child(sun)
	prepare_materials()
	baking = true
	box(Vector3(0,-0.40,-48),Vector3(150,0.6,195),"a49e6f")
	box(Vector3(0,-0.09,-50),Vector3(15,0.18,135),"59595a")
	for side in [-1,1]:
		box(Vector3(side*9.2,0,-50),Vector3(3.5,0.19,135),"dfbd93")
		for i in range(46):
			box(Vector3(side*7.5,0.04,16-i*3),Vector3(0.24,0.20,2.98),CREAM if i%2==0 else INK)
	for i in range(26):
		box(Vector3(0,0.015,12-i*5),Vector3(0.13,0.02,2.3),"e6cab2")
	for z in [1,-47,-98]:
		for i in range(12): box(Vector3(-6+i*1.1,0.025,z),Vector3(0.58,0.04,2.1),"ddcfb3")
	var shop_colors := ["bd755d","e8bd7b","76999a","cc997f","a37b83","d4a06a"]
	var shop_names := ["PAPPU  •  CANTEEN","XEROX & NOTES","HOSTEL B","CHAI KAKA","CYCLE WORKS","NOVA BOOKS","MOMO POINT","CAMPUS RADIO"]
	for i in range(8):
		for side in [-1,1]:
			if side==1 and i in [2,4,7]: continue
			var z: float = 10-i*14.5
			var h: float = 5.8 + ((i+side+2)%3)*1.65
			var x: float = side*16.0
			var c: String = shop_colors[(i*2+side+1)%shop_colors.size()]
			box(Vector3(x,h/2,z),Vector3(9,h,13.0),c)
			if side>0: collider_at(Vector3(x,h*.5,z),Vector3(9,h,13),"building")
			box(Vector3(x,h,z),Vector3(9.5,0.32,13.4),CREAM)
			box(Vector3(x+side,h+0.8,z+0.8),Vector3(3,1.5,3.2),c)
			part(self,"tube",Vector3(x-side*1.6,h+0.95,z-2.5),Vector3(1.7,1.8,1.7),INK)
			var front:float = side*11.43
			var kitchen:bool = side<0 and i==6
			var radio:bool = side<0 and i==1
			for bay in range(2):
				var tex:int=2+(i+(1 if side>0 else 0))%2
				if i%3==0 and bay==1: tex=1
				if kitchen: tex=0
				if radio: tex=1
				facade(Vector3(front,h*.5,z+(bay-.5)*6.48),Vector2(6.48,h),tex,-side*PI*.5)
			var awning_y:float = h*.47
			for stripe in range(16):
				var cloth:String=["47675d","a69576","895c4d","50626e"][(i+(2 if side>0 else 0))%4]
				if kitchen: cloth="376851"
				part(self,"box",Vector3(front-side*.62,awning_y,z-6.09+stripe*.81),Vector3(1.42,.09,.812),cloth if stripe%3 else "c9bd9d",Vector3(0,0,side*.145))
			var name_text:String = shop_names[(i+(3 if side>0 else 0))%8]
			if kitchen: name_text="PAPPU'S BIRYANI"
			elif radio: name_text="CAMPUS RADIO   91.6"
			elif name_text in ["PAPPU  •  CANTEEN","CAMPUS RADIO"]: name_text="NAGAR PRINT WORKS"
			box(Vector3(front-side*.14,awning_y+.53,z),Vector3(.18,.84,8.4),"344c4a" if kitchen else INK)
			word(name_text,Vector3(front-side*.25,awning_y+.53,z),.0085,CREAM,-side*PI/2)
			for iz in [-4.9,4.9]:
				box(Vector3(front-side*.25,awning_y+.08,z+iz),Vector3(.37,.12,.18),"70594d")
			if i%2==0: balcony(front,side,z-3.1,h*.71)
			if i%2 == (1 if side>0 else 0): tree(side*9.65,z-5.0)
		if i%2==1: bunting(14-i*14.5)
	for loc in pickups: cow(loc)
	tower()
	street_furniture()
	districts.build(self)
	for key in chunks:
		var transforms: Array = chunks[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[key.get_slice(":",0)]
		mm.instance_count = transforms.size()
		for i in range(transforms.size()): mm.set_instance_transform(i,transforms[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = shade(key.get_slice(":",1))
		add_child(instance)
	chunks.clear()
	baking = false
	scooter = make_scooter()
	scooter.position = Vector3(1.8,0,4)
	kabir = person("738444","654838","kabir")
	kabir.position = Vector3(-6.3,0,-23)
	iyer = person("888b93","494555","iyer")
	iyer.position = Vector3(0,0,-104)
	iyer.rotation.y=PI
	kabir.rotation.y=-PI/2
	var nameplate:=Label3D.new()
	nameplate.text="KABIR  /  TIFFIN"
	nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.font=preload("res://art/type/Mono.ttf")
	nameplate.font_size=36
	nameplate.pixel_size=0.005
	nameplate.modulate=Color("ffe99c")
	kabir.add_child(nameplate)
	nameplate.position.y=2.85
	for i in 2: cars.append(make_auto())
	var cook:=person("dbd2b7","514f45","pappu")
	cook.position=Delivery.KITCHEN+Vector3(-3,.1,1.2)
	cook.rotation.y=-PI*.5
	var producer:=person("a9603c","4e5156","producer")
	producer.position=Delivery.RADIO+Vector3(-2.5,.1,1.3)
	producer.rotation.y=-PI*.5
	animate(0)

func city_light(enabled:bool)->void:
	if enabled==evening: return
	evening=enabled
	sun.rotation_degrees=Vector3(-25,-54,0) if evening else Vector3(-39,-33,0)
	sun.light_color=Color("ffd1a0") if evening else Color("fff1da")
	sun.light_energy=.58 if evening else .66
	env.ambient_light_color=Color("a8b7ca") if evening else Color("e6eee6")
	env.ambient_light_energy=.48 if evening else .58
	env.fog_light_color=Color("d4aa94") if evening else Color("efcba6")
	sky_mat.sky_horizon_color=Color("dab39d") if evening else Color("d2dce0")
	sky_mat.sky_top_color=Color("607d97") if evening else Color("7299ae")

func prepare_materials()->void:
	for idx in range(4):
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=preload("res://art/market.jpg") if idx<2 else preload("res://art/arcade.jpg")
		mat.uv1_scale=Vector3(.5,1,1)
		mat.uv1_offset=Vector3((idx%2)*.5,0,0)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		storefronts.append(mat)
	canopy=StandardMaterial3D.new()
	canopy.albedo_texture=preload("res://art/neem.png")
	canopy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	canopy.alpha_scissor_threshold=.47
	canopy.cull_mode=BaseMaterial3D.CULL_DISABLED
	canopy.billboard_mode=BaseMaterial3D.BILLBOARD_FIXED_Y
	canopy.roughness=1
	var asphalt:=shade("59595a")
	asphalt.albedo_texture=preload("res://art/asphalt.jpg")
	asphalt.uv1_triplanar=true
	asphalt.uv1_world_triplanar=true
	asphalt.uv1_scale=Vector3.ONE*.24
	asphalt.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	asphalt.albedo_color=Color("dfdcd6")

func facade(pos:Vector3,dims:Vector2,idx:int,angle:float)->void:
	var face:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=dims
	face.mesh=mesh
	face.material_override=storefronts[idx]
	add_child(face)
	face.position=pos
	face.rotation.y=angle

func tree(x:float,z:float) -> void:
	var h:=7.3+fposmod(absf(z),2.4)
	var crown:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(h*1.10,h)
	crown.mesh=quad
	crown.visibility_range_begin=h*.79
	crown.visibility_range_begin_margin=.4
	crown.material_override=canopy
	add_child(crown)
	crown.position=Vector3(x,h*.5,z)
	part(self,"tube",Vector3(x,.87,z),Vector3(.34,1.72,.36),"716350")
	collider_at(Vector3(x,1.4,z),Vector3(.45,2.8,.48),"tree")
	box(Vector3(x,.12,z),Vector3(1.3,.17,1.3),"817c69")

func collider(body:CollisionObject3D,local:Vector3,dims:Vector3)->void:
	var shape:=BoxShape3D.new()
	shape.size=dims
	var node:=CollisionShape3D.new()
	node.shape=shape
	body.add_child(node)
	node.position=local

func collider_at(pos:Vector3,dims:Vector3,group:String)->void:
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=pos
	body.add_to_group(group)
	collider(body,Vector3.ZERO,dims)

func balcony(front:float,side:int,z:float,h:float)->void:
	box(Vector3(front-side*.49,h,z),Vector3(1.05,.15,3.5),"bbab91")
	for level in [.24,.51,.74]:
		box(Vector3(front-side*1.0,h+level,z),Vector3(.048,.045,3.47),"514c45")
	for i in range(7): box(Vector3(front-side,h+.38,z-1.66+i*.55),Vector3(.044,.76,.041),"514c45")
	part(self,"tube",Vector3(front-side*.46,h+.36,z+.79),Vector3(.41,.65,.41),"a56850")

func street_furniture()->void:
	# Close both ends with buildings visible beyond the playable block.
	for row in range(2):
		var z:float=26+row*15
		for wing in range(5):
			var x:float=(wing-2)*8.2+row*3
			var h:float=6.1+((wing+row)%3)*1.4
			box(Vector3(x,h*.5,z),Vector3(8.1,h,8),"a98664")
			facade(Vector3(x,h*.5,z-4.06),Vector2(8.1,h),2 if wing!=2 else 3,PI)
			box(Vector3(x,h,z),Vector3(8.3,.26,8.35),CREAM)
			if wing%2==0: part(self,"tube",Vector3(x+1,h+.77,z),Vector3(1.5,1.45,1.5),"4e4c48")
	for x in [-7.8,7.8]:
		box(Vector3(x,1.6,14.2),Vector3(1.35,3.2,1.25),BRICK)
		box(Vector3(x,3.22,14.2),Vector3(1.63,.22,1.53),CREAM)
	for x in range(-7,8):
		box(Vector3(x,1.32,14.2),Vector3(.077,2.64,.09),"424e4a")
	for y in [.44,1.92]:
		box(Vector3(0,y,14.2),Vector3(15.2,.11,.13),"424e4a")
	collider_at(Vector3(-11.4,2,-50),Vector3(1,4,136),"wall")
	for z in [-110.5,13.5]: collider_at(Vector3(0,2,z),Vector3(24,4,1),"wall")
	for i in range(8):
		var z:=11.0-i*16
		var side:=1 if i%2==0 else -1
		part(self,"tube",Vector3(side*8.2,2.8,z),Vector3(.14,5.6,.14),"625e52")
		box(Vector3(side*7.65,5.58,z),Vector3(1.25,.08,.11),"625e52")
		box(Vector3(side*7.1,5.47,z),Vector3(.51,.13,.22),"b3ae91")
		collider_at(Vector3(side*8.2,2.55,z),Vector3(.17,5.1,.17),"post")
		for seg in range(8):
			var k:=seg/8.0
			box(Vector3(9.4,5.8-.46*sin(PI*k),z-seg*2),Vector3(.037,.033,2.1),"514c49")
		for d in range(8):
			box(Vector3(side*7.12,.019,z+d*.105),Vector3(.56,.022,.040),"383c3d")
	# Raised sinusoidal speed table. The visible mesh is also the collision surface.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for segment in range(12):
		for corner in [0,1,2,0,2,3]:
			var t:float=(segment+(1 if corner>=2 else 0))/12.0
			var x:=7.38 if corner in [1,2] else -7.38
			st.add_vertex(Vector3(x,.012+.19*pow(sin(t*PI),2),-53+t*2.4))
	st.generate_normals()
	var hump:=MeshInstance3D.new()
	hump.mesh=st.commit()
	hump.material_override=shade("847c66")
	add_child(hump)
	hump.create_trimesh_collision()
	for i in range(10): box(Vector3(-6.7+i*1.48,.204,-51.8),Vector3(.70,.012,.34),"d4c6a3")
	for site in [Delivery.KITCHEN,Delivery.RADIO]:
		box(site+Vector3(-3.55,.57,-1),Vector3(1.0,1.09,2.15),"887358")
		box(site+Vector3(-3.55,1.15,-1),Vector3(1.12,.12,2.27),"adab98")
		collider_at(site+Vector3(-3.55,.57,-1),Vector3(1.02,1.14,2.23),"counter")
	for i in range(3):
		var p:=Delivery.KITCHEN+Vector3(-3.58,1.42,-1.76+i*.68)
		part(self,"tube",p,Vector3(.55,.42,.55),"91958e")
		part(self,"ball",p+Vector3.UP*.217,Vector3(.57,.13,.57),"b6b5a6")
		part(self,"tube",p+Vector3.UP*.295,Vector3(.07,.06,.07),INK)
	for h in [2.2,3.2,4.3]:
		var base:=Delivery.RADIO+Vector3(-4.8,h,2.1)
		box(base,Vector3(.10,2.2,.1),"7d827b")
		box(base+Vector3.UP*.6,Vector3(1.1,.04,.04),"a6a7a0")

func bunting(z:float) -> void:
	for x in [-9.7,9.7]: box(Vector3(x,3.4,z),Vector3(0.16,6.8,0.16),INK)
	for i in range(20):
		var x := -9.5+i
		var y:float=5.6+0.012*x*x
		box(Vector3(x,y,z),Vector3(1.01,0.045,0.045),INK)
		part(self,"cone",Vector3(x,y-0.22,z),Vector3(0.5,0.46,0.06),[GOLD,TEAL,CREAM,BRICK][i%4],Vector3(0,0,PI))

func tower() -> void:
	box(Vector3(0,3,-116),Vector3(40,6,7),BRICK)
	box(Vector3(0,6,-116),Vector3(41,0.5,7.4),CREAM)
	for x in [-15,-10,-5,5,10,15]:
		box(Vector3(x,3.4,-112.42),Vector3(2.2,3.2,0.16),INK)
		part(self,"ball",Vector3(x,5,-112.4),Vector3(2.2,1.8,0.18),INK)
	box(Vector3(0,7.2,-115),Vector3(6.4,14.4,6.4),BRICK)
	for y in [6.4,10.5,14.3]:
		box(Vector3(0,y,-115),Vector3(7.1,0.35,7.1),CREAM)
	part(self,"tube",Vector3(0,12.45,-111.73),Vector3(2.8,0.21,2.8),CREAM,Vector3(PI/2,0,0))
	box(Vector3(0.36,12.45,-111.54),Vector3(0.84,0.12,0.1),INK)
	box(Vector3(0,12.85,-111.52),Vector3(0.12,0.92,0.1),INK)
	part(self,"cone",Vector3(0,16,-115),Vector3(8,3.2,8),"577a73")
	box(Vector3(0,4.8,-111.69),Vector3(6.8,1,0.24),INK)
	word("NOVA NAGAR",Vector3(0,4.8,-111.50),0.013)

func cow(loc:Vector2) -> void:
	var p := Vector3(loc.x,0,loc.y)
	collider_at(p+Vector3(.12,.79,0),Vector3(2.47,1.46,1.02),"cow")
	part(self,"ball",p+Vector3(0,1,0),Vector3(2.4,1.25,1.15),CREAM)
	part(self,"box",p+Vector3(1.12,1.43,0),Vector3(0.68,0.72,0.6),"b28b6a")
	for x in [-0.8,0.8]:
		for z in [-0.35,0.35]: part(self,"tube",p+Vector3(x,0.38,z),Vector3(0.18,0.76,0.18),"a8876b")
	for z in [-0.2,0.2]: part(self,"cone",p+Vector3(1.13,1.93,z),Vector3(0.16,0.45,0.16),INK)

func person(shirt:String,pants:String,role:String) -> Node3D:
	return Cast.new().build(self,shirt,pants,role)

func make_scooter() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	for z in [-0.87,0.85]:
		var axle:=Node3D.new()
		node.add_child(axle)
		axle.position=Vector3(0,.38,z)
		if z<0: fork=axle
		var wheel:=Node3D.new()
		axle.add_child(wheel)
		wheels.append(wheel)
		part(wheel,"tube",Vector3.ZERO,Vector3(.75,.18,.75),"363938",Vector3(0,0,PI/2))
		part(wheel,"tube",Vector3.ZERO,Vector3(.49,.192,.49),"8a9591",Vector3(0,0,PI/2))
		part(wheel,"tube",Vector3.ZERO,Vector3(.39,.201,.39),"474e4d",Vector3(0,0,PI/2))
		for spoke in range(4):
			part(wheel,"box",Vector3.ZERO,Vector3(.212,.43,.027),"aba99e",Vector3(spoke*PI/4,0,0))
		part(wheel,"tube",Vector3.ZERO,Vector3(.14,.23,.14),TEAL,Vector3(0,0,PI/2))
	part(node,"box",Vector3(0,0.47,0),Vector3(0.59,0.16,1.6),TEAL)
	part(node,"ball",Vector3(0,0.78,0.55),Vector3(0.86,0.82,1.3),TEAL)
	part(node,"box",Vector3(0,1.03,0.18),Vector3(0.64,0.19,1.03),"603f36")
	part(node,"ball",Vector3(0,0.89,-0.72),Vector3(0.67,1.1,0.43),CREAM)
	part(node,"ball",Vector3(0,1.43,-.66),Vector3(.45,.25,.39),TEAL)
	for side in [-1,1]:
		part(node,"tube",Vector3(side*.22,1.42,-.58),Vector3(.045,.38,.045),"a9b2ae",Vector3(.57,0,side*1.27))
		part(node,"ball",Vector3(side*.34,1.40,-.48),Vector3(.19,.07,.10),"504a46")
	part(node,"ball",Vector3(0,.67,-.92),Vector3(.51,.28,.79),TEAL)
	part(node,"ball",Vector3(0,1.43,-0.84),Vector3(0.37,0.29,0.2),"fff0ba")
	part(node,"box",Vector3(0,0.78,1.15),Vector3(0.33,0.15,0.09),"c64b37")
	for side in [-1,1]:
		part(node,"tube",Vector3(side*.41,1.56,-.73),Vector3(.032,.31,.032),"b9bbb3",Vector3(.15,0,-side*.28))
		part(node,"ball",Vector3(side*.46,1.71,-.75),Vector3(.18,.114,.05),"b7c6c4")
		part(node,"box",Vector3(side*.22,.99,.96),Vector3(.035,.05,.73),"aba99e")
	pot=Node3D.new()
	node.add_child(pot)
	pot.position=Vector3(0,1.08,.99)
	part(pot,"tube",Vector3(0,.20,0),Vector3(.63,.38,.63),"9a9c95")
	part(pot,"ball",Vector3(0,.397,0),Vector3(.66,.11,.66),"c9c8bb")
	part(pot,"tube",Vector3(0,.465,0),Vector3(.1,.065,.1),INK)
	for x in [-.19,.19]:
		part(pot,"box",Vector3(x,.428,0),Vector3(.045,.043,.53),"865632")
		part(pot,"box",Vector3(x,.21,.25),Vector3(.045,.43,.043),"865632")
	pot.hide()
	return node

func roll_wheels(distance:float,angle:float)->void:
	fork.rotation.y=angle
	for wheel in wheels: wheel.rotate_x(-distance/.375)

func sign_rank()->void:
	box(Vector3(53.6,1.8,-54.7),Vector3(.1,3.6,.1),"545354")
	reader_booth(Vector3(52.7,0,-92.8),"METER UNION  01")
	reader_booth(Vector3(100.7,0,-49.6),"METER UNION  02")
	districts.sign_face("NAGAR MOTOR STAND",Vector3(53.6,3.4,-54.7),5.5,"315c59")

func reader_booth(point:Vector3,title:String)->void:
	box(point+Vector3(0,.46,0),Vector3(.85,.92,.68),"605752")
	box(point+Vector3(0,1.15,0),Vector3(.68,.51,.50),"2e4144")
	box(point+Vector3(0,1.18,.26),Vector3(.47,.24,.04),"35d6ce")
	box(point+Vector3(0,.98,.31),Vector3(.63,.07,.26),"c8b082")
	districts.sign_face(title,point+Vector3(0,2.47,0),3.9,"4c515b")

func make_auto()->AnimatableBody3D:
	var auto := AnimatableBody3D.new()
	auto.sync_to_physics=false
	auto.add_to_group("traffic")
	collider(auto,Vector3(0,1,0),Vector3(1.68,1.7,2.64))
	add_child(auto)
	part(auto,"box",Vector3(0,0.76,0),Vector3(1.65,0.9,2.65),"507b62")
	part(auto,"box",Vector3(0,1.48,.99),Vector3(1.52,.84,.15),"384c50")
	part(auto,"box",Vector3(0,1.23,.59),Vector3(1.23,.22,.42),"744b37")
	part(auto,"box",Vector3(0,1.46,.75),Vector3(1.23,.44,.12),"805d40")
	part(auto,"box",Vector3(0,1.32,-.87),Vector3(1.37,.16,.22),"34434a")
	for side in [-1,1]:
		part(auto,"box",Vector3(side*.72,1.63,-.98),Vector3(.072,.88,.066),INK,Vector3(-.17,0,0))
		part(auto,"box",Vector3(side*.72,1.68,.88),Vector3(.09,.82,.10),INK)
		part(auto,"box",Vector3(side*.88,1.65,-.97),Vector3(.20,.13,.07),"a9ac98")
	var driver:=Node3D.new()
	driver.name="Driver"
	auto.add_child(driver)
	part(driver,"ball",Vector3(0,1.38,-.32),Vector3(.4,.44,.24),"947a56")
	part(driver,"ball",Vector3(0,1.67,-.36),Vector3(.23,.28,.22),"98664a")
	part(driver,"ball",Vector3(0,1.78,-.34),Vector3(.24,.12,.23),"372d30")
	part(auto,"box",Vector3(0,2.12,0),Vector3(1.8,0.25,2.65),GOLD)
	for x in [-0.83,0.83]: part(auto,"tube",Vector3(x,0.4,0.62),Vector3(0.72,0.23,0.72),INK,Vector3(0,0,PI/2))
	part(auto,"ball",Vector3(0,0.8,-1.34),Vector3(0.4,0.24,0.12),CREAM)
	part(auto,"tube",Vector3(0,.37,-1.0),Vector3(.7,.24,.7),INK,Vector3(0,0,PI/2))
	for side in [-1,1]:
		part(auto,"box",Vector3(side*.78,1.51,.65),Vector3(.06,.81,.05),"aba99c")
		part(auto,"box",Vector3(side*.77,1.47,.85),Vector3(.012,.35,.47),"c0ab83")
	return auto

func animate(dt:float) -> void:
	time+=dt
	districts.animate(time)
