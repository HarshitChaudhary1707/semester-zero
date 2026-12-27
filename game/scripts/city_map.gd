extends Control

signal mission_pressed(index:int)

const MONO:=preload("res://art/type/Mono.ttf")
const PIN_RADIUS:=15.0
var entries:Array=[]
var selected:=-1
var game:Node
var full:=false
var elapsed:=0.0

func _process(dt:float)->void:
	if full: return # The phone pauses simulation. Selection and resizing request their own redraw.
	elapsed+=dt
	if elapsed>.12:
		elapsed=0
		queue_redraw()

func point(v:Vector3)->Vector2:
	var pad:=Vector2(24,34) if full else Vector2(8,8)
	var across:float=remap(v.x,-13,203,0,.52) if v.x<=203 else remap(v.x,203,765,.52,1)
	return pad+Vector2(across,(v.z+113)/131.)*(size-pad*2)

func road(x:float,z:float,xx:float,zz:float)->void:
	draw_line(point(Vector3(x,0,z)),point(Vector3(xx,0,zz)),Color("#797482"),5 if full else 2.2,true)

func _draw()->void:
	if game==null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#201a27f4"))
	var river_x:=point(Vector3(157,0,0)).x
	draw_rect(Rect2(river_x,0,point(Vector3(179,0,0)).x-river_x,size.y),Color("#366268"))
	for x:float in [0.,48.,96.,144.]: road(x,-106,x,10)
	for z:float in [-91.5,-48.,-19.]: road(0,z,145,z)
	road(145,-48,186,-48)
	road(186,-48,186,-19)
	road(186,-19,748,-19)
	for x in [346,694]:
		var lake:=point(Vector3(x,0,-76))
		var radius:=point(Vector3(x+25,0,-76)).x-lake.x
		draw_set_transform(lake,0,Vector2(1,(point(Vector3(x,0,-58)).y-lake.y)/radius))
		draw_circle(Vector2.ZERO,radius,Color("#468697"))
		draw_set_transform(Vector2.ZERO)
	if full:
		for region in [[277,"Jheelpur"],[511,"Kaal Ridge"],[674,"Devgarh"]]:
			var label_x:=point(Vector3(region[0],0,-19)).x
			draw_string(MONO,Vector2(label_x-40,size.y-8),region[1],HORIZONTAL_ALIGNMENT_CENTER,80,13,Color("#edcf9b"))
	# Show the same block footprints and junctions that the player can navigate.
	for block in [[32.,18.],[72.,30.],[120.,30.]]:
		for row in [[-103.,8.],[-70.,25.],[-33.5,12.],[-3.,16.]]:
			var lo:=point(Vector3(block[0]-block[1]*.5,0,row[0]-row[1]*.5))
			var hi:=point(Vector3(block[0]+block[1]*.5,0,row[0]+row[1]*.5))
			draw_rect(Rect2(lo,hi-lo),Color("#514452"))
	if not game.on_basanti():
		var bike:=point(game.street.scooter.position)
		draw_rect(Rect2(bike-Vector2(3,3),Vector2(6,6)),Color("#4fd0c5"))
	var p:Vector3=game.player.position
	if game.has_target():
		var dest:Vector3=game.objective()
		var a:=point(dest)
		draw_circle(a,4 if full else 3.5,Color("#f5bb48"))
		if full:
			draw_arc(a,9,0,TAU,32,Color("#f5bb48"),2.5,true)
		if full and game.city_mode:
			var graph:AStar3D=game.street.districts.grid
			var nodes:=graph.get_point_path(graph.get_closest_point(p),graph.get_closest_point(dest))
			var prev:=point(p)
			for node in nodes:
				draw_line(prev,point(node),Color("#b19455"),1.5)
				prev=point(node)
			draw_line(prev,a,Color("#b19455"),1.5)
	for npc in game.life.officers: draw_circle(point(npc.position),3.5 if full else 2.6,Color("#80b6f3"))
	if game.pursuit.running:
		for i in 2:
			var at:=point(game.pursuit.units[i].body.position)
			draw_rect(Rect2(at-Vector2(3.5,3.5),Vector2(7,7)),Color("#6bbffa") if i==0 else Color("#e86777"))
	if game.showdown.active() and game.showdown.motu.visible:
		var at:=point(game.showdown.motu.position)
		draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),Color("#ec7183"))
	if game.city.crew_after:
		for npc in game.life.rivals: draw_circle(point(npc.position),3.5,Color("#ef7c98"))
	var clinic:=point(Vector3(48,0,-21))
	draw_line(clinic-Vector2(3.5,0),clinic+Vector2(3.5,0),Color("#90c69f"),2)
	draw_line(clinic-Vector2(0,3.5),clinic+Vector2(0,3.5),Color("#90c69f"),2)
	var pos:=point(p)
	var dir:=Vector2(-sin(game.player.rotation.y),-cos(game.player.rotation.y))
	var side:=dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([pos+dir*7,pos-dir*4+side*4,pos-dir*4-side*4]),Color("#fff2d8"))
	if full:
		for district in [[80,"NOVA NAGAR"]]:
			var x:=point(Vector3(district[0],0,0)).x
			draw_string(MONO,Vector2(x-51,20),district[1],HORIZONTAL_ALIGNMENT_CENTER,102,13,Color("#d2bda9"))
		draw_pins()

static func status_color(status:String)->Color:
	match status:
		"Active","Next": return Color("#f6bb48")
		"Completed": return Color("#8bd1b2")
		"Locked": return Color("#b3a7b4")
		_: return Color("#f2dec5")

# Keep the map coordinate exact. Offset badges around nearby or shared starts.
func pin_centers()->PackedVector2Array:
	var centers:=PackedVector2Array()
	var directions:=[Vector2(1,-1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1),Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]
	for item:Dictionary in entries:
		var anchor:=point(item.start)
		var chosen:=anchor
		var placed:=false
		for radius:float in [27.,49.,72.,96.]:
			for direction:Vector2 in directions:
				var candidate:=anchor+direction.normalized()*radius
				if not Rect2(Vector2(17,38),size-Vector2(34,56)).has_point(candidate): continue
				var free:=true
				for other in centers:
					if candidate.distance_squared_to(other)<40.*40.:
						free=false
						break
				if free:
					chosen=candidate
					placed=true
					break
			if placed: break
		centers.append(chosen)
	return centers

func draw_pins()->void:
	var centers:=pin_centers()
	for i in entries.size():
		var anchor:=point(entries[i].start)
		var tint:=status_color(entries[i].status)
		draw_line(anchor,centers[i],tint,1.6,true)
		draw_circle(anchor,2.8,tint,true,-1,true)
	for i in centers.size():
		var tint:=status_color(entries[i].status)
		var center:=centers[i]
		draw_circle(center,PIN_RADIUS,Color("#241c27"),true,-1,true)
		draw_arc(center,PIN_RADIUS-1,0,TAU,32,tint,2,true)
		if i==selected:
			draw_circle(center,PIN_RADIUS-2,Color("#f6bb48"),true,-1,true)
			tint=Color("#281e24")
		draw_string(MONO,center+Vector2(-15,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,30,18,tint)

func _gui_input(event:InputEvent)->void:
	if not full: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pick_pin(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		pick_pin(event.position)

func pick_pin(at:Vector2)->void:
	var centers:=pin_centers()
	var closest:=-1
	var limit:=22.*22.
	for i in centers.size():
		var distance:=centers[i].distance_squared_to(at)
		if distance<=limit:
			closest=i
			limit=distance
	if closest>=0:
		accept_event()
		mission_pressed.emit(closest)
