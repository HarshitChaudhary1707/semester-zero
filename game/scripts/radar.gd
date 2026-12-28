extends Control

const Region=preload("res://scripts/outer_region.gd")
const FONT=preload("res://art/type/Mono.ttf")
const INK:=Color("0b1a23")
const PATH:=Color("ffbd50")
const R:=87.
var game:Node
var rim:=PackedVector2Array()
var elapsed:=0.

func _ready()->void:
	for i in 64: rim.append(Vector2.from_angle(i*TAU/64)*R)

func _process(dt:float)->void:
	elapsed+=dt
	if elapsed>=.033:
		queue_redraw()
		elapsed=0

func heading()->float:
	if not game.radio.rotate_map: return 0
	var forward:Vector3=-game.camera.global_basis.z
	return atan2(-forward.x,-forward.z)

func project(v:Vector3)->Vector2:
	var d:Vector3=v-game.player.position
	return size*.5+Vector2(d.x,d.z).rotated(heading())*zoom()

func zoom()->float:
	return lerpf(2.15,1.12,clampf(absf(game.speed)/16,0,1))

# Clip to the disc rather than drawing distant streets across the HUD.
func segment(a:Vector2,b:Vector2,tint:Color,width:float)->void:
	var dir:=a.direction_to(b)
	if dir==Vector2.ZERO: return
	var offset:=size*.5-a
	var mid:=offset.dot(dir)
	var square:=R*R-pow(offset.cross(dir),2)
	if square<=0: return
	var length:=sqrt(square)
	var start:=maxf(0,mid-length)
	var end:=minf(a.distance_to(b),mid+length)
	if end>start: draw_line(a+dir*start,a+dir*end,tint,width,true)

func road(x:float,z:float,xx:float,zz:float)->void:
	segment(project(Vector3(x,0,z)),project(Vector3(xx,0,zz)),Color("829799"),8*zoom())

func fill_area(poly:PackedVector2Array,tint:=Color("236689"))->void:
	for part in Geometry2D.intersect_polygons(poly,rim):
		# Tangency at the compass rim can leave a zero-area sliver.
		var screen:=Transform2D(0,size*.5)*part
		if screen.size()<3 or Geometry2D.triangulate_polygon(screen).is_empty(): continue
		draw_colored_polygon(screen,tint)

func footprint(x:float,z:float,w:float,h:float)->void:
	var center:=project(Vector3(x,0,z))-size*.5
	if center.length()>R+maxf(w,h)*zoom(): return
	var poly:=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2.ONE,Vector2(-1,1)]:
		poly.append(center+(v*Vector2(w,h)*.5*zoom()).rotated(heading()))
	fill_area(poly,Color("41565b"))

func dot(pos:Vector3,tint:Color,r:=4.)->void:
	var p:=project(pos)
	if p.distance_to(size*.5)>R-6: return
	draw_circle(p,r+1.6,INK)
	draw_circle(p,r,tint)

func _draw()->void:
	if not game: return
	var c:=size*.5
	var origin:Vector3=game.player.position
	draw_circle(c,100,INK,true,-1,true)
	draw_circle(c,R,Color("263c42"))
	if absf(origin.x-168)<100:
		var river:=PackedVector2Array()
		for pt in [Vector3(157,0,-115),Vector3(179,0,-115),Vector3(179,0,20),Vector3(157,0,20)]: river.append(project(pt)-c)
		fill_area(river)
	for lake:Vector2 in Region.LAKES:
		if absf(origin.x-lake.x)>125: continue
		var shore:=PackedVector2Array()
		for i in 40:
			var p:=Region.shoreline(lake,i*TAU/40)
			shore.append(project(Vector3(p.x,0,p.y))-c)
		fill_area(shore)
	for block in Region.Streets.BLOCKS:
		footprint(block[0],block[1],block[2],block[3])
	if origin.x<230:
		for block in [[32,18],[72,30],[120,30]]:
			for row in [[-103,8],[-70,25],[-33.5,12],[-3,16]]:
				footprint(block[0],row[0],block[1],row[1])
	for x in [0,48,96,144]: road(x,-106,x,10)
	for z in [-91.5,-48,-19]: road(0,z,144,z)
	road(144,-48,184,-48)
	road(184,-48,184,-19)
	road(184,-19,402,-19)
	for x in range(402,594,8): road(x,Region.road_z(x),x+8,Region.road_z(x+8))
	road(594,-19,760,-19)
	road(511,Region.road_z(511),511,-28)
	for lane in Region.Streets.LANES: road(lane[0],lane[1],lane[2],lane[3])
	if game.has_target():
		var dest:Vector3=game.objective()
		var prev:=c
		if game.city_mode:
			var graph:AStar3D=game.street.districts.grid
			var path:=graph.get_point_path(graph.get_closest_point(origin),graph.get_closest_point(dest))
			for i in range(path.size()):
				if i==0 and path.size()>1 and (origin-path[0]).dot(path[1]-origin)>0: continue
				segment(prev,project(path[i]),PATH,3)
				prev=project(path[i])
		segment(prev,project(dest),PATH,3)
		var pin:=c+(project(dest)-c).limit_length(R-9)
		draw_circle(pin,7,INK)
		draw_circle(pin,5,PATH)
	if not game.on_basanti(): dot(game.street.scooter.position,Color("50e5c8"))
	if game.city_mode and game.city.active<0 and game.waypoint<0:
		var pins:=PackedVector2Array()
		for site in game.job_sites:
			if not site.visible: continue
			var at:=project(site.position)
			if at.distance_to(c)>R-11 or at.distance_to(c)<14: continue
			var crowded:=false
			for previous in pins:
				if previous.distance_squared_to(at)<18*18: crowded=true
			if crowded: continue
			pins.append(at)
			draw_circle(at,9,INK,true,-1,true)
			if site.available.size()>1:
				for x in [-3,3]: draw_circle(at+Vector2(x,0),2.1,site.tint,true,-1,true)
			else:
				draw_texture_rect(site.icon,Rect2(at-Vector2(7,7),Vector2(14,14)),false,site.tint)
	if game.combat.backup.visible: dot(game.combat.backup.position,Color("ff635d"),6)
	for guard in game.combat.guards:
		if guard.hp>0: dot(guard.body.position,Color("ff635d"))
	if game.city.crew_after:
		for npc in game.life.rivals: dot(npc.position,Color("ff635d"))
	if game.pursuit.running:
		dot(game.pursuit.units[1].body.position,Color("ff635d"),5)
	if game.showdown.active() and game.showdown.motu.visible: dot(game.showdown.motu.position,Color("ff635d"))
	var clinic:=project(Vector3(48,0,-21))
	if clinic.distance_to(c)<R-9:
		draw_circle(clinic,8,INK)
		draw_string(FONT,clinic+Vector2(-5,5),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("94ffca"))
	draw_arc(c,R,0,TAU,96,INK,5,true)
	draw_arc(c,99,0,TAU,96,Color("99c9bd"),1.8,true)
	for i in 24:
		var dir:=Vector2.UP.rotated(heading()+i*TAU/24)
		if i%6==0:
			draw_string(FONT,c+dir*92+Vector2(-8,5),["N","E","S","W"][i/6],HORIZONTAL_ALIGNMENT_CENTER,16,14,PATH if i==0 else Color.WHITE)
		else: draw_line(c+dir*90,c+dir*95,Color("789292"),1.5,true)
	var f:=Vector2.UP.rotated(heading()-game.player.rotation.y)
	var s:=f.orthogonal()
	draw_circle(c,12,INK)
	draw_colored_polygon(PackedVector2Array([c+f*11,c-f*8+s*8,c-f*4,c-f*8-s*8]),Color.WHITE)
