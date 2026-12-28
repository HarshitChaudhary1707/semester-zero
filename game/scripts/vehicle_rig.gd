extends Node3D

# Physics bodies stay upright. Only the sprung body moves relative to the axles.
var shell:=Node3D.new()
var axles:Array[Node3D]=[]
var red:=Node3D.new()
var white:=Node3D.new()
var street:Node
var body:Node3D
var game:Node
var kind:String
var radius:=.354
var previous:=Vector3.INF
var old_yaw:=0.
var velocity:=0.
var spring:=Vector2.ZERO
var braking:=false
var reversing:=false
var steer:=0.
var spin:=0.
var bounce:=0.
var bounce_v:=0.

func setup(w:Node,vehicle:Node3D,model:String,color:String)->void:
	street=w
	game=w.get_parent()
	body=vehicle
	kind=model
	name="RunningGear"
	vehicle.add_child(self)
	add_child(shell)
	shell.name="Coachwork"
	shell.add_child(red)
	shell.add_child(white)
	red.hide()
	white.hide()
	if kind=="sedan": sedan(color)
	elif kind=="auto": rickshaw()
	elif kind=="bus": bus(color)
	else: scooter()
	shadow()
	# Bake rigid trim into one surface per finish; wheels and lights stay independent.
	batch(shell)

func batch(root:Node3D)->void:
	var groups:={}
	for node in root.get_children():
		if not node is MeshInstance3D or not node.mesh is BoxMesh: continue
		var key:Material=node.material_override
		if not groups.has(key):
			var tool:=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key]=tool
		groups[key].append_from(node.mesh,0,node.transform)
		node.free()
	for key in groups:
		var item:=MeshInstance3D.new()
		item.mesh=groups[key].commit()
		item.material_override=key
		root.add_child(item)

func shadow()->void:
	if not street.shapes.has("contact"):
		var grad:=Gradient.new()
		grad.offsets=PackedFloat32Array([0.,.55,1.])
		grad.colors=PackedColorArray([Color(0,0,0,.66),Color(0,0,0,.47),Color(0,0,0,0)])
		var texture:=GradientTexture2D.new()
		texture.gradient=grad
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(.5,.5)
		texture.fill_to=Vector2(1,.5)
		var material:=StandardMaterial3D.new()
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_texture=texture
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE
		plane.material=material
		street.shapes.contact=plane
	var shade:=MeshInstance3D.new()
	shade.mesh=street.shapes.contact
	shade.scale={"sedan":Vector3(2.85,1,5.5),"bus":Vector3(3,1,8),"auto":Vector3(2.65,1,4),"bike":Vector3(1.38,1,3.2)}[kind]
	shade.position.y=.052
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)

func finish(color:String,glow:=false)->StandardMaterial3D:
	var key:="vehicle"+color+str(glow)
	if not street.materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.metallic=.25
		m.roughness=.25
		if glow:
			m.emission_enabled=true
			m.emission=Color(color)
			m.emission_energy_multiplier=1.8
		street.materials[key]=m
	return street.materials[key]

func part(pos:Vector3,dims:Vector3,color:String,rot:=Vector3.ZERO,parent:Node3D=null)->void:
	var root:=parent if parent else shell
	street.part(root,"box",pos,dims,color,rot)
	if parent==red or parent==white or color=="ffeda2": root.get_child(-1).material_override=finish(color,true)

func plate(pos:Vector3,value:String,width:=.52)->void:
	part(pos,Vector3(width,.154,.035),"efc563")
	var text:=Label3D.new()
	text.font=preload("res://art/type/Mono.ttf")
	text.font_size=48
	text.pixel_size=width/(value.length()*33.)
	text.outline_size=0
	text.text=value
	text.modulate=Color("1b2131")
	text.position=pos+Vector3(0,0,.021)
	text.visibility_range_end=26
	shell.add_child(text)

# Each section is height, half width, front, rear, corner cut.
func loft(rows:Array,color:String)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev:Array=[]
	for row in rows:
		var y:float=row[0]
		var x:float=row[1]
		var a:float=row[2]
		var b:float=row[3]
		var d:float=row[4]
		var ring:=[Vector3(-x+d,y,a),Vector3(x-d,y,a),Vector3(x,y,a+d),Vector3(x,y,b-d),Vector3(x-d,y,b),Vector3(-x+d,y,b),Vector3(-x,y,b-d),Vector3(-x,y,a+d)]
		for i in 8:
			var j:=(i+1)%8
			if prev.is_empty():
				for p in [ring[j],ring[i],Vector3(0,y,(a+b)/2)]: st.add_vertex(p)
			else:
				for p in [prev[i],prev[j],ring[j],prev[i],ring[j],ring[i]]: st.add_vertex(p)
			if row==rows[-1]:
				for p in [ring[i],ring[j],Vector3(0,y,(a+b)/2)]: st.add_vertex(p)
		prev=ring
	st.generate_normals()
	var item:=MeshInstance3D.new()
	item.mesh=st.commit()
	item.material_override=finish(color)
	shell.add_child(item)

func wheel(x:float,z:float)->void:
	var pivot:=Node3D.new()
	var tire:=Node3D.new()
	add_child(pivot)
	pivot.position=Vector3(x,radius,z)
	axles.append(pivot)
	pivot.add_child(tire)
	for layer in [[1.,.205,"191c24"],[.74,.218,"33313a"],[.66,.224,"b4c0c0"],[.55,.235,"282e39"],[.23,.254,"a5afad"]]:
		var diameter:float=2*radius*layer[0]
		street.part(tire,"tube",Vector3.ZERO,Vector3(diameter,layer[1],diameter),layer[2],Vector3(0,0,PI/2))
	for i in 3:
		part(Vector3.ZERO,Vector3(.246,radius*1.17,.041),"b9bbb3",Vector3(i*PI/3,0,0),tire)
	batch(tire)
	for j in tire.get_child_count():
		var mesh:MeshInstance3D=tire.get_child(j)
		if j>0:
			mesh.visibility_range_end=38
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sedan(color:String)->void:
	loft([[.26,.79,-1.77,1.77,.17],[.43,.884,-1.91,1.89,.14],[.81,.912,-1.89,1.85,.15],[.94,.883,-1.81,1.82,.19],[1.01,.834,-1.2,1.58,.13]],color)
	loft([[1.008,.806,-1.11,1.52,.14],[1.48,.686,-.48,1.02,.13],[1.53,.65,-.4,.95,.12]],"253949")
	loft([[1.48,.707,-.49,1.04,.13],[1.555,.66,-.42,.98,.14],[1.58,.55,-.29,.83,.14]],color)
	for side in [-1,1]:
		wheel(.842*side,-1.16)
		wheel(.842*side,1.16)
		for z in [-1.16,1.16]:
			for i in 9:
				var arc:=PI*(i+.5)/9.
				part(Vector3(side*.924,radius+sin(arc)*.386,z+cos(arc)*.386),Vector3(.046,.061,.143),"232632",Vector3(PI/2-arc,0,0))
		part(Vector3(side*.91,.679,.262),Vector3(.018,.54,.018),"373b48")
		part(Vector3(.915*side,.47,0),Vector3(.048,.11,1.56),"222732")
		part(Vector3(.91*side,.775,0),Vector3(.019,.034,3.39),"b9bbb3")
		part(Vector3(.749*side,1.25,.27),Vector3(.075,.52,.105),"19232c",Vector3(0,0,side*.25))
		part(Vector3(.755*side,1.25,-.685),Vector3(.063,.78,.076),color,Vector3(.86,0,side*.24))
		part(Vector3(.752*side,1.25,1.14),Vector3(.078,.683,.157),color,Vector3(-.73,0,side*.24))
		part(Vector3(.822*side,1.022,.21),Vector3(.045,.038,2.33),"b9bbb3")
		part(Vector3(.858*side,1.057,-.65),Vector3(.205,.058,.069),"222932")
		part(Vector3(.922*side,1.105,-.65),Vector3(.23,.117,.16),color)
		part(Vector3(.928*side,1.106,-.565),Vector3(.168,.082,.02),"b6b5a6")
		for z in [.1,.935]: part(Vector3(.906*side,.892,z),Vector3(.035,.04,.19),"aba99e")
		part(Vector3(.571*side,.765,-1.893),Vector3(.395,.17,.054),"212932")
		part(Vector3(.57*side,.78,-1.925),Vector3(.32,.08,.022),"ffeda2")
		part(Vector3(.725*side,.743,-1.927),Vector3(.052,.088,.022),"ff9a32")
		part(Vector3(.55*side,.785,1.874),Vector3(.43,.178,.063),"501c30")
		for y in [.737,.815]:
			part(Vector3(.55*side,y,1.909),Vector3(.384,.046,.02),"da3742")
			part(Vector3(.55*side,y,1.922),Vector3(.384,.05,.02),"ff2833",Vector3.ZERO,red)
		part(Vector3(.41*side,.63,1.889),Vector3(.133,.063,.03),"fff4cd",Vector3.ZERO,white)
		part(Vector3(.59*side,.32,1.824),Vector3(.23,.121,.177),"282733")
		part(Vector3(.59*side,.32,1.91),Vector3(.156,.073,.018),"101620")
	part(Vector3(0,.697,-1.908),Vector3(.751,.237,.025),"172029")
	for i in 4: part(Vector3(0,.61+i*.056,-1.93),Vector3(.69,.014,.019),"91958e")
	part(Vector3(0,.439,-1.916),Vector3(1.36,.095,.021),"272934")
	part(Vector3(0,.459,1.889),Vector3(1.55,.077,.044),"262937")
	part(Vector3(0,.931,1.83),Vector3(1.35,.025,.055),"b9bbb3")
	part(Vector3(0,.83,1.869),Vector3(.135,.055,.03),"d9e4df")
	part(Vector3(0,1.074,1.47),Vector3(.52,.051,.07),"ff3733",Vector3.ZERO,red)
	plate(Vector3(0,.63,1.896),"NN 07 %04d"%(1000+abs(color.hash())%9000))

func rickshaw()->void:
	radius=.35
	wheel(0,-1.04)
	for side in [-1,1]: wheel(side*.795,.69)
	loft([[.29,.685,-1.08,1.19,.21],[.53,.8,-1.31,1.31,.19],[1.1,.826,-1.27,1.32,.18],[1.21,.78,-1.2,1.31,.16]],"14735e")
	loft([[1.93,.88,-1.23,1.34,.21],[2.13,.844,-1.18,1.32,.2],[2.237,.705,-1.04,1.22,.22]],"f4b336")
	loft([[1.18,.8,.97,1.32,.12],[1.98,.835,1.05,1.34,.12]],"e6a32e")
	part(Vector3(0,1.231,-.372),Vector3(.623,.121,.55),"513b36")
	part(Vector3(0,1.33,-.075),Vector3(.62,.3,.097),"513b36")
	part(Vector3(0,1.59,1.333),Vector3(1.29,.503,.067),"2a2b30")
	part(Vector3(0,1.59,1.374),Vector3(1.185,.397,.022),"374c53")
	part(Vector3(0,1.13,1.327),Vector3(1.46,.08,.036),"f7d583")
	for i in 4: part(Vector3(0,.803+i*.063,1.33),Vector3(.83,.026,.038),"153932")
	plate(Vector3(0,.58,1.344),"NN 03 7861")
	part(Vector3(0,.423,1.302),Vector3(1.62,.104,.14),"232531")
	part(Vector3(0,1.55,.85),Vector3(1.42,.55,.135),"553f41")
	part(Vector3(0,1.237,.61),Vector3(1.42,.11,.56),"694943")
	part(Vector3(0,1.35,-.87),Vector3(1.39,.18,.28),"292c37")
	for side in [-1,1]:
		part(Vector3(side*.717,1.592,-1.041),Vector3(.068,.83,.063),"262b32",Vector3(.23,0,0))
		part(Vector3(side*.79,1.61,.89),Vector3(.081,.87,.106),"e9aa35")
		part(Vector3(side*.86,1.58,-1.049),Vector3(.171,.168,.09),"aba99e")
		part(Vector3(side*.793,1.541,.997),Vector3(.087,.75,.153),"2f423e")
		part(Vector3(side*.819,.431,0),Vector3(.116,.098,.756),"aba99e")
		part(Vector3(side*.804,.94,0),Vector3(.066,.085,2.25),"efb636")
		part(Vector3(side*.572,.827,1.33),Vector3(.168,.364,.064),"212838")
		part(Vector3(side*.572,.894,1.368),Vector3(.103,.101,.031),"ffac36")
		part(Vector3(side*.572,.752,1.368),Vector3(.107,.14,.03),"b82941")
		part(Vector3(side*.572,.752,1.386),Vector3(.107,.14,.035),"ff2635",Vector3.ZERO,red)
		part(Vector3(side*.42,.54,1.345),Vector3(.128,.074,.035),"ffefc7",Vector3.ZERO,white)
		part(Vector3(side*.55,.98,-1.283),Vector3(.17,.085,.093),"ff9936")
	for layer in [[.475,-1.274,"303138"],[.388,-1.342,"b9bbb3"],[.319,-1.39,"ffeda2"]]:
		street.part(shell,"tube",Vector3(0,.805,layer[1]),Vector3(layer[0],.078,layer[0]),layer[2],Vector3(PI/2,0,0))

func bus(color:String)->void:
	radius=.395
	loft([[.28,.85,-2.84,2.84,.12],[.56,.93,-2.95,2.95,.12],[1.23,.93,-2.95,2.95,.13]],color)
	loft([[1.226,.925,-2.94,2.94,.13],[2.23,.88,-2.84,2.84,.14]],"293f4d")
	loft([[2.21,.91,-2.88,2.88,.13],[2.36,.843,-2.78,2.78,.13]],"efdbad")
	for side in [-1,1]:
		for z in [-1.91,1.91]: wheel(side*.868,z)
		for j in 7: part(Vector3(side*.91,1.73,(j-3)*.86),Vector3(.05,1.013,.067),color)
		part(Vector3(side*.937,1.08,0),Vector3(.03,.104,5.61),"efdbad")
		part(Vector3(side*.66,.817,-2.95),Vector3(.37,.16,.056),"ffeda2")
		part(Vector3(side*.66,.811,2.951),Vector3(.27,.145,.05),"bb3947")
		part(Vector3(side*.66,.811,2.984),Vector3(.27,.145,.05),"ff3331",Vector3.ZERO,red)
	plate(Vector3(0,.705,2.954),"NN 09 4216")

func scooter()->void:
	plate(Vector3(0,.589,1.196),"NN 1707",.354)
	part(Vector3(0,.794,1.211),Vector3(.301,.127,.03),"ff2d2d",Vector3.ZERO,red)
	for side in [-1,1]:
		part(Vector3(side*.194,.612,-.836),Vector3(.037,.55,.051),"aba99e",Vector3(.14,0,0))
		part(Vector3(side*.206,.526,-.073),Vector3(.138,.049,.754),"303033")
		part(Vector3(.258*side,.815,1.062),Vector3(.112,.086,.084),"ffb435")
		part(Vector3(side*.39,.756,.57),Vector3(.044,.041,.72),"b9bbb3")
		part(Vector3(side*.405,.835,.52),Vector3(.038,.067,.44),"f2cd86")
		part(Vector3(side*.275,.982,.658),Vector3(.042,.062,.845),"b9bbb3")
	street.part(shell,"tube",Vector3(.289,.336,.793),Vector3(.159,.871,.159),"aba99e",Vector3(PI/2,0,0))
	street.part(shell,"tube",Vector3(.289,.336,1.235),Vector3(.123,.084,.123),"1a2431",Vector3(PI/2,0,0))

func _physics_process(dt:float)->void:
	if game.mode!="run" or not is_visible_in_tree(): return
	var current:Vector3=body.global_position
	var delta:=current-previous
	var yaw:float=body.rotation.y
	var turn:=angle_difference(old_yaw,yaw)
	previous=current
	old_yaw=yaw
	var driving:bool=game.riding and ((kind=="bike" and game.motors.selected=="") or (game.motors.selected!="" and game.motors.cars[game.motors.selected].body==body))
	if not driving and current.distance_squared_to(game.player.position)>85.*85.: return
	var forward:Vector3=-body.global_basis.z
	var distance:=delta.dot(forward) if delta.length_squared()<1. else 0.
	var speed:float=game.speed if driving else distance/dt
	var accel:=clampf((speed-velocity)/dt,-12.,9.)
	velocity=speed
	braking=game.driver_brake if driving else accel< -2. and speed>=0
	reversing=driving and speed<-.15
	red.visible=braking
	white.visible=reversing
	if kind=="bike":
		street.roll_wheels(distance,game.steering if driving else 0.)
		return
	var angle:=clampf(atan(2.*turn/distance),-.55,.55) if absf(distance)>.005 else 0.
	steer=game.steering if driving else lerpf(steer,angle,1.-exp(-dt*12))
	spin=wrapf(spin-distance/radius,-PI,PI)
	for axle in axles:
		if axle.position.z<0: axle.rotation.y=steer
		axle.get_child(0).rotation.x=spin
	var lateral:=clampf(speed*turn/dt,-10.,10.)
	var wanted:=Vector2(accel*.004,-lateral*(.011 if kind=="auto" else .006))
	spring+=((wanted-Vector2(shell.rotation.x,shell.rotation.z))*155.-spring*18.)*dt
	shell.rotation.x+=spring.x*dt
	shell.rotation.z+=spring.y*dt
	bounce_v+=(-bounce*175.-bounce_v*14.)*dt
	bounce+=bounce_v*dt
	shell.position.y=bounce+.003*minf(1.,absf(speed)*.25)*sin(spin*2.)
