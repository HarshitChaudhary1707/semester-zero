extends RefCounted

const WEST:=202.0
const EAST:=762.0
const LAKES:=[Vector2(346,-76),Vector2(694,-76)]
const Streets=preload("res://scripts/regional_streets.gd")
const WATER_Y:=-0.45

static func shoreline(lake:Vector2,angle:float)->Vector2:
	var d:=Vector2.from_angle(angle)
	if lake.x<500:
		return lake+d*Vector2(24,22)*(1+.12*cos(3*angle)+.08*sin(2*angle))
	var edge:float=pow(pow(absf(d.x),4)+pow(absf(d.y),4),-.25)
	return lake+d*Vector2(33,19)*edge

static func lake_radius(p:Vector3)->float:
	var lake:Vector2=LAKES[0] if p.x<500 else LAKES[1]
	var scale:=Vector2(24,22) if p.x<500 else Vector2(33,19)
	var d:=(Vector2(p.x,p.z)-lake)/scale
	return d.length()/((shoreline(lake,d.angle())-lake)/scale).length()

static func road_z(x:float)->float:
	var t:=clampf((x-402)/192,0,1)
	return -19+5.6*sin(TAU*t)*sin(PI*t)

static func height_at(x:float,z:float)->float:
	var ridge:=smoothstep(402,506,x)*(1-smoothstep(518,594,x))
	var side:=smoothstep(15,68,absf(z+19))
	var fissures:float=pow(1.0-absf(sin(x*.28+z*.21+sin(z*.13))),4.0)
	var ridge_height:=ridge*(24+side*(18+8*sin(x*.047+z*.024)-3.0*fissures))
	return ridge_height-3.5*(1-smoothstep(.61,1.12,lake_radius(Vector3(x,0,z))))

static func swimming(p:Vector3)->bool:
	return p.x>WEST and lake_radius(p)<.96 and height_at(p.x,p.z)<-1 and p.y<WATER_Y+.25

static func build(w:Node3D,grid:AStar3D)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 140:
		for iz in 32:
			for offset:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var x:=WEST+(ix+offset.x)*4
				var z:=-112+(iz+offset.y)*4
				var h:=height_at(x,z)
				var col:=Color("#9ca777").lerp(Color("#807966"),smoothstep(6,32,h))
				if h>33: col=col.lerp(Color("#d3d1c0"),smoothstep(33,45,h))
				if lake_radius(Vector3(x,0,z))<1.24: col=Color("#c8b788")
				if (absf(x-346)<5 or absf(x-694)<5 or absf(x-315)<5 or absf(x-728)<5) and z<=-19 and z>=-52: col=Color("#817c6b")
				if absf(z-road_z(x))<8: col=Color("#ab997a")
				st.set_color(col)
				st.add_vertex(Vector3(x,h,z))
	st.generate_normals()
	var terrain:=MeshInstance3D.new()
	terrain.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.uv1_triplanar=true
	mat.uv1_scale=Vector3.ONE*.22
	mat.normal_enabled=true
	mat.normal_texture=w.visuals.rock_normal
	mat.normal_scale=.45
	mat.roughness_texture=w.visuals.rock_roughness
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	terrain.material_override=mat
	w.add_child(terrain)
	terrain.create_trimesh_collision()
	for lake:Vector2 in LAKES:
		var water:=MeshInstance3D.new()
		var disc:=PlaneMesh.new()
		disc.size=Vector2(66,58) if lake.x<500 else Vector2(76,46)
		disc.subdivide_width=44
		disc.subdivide_depth=32
		water.mesh=disc
		var surface:=ShaderMaterial.new()
		surface.shader=Shader.new()
		surface.shader.code="""
shader_type spatial;
varying vec2 lake_pos;
void vertex(){
	lake_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += 0.035*sin(lake_pos.x*1.4 + TIME*1.9) + 0.02*cos(lake_pos.y*2.5-TIME);
}
void fragment(){
	float wave=sin(lake_pos.x*.48+TIME*.8)+sin(lake_pos.y*.64-TIME*.93);
	float ripple=sin(lake_pos.y*4.1+wave*2.5+sin(lake_pos.x*.8)+TIME*1.7)*.26+wave*.25;
	ripple+=.34*smoothstep(.85,1.,sin(lake_pos.y*8.2+wave*4.2+TIME*2.4))*smoothstep(.4,1.1,wave);
	ALBEDO=mix(vec3(.025,.16,.19),vec3(.095,.32,.32),.5+.5*ripple);
	ROUGHNESS=.21;
}
"""
		water.material_override=surface
		w.add_child(water)
		water.position=Vector3(lake.x,WATER_Y,lake.y)
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.part(w,"ball",Vector3(lake.x,WATER_Y+.12,lake.y),Vector3(.95,.85,.95),"ef994e")
	Streets.build(w)
	# The hill approach carries a line of highland pines off the carriageway.
	for i in 48:
		var x:=408.0+fmod(i*29.7,176)
		var z:=-43.0-fmod(i*17.3,60)
		var y:=height_at(x,z)
		var h:=4.5+fmod(i*2.73,4)
		var tree:Node3D=w.visuals.create_tree(w,Vector3(x,y-.25,z),351+i,h)
		for mesh in tree.get_children(): mesh.visibility_range_end=105
	for i in 14:
		var x:=425.0+i*12
		var z:=-36.0-fmod(i*17.3,51)
		var rock:MeshInstance3D=w.visuals.create_rock_outcrop(w,Vector3(x,height_at(x,z)-.2,z),Vector2(11,9),610+i)
		rock.rotation.z=atan((height_at(x+2,z)-height_at(x-2,z))/4)
		rock.rotation.x=-atan((height_at(x,z+2)-height_at(x,z-2))/4)
		rock.visibility_range_end=120
	for i in 21:
		var x:=353.0+fmod(i*17.3,44)
		var z:=-58.0-fmod(i*11.7,48)
		if lake_radius(Vector3(x,0,z))>1.15:
			w.visuals.create_tree(w,Vector3(x,0,z),642+i,5+fmod(i*3.25,4))
	for x in [315,728]:
		for dx in [-5,5]:
			var crate:=Vector3(x+dx,.85,-36)
			w.box(crate,Vector3(3,1.7,2),"866142")
			w.collider_at(crate,Vector3(3,1.7,2),"cover")
			for h in [.23,1.45]: w.box(crate+Vector3(0,h-.85,0),Vector3(3.1,.14,2.1),"433a35")
		for dx in [-3,3]:
			w.part(w,"cone",Vector3(x+dx,.45,-42),Vector3(.55,.9,.55),"d17037")
		w.word("CHECKPOINT",Vector3(x,3.5,-48),.014,"f6dc99")
	# Devgarh's reservoir works and striped intake tower anchor its skyline.
	for x in [660,672]:
		w.part(w,"tube",Vector3(x,3.25,-54),Vector3(7,6.5,7),"889e9c")
		w.part(w,"tube",Vector3(x,6.6,-54),Vector3(7.4,.5,7.4),"496365")
	w.part(w,"tube",Vector3(677,8,-56),Vector3(2,16,2),"ca996e")
	for h in [6,10,14]: w.part(w,"tube",Vector3(677,h,-56),Vector3(2.04,1.2,2.04),"e9ddbc")
	for x in [660,672]: w.collider_at(Vector3(x,3.25,-54),Vector3(6.6,6.5,6.6),"tank")
	highway(w)
	pass_details(w)
	w.box(Vector3(511,.025+24,-28),Vector3(12,.06,7),"59595a")
	# Relay platform has a raised deck that Mira can jump onto.
	w.box(Vector3(511,24.62,-28),Vector3(3.2,1.24,3.2),"8c7863")
	w.collider_at(Vector3(511,24.62,-28),Vector3(3.2,1.24,3.2),"deck")
	w.part(w,"tube",Vector3(511,29,-31),Vector3(.25,10,.25),"58606a")
	w.part(w,"ball",Vector3(511,34,-31),Vector3(.65,.65,.65),"f17e55")
	for z in [-112,16]: w.collider_at(Vector3(482,27,z),Vector3(560,62,1),"wall")
	w.collider_at(Vector3(EAST,5,-48),Vector3(1,14,128),"wall")
	var previous:=12
	for x in [184,203,250,277,315,346,402,426,450,474,498,511,534,558,582,600,649,694,728,748]:
		var id:=grid.get_available_point_id()
		grid.add_point(id,Vector3(x,height_at(x,-19),road_z(x)))
		grid.connect_points(previous,id)
		previous=id
		if x in [315,728]:
			var post:=grid.get_available_point_id()
			grid.add_point(post,Vector3(x,0,-42))
			grid.connect_points(id,post)
		if x in [346,694]:
			var buoy:=grid.get_available_point_id()
			grid.add_point(buoy,Vector3(x,WATER_Y,-76))
			grid.connect_points(id,buoy)
	# Connect side roads to the existing highway junctions.
	for lane in Streets.LANES:
		var ends:Array[int]=[]
		for offset in [0,2]:
			var point:=Vector3(lane[offset],0,lane[offset+1])
			var id:=grid.get_closest_point(point)
			if grid.get_point_position(id).distance_to(point)>1:
				id=grid.get_available_point_id()
				grid.add_point(id,point)
			ends.append(id)
		if not grid.are_points_connected(ends[0],ends[1]): grid.connect_points(ends[0],ends[1])

# Sample the collision mesh's four-metre spans, including the paint on steep grades.
static func lane_point(x:float,offset:float,lift:float)->Vector3:
	var a:=WEST+floorf((x-WEST)/4)*4
	var h:=lerpf(height_at(a,-19),height_at(a+4,-19),(x-a)/4)
	return Vector3(x,h+lift,road_z(x)+offset)

static func highway(w:Node3D)->void:
	# The narrow quay fits between the bridge railing and the stage.
	w.box(Vector3(183.5,.008,-44),Vector3(7.2,.04,17.5),"59595a")
	w.box(Vector3(185,.006,-27.25),Vector3(10,.024,16.5),"59595a")
	w.box(Vector3(187,.01,-19),Vector3(14,.022,12),"59595a")
	for z in [-43,-37,-31]:
		w.box(Vector3(184,.055,z),Vector3(.16,.02,2.5),"ebcc86")
	for i in 9:
		var a:=i*PI/16
		w.part(w,"box",Vector3(191-7*cos(a),.06,-26+7*sin(a)),Vector3(.13,.016,.92),"eddbad",Vector3(0,a,0))
	for z in range(-39,-25,2):
		w.box(Vector3(191,.24,z),Vector3(.48,.48,2),"dbb04d" if z%4==1 else "394143")
	for z in [-30,-9]:
		w.tree(196,z)
		w.tree(201,z)
	for sign_data in [[201,"JHEELPUR   /   EAST","FERRY FM   /   BRIDGE"],[398,"KAAL PASS   /   24 M","JHEELPUR"],[595,"DEVGARH   /   WORKS","KAAL PASS"]]:
		var x:float=sign_data[0]
		for side in [-1,1]:
			w.box(Vector3(x,3,-19+side*6.35),Vector3(.38,6,.38),"364749")
			w.collider_at(Vector3(x,3,-19+side*6.35),Vector3(.5,6,.5),"post")
			for i in 4: w.box(Vector3(x,.25+i*.5,-19+side*6.35),Vector3(.56,.5,.56),"dfb555" if i%2 else "363d3a")
		w.box(Vector3(x,5.8,-19),Vector3(.48,.42,13.3),"394b49")
		for side in [-1,1]:
			w.districts.sign_face(sign_data[1 if side<0 else 2],Vector3(x+side*.32,5.72,-19),9,"245650",side*PI/2)
	# Continuous asphalt and paint share identical vertices along the grade.
	for stripe in [[0.,12.,.034,"59595a"],[-5.55,.13,.049,"efe0bd"],[5.55,.13,.049,"efe0bd"],[0.,.16,.052,"edc36d"]]:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for x in range(194,760,2):
			if stripe[1]<1:
				if stripe[0]==0 and (x-194)%6!=0: continue
				if stripe[0]<0:
					var junction:=absi(x-510)<7
					for lane in Streets.LANES:
						if lane[0]==lane[2] and -19 in [lane[1],lane[3]] and abs(x+1-lane[0])<=4: junction=true
					if junction: continue
			for corner in [0,1,2,1,3,2]:
				st.add_vertex(lane_point(x+2*(corner%2),stripe[0]+stripe[1]*(-.5 if corner<2 else .5),stripe[2]))
		st.generate_normals()
		var mesh:=MeshInstance3D.new()
		mesh.mesh=st.commit()
		mesh.material_override=w.shade(stripe[3])
		w.add_child(mesh)
	for x in range(402,594,4):
		for side in [-1,1]:
			if side<0 and x>=502 and x<518: continue
			var p:=lane_point(x,side*6.6,.85)
			var q:=lane_point(x+4,side*6.6,.85)
			var d:=q-p
			w.box(p-Vector3.UP*.38,Vector3(.17,1.1,.17),"505858")
			var rotation:=Vector3(0,-atan2(d.z,d.x),atan2(d.y,Vector2(d.x,d.z).length()))
			w.part(w,"box",(p+q)*.5,Vector3(d.length()+.06,.27,.14),"c7c6b7",rotation)
			var rail:=StaticBody3D.new()
			w.add_child(rail)
			rail.position=(p+q)*.5-Vector3.UP*.39
			rail.rotation=rotation
			w.collider(rail,Vector3.ZERO,Vector3(d.length()+.06,1.04,.18))
			w.box(p+Vector3.UP*.2,Vector3(.19,.19,.19),"efac40")
			if (x-402)%24==0 and (x<426 or x>462):
				var foot:=lane_point(x,side*7.2,0)
				w.part(w,"tube",foot+Vector3.UP*3,Vector3(.16,6,.16),"414e50")
				w.box(foot+Vector3(0,6,-side),Vector3(.16,.15,2.2),"414e50")
				w.box(foot+Vector3(0,5.9,-side*2),Vector3(.6,.14,.88),"ffe5af")
	for i in 29:
		var x:=406.+i*6.45
		var z:=road_z(x)+10.5+fmod(i*3.7,10)
		w.visuals.create_tree(w,Vector3(x,height_at(x,z)-.4,z),900+i,5+fmod(i*2.1,5))

static func pass_details(w:Node3D)->void:
	# Open-sided rockfall shelter on the west ascent.
	for x in range(426,459,4):
		var a:=lane_point(x,0,0)
		var b:=lane_point(x+4,0,0)
		var grade:=atan2(b.y-a.y,4)
		for side in [-1,1]:
			var post:=a+Vector3(0,2.85,side*7.3)
			w.box(post,Vector3(.66,6.4,.7),"766f60")
			w.box(post+Vector3.UP*2.3,Vector3(.85,.7,1.4),"b4a483")
		w.box(a+Vector3.UP*5.75,Vector3(.7,.48,15.8),"6c635b")
		w.part(w,"box",(a+b)*.5+Vector3.UP*6.15,Vector3(a.distance_to(b)+.09,.45,16.2),"948a76",Vector3(0,0,grade))
		w.box(a+Vector3.UP*5.46,Vector3(.28,.11,2.8),"ffe6ac")
		w.part(w,"box",(a+b)*.5+Vector3(0,2.65,-7.8),Vector3(a.distance_to(b)+.1,6.9,.46),"8c806b",Vector3(0,0,grade))
	for i in 15:
		var x:=413+i*5.5
		var z:=road_z(x)-13.4-fmod(i*3.8,4)
		var shelf:MeshInstance3D=w.visuals.create_rock_outcrop(w,Vector3(x,height_at(x,z)-1,z),Vector2(12,11),481+i)
		shelf.scale.y=3.2+sin(i*.75)
		shelf.rotation.z=atan2(height_at(x+2,z)-height_at(x-2,z),4)
		shelf.visibility_range_end=145
	# Radio equipment and the numbered maintenance bay.
	w.box(Vector3(511,26,-29),Vector3(1.6,1.55,.8),"425358")
	for i in 5:
		w.box(Vector3(511,26.1+i*.1,-28.58),Vector3(1.2,.035,.05),"172c36")
	for i in 5:
		w.box(Vector3(511,27+i*1.35,-31),Vector3(2.1-i*.28,.11,.13),"464949")
	for side in [-1,1]:
		w.part(w,"box",Vector3(511+side*.63,29,-31),Vector3(.12,10,.12),"b65439",Vector3(0,0,side*.125))
		w.box(Vector3(511+side*5,24.09,-28),Vector3(.14,.02,6),"ead2a0")
	w.districts.sign_face("RELAY 04",Vector3(515,26.1,-31),4,"315150")
	w.box(Vector3(515,25,-31),Vector3(.13,2,.13),"454e4e")
	w.districts.sign_face("JHEELPUR  RIGHT",Vector3(187.1,2.85,-44),6.1,"325855",-PI/2)
	w.box(Vector3(187.1,1.3,-44),Vector3(.18,2.6,.18),"475859")
