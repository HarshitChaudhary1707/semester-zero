extends RefCounted

const WEST:=202.0
const EAST:=762.0
const LAKES:=[Vector2(346,-76),Vector2(694,-76)]
const RADII:=Vector2(25,18)
const WATER_Y:=-0.45

static func lake_radius(p:Vector3)->float:
	var radius:=INF
	for lake:Vector2 in LAKES:
		radius=minf(radius,((Vector2(p.x,p.z)-lake)/RADII).length())
	return radius

static func height_at(x:float,z:float)->float:
	var ridge:=maxf(0,1-absf(x-511)/110)
	var side:=smoothstep(7,68,absf(z+19))
	var ridge_height:=ridge*(24+side*(18+8*sin(x*.047+z*.024)))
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
				if absf(z+19)<5: col=Color("#575b59")
				elif absf(z+19)<8: col=Color("#bfb397")
				st.set_color(col)
				st.add_vertex(Vector3(x,h,z))
	st.generate_normals()
	var terrain:=MeshInstance3D.new()
	terrain.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	terrain.material_override=mat
	w.add_child(terrain)
	terrain.create_trimesh_collision()
	for lake:Vector2 in LAKES:
		var water:=MeshInstance3D.new()
		var disc:=CylinderMesh.new()
		disc.top_radius=1
		disc.bottom_radius=1
		disc.height=.06
		water.mesh=disc
		var surface:=StandardMaterial3D.new()
		surface.albedo_color=Color("#478d94")
		surface.roughness=.17
		water.material_override=surface
		w.add_child(water)
		water.position=Vector3(lake.x,WATER_Y,lake.y)
		water.scale=Vector3(RADII.x*1.08,1,RADII.y*1.08)
		w.part(w,"ball",Vector3(lake.x,WATER_Y+.12,lake.y),Vector3(.95,.85,.95),"ef994e")
		w.box(Vector3(lake.x,.55,-51),Vector3(3,.12,3),"916a47")
	# Jheelpur's tiled market awnings face the lake road.
	for x in [254,267,280,293]:
		w.part(w,"box",Vector3(x,2.75,-32.6),Vector3(7,.20,3.6),"ba553a",Vector3(-.16,0,0))
		w.box(Vector3(x,1,-32.7),Vector3(4.8,.9,1),"ac8053")
	# The hill approach carries a line of highland pines off the carriageway.
	for i in 48:
		var x:=408.0+fmod(i*29.7,176)
		var z:=-43.0-fmod(i*17.3,60)
		var y:=height_at(x,z)
		var h:=4.5+fmod(i*2.73,4)
		w.part(w,"tube",Vector3(x,y+.9,z),Vector3(.38,2.6,.38),"655447")
		w.part(w,"cone",Vector3(x,y+h*.57,z),Vector3(h*.63,h,h*.63),"45665a" if i%2 else "385a51")
	# Devgarh's reservoir works and striped intake tower anchor its skyline.
	for x in [660,672]:
		w.part(w,"tube",Vector3(x,3.25,-54),Vector3(7,6.5,7),"889e9c")
		w.part(w,"tube",Vector3(x,6.6,-54),Vector3(7.4,.5,7.4),"496365")
	w.part(w,"tube",Vector3(677,8,-56),Vector3(2,16,2),"ca996e")
	for h in [6,10,14]: w.part(w,"tube",Vector3(677,h,-56),Vector3(2.04,1.2,2.04),"e9ddbc")
	for town in [[277,"JHEELPUR","c98959"],[649,"DEVGARH","8196a6"]]:
		var center:int=town[0]
		w.word(town[1],Vector3(center,4,-29),.028,"fff0c6")
		for i in 5:
			for side in [-1,1]:
				var x:=float(center+(i-2)*13)
				var z:float=-19.0+side*20
				var h:=float(4+(i*7+center)%8)
				var pos:=Vector3(x,h/2,z)
				w.box(pos,Vector3(8,h,8),town[2])
				w.collider_at(pos,Vector3(8,h,8),"building")
				w.box(Vector3(x,h+.2,z),Vector3(9,.4,9),"695951")
				for floor_id in range(1,int(h),3):
					for dx in [-2,2]:
						w.box(Vector3(x+dx,floor_id+.7,z-side*4.05),Vector3(1.4,1.1,.13),"ead79c")
	for x in range(208,755,12):
		w.box(Vector3(x,height_at(x,-19)+.18,-19),Vector3(2.8,.07,.17),"ddc98c")
	# Relay platform has a raised deck that Mira can jump onto.
	w.box(Vector3(511,24.62,-19),Vector3(3.2,1.24,3.2),"8c7863")
	w.collider_at(Vector3(511,24.62,-19),Vector3(3.2,1.24,3.2),"deck")
	w.part(w,"tube",Vector3(511,29,-22),Vector3(.25,10,.25),"58606a")
	w.part(w,"ball",Vector3(511,34,-22),Vector3(.65,.65,.65),"f17e55")
	for z in [-112,16]: w.collider_at(Vector3(482,27,z),Vector3(560,62,1),"wall")
	w.collider_at(Vector3(EAST,5,-48),Vector3(1,14,128),"wall")
	var previous:=12
	for x in [186,203,277,346,511,649,694,748]:
		var id:=grid.get_available_point_id()
		grid.add_point(id,Vector3(x,height_at(x,-19),-19))
		grid.connect_points(previous,id)
		previous=id
		if x in [346,694]:
			var buoy:=grid.get_available_point_id()
			grid.add_point(buoy,Vector3(x,WATER_Y,-76))
			grid.connect_points(id,buoy)
