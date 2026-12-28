extends Node3D

const Actor=preload("res://scripts/city_actor.gd")
var actors:Array=[]
var officers:Array=[]
var responders:Array=[]
var rivals:Array=[]
var sense_clock:=0.0
var lost_crew:=0.0
var tag_delay:=0.0
var tracked:=false
var traffic:Array=[]
var game:Node
var last_seen:=Vector3.ZERO

func spawn(kind:String,points:PackedVector3Array,color:String):
	var npc:=Actor.new()
	add_child(npc)
	npc.configure(game.street,kind,points,color)
	actors.append(npc)
	if kind=="officer": officers.append(npc)
	if kind=="rival": rivals.append(npc)
	return npc

func setup(owner_game:Node)->void:
	game=owner_game
	for i in 4:
		var x:float=8.95 if i%2==0 else -9.05
		var z:float=-12-i*23
		spawn("civilian",PackedVector3Array([Vector3(x,.12,z),Vector3(x,.12,z-10)]),["a36264","376d70","af7c52","806177"][i])
	for i in 4:
		var x:float=[42.65,90.35,137.1,149.4][i]
		spawn("civilian",PackedVector3Array([Vector3(x,0,-60+i*10),Vector3(x,0,-88),Vector3(x,0,-19)]),["ba6953","476e83","877b52","8d6380"][i])
	spawn("officer",PackedVector3Array([Vector3(54,0,-19),Vector3(48,0,-48),Vector3(96,0,-48),Vector3(96,0,-19)]),"d8d6c7")
	spawn("officer",PackedVector3Array([Vector3(144,0,-48),Vector3(144,0,-91.5),Vector3(96,0,-91.5),Vector3(96,0,-48)]),"81917b")
	spawn("officer",PackedVector3Array([Vector3(8,0,-95),Vector3(8,0,-81)]),"959882")
	spawn("officer",PackedVector3Array([Vector3(146,0,-100),Vector3(138,0,-92)]),"c0bdad")
	spawn("officer",PackedVector3Array([Vector3(184,0,-30),Vector3(183,0,-62)]),"969a8a")
	for i in 2: spawn("rival",PackedVector3Array([Vector3(102+i*1.35,0,-35),Vector3(102+i*1.35,0,-26)]),"8c427d")
	add_vehicle([Vector3(50,0,-88),Vector3(141,0,-88),Vector3(141,0,-51),Vector3(50,0,-51)],"a86b4f",false)
	add_vehicle([Vector3(94,0,-22),Vector3(51,0,-22),Vector3(51,0,-45),Vector3(94,0,-45)],"5a8481",true)
	add_vehicle([Vector3(98,0,-88),Vector3(98,0,-21),Vector3(141,0,-21),Vector3(141,0,-88)],"c3a055",false)
	add_vehicle([Vector3(251,0,-47),Vector3(251,0,-75),Vector3(314,0,-75),Vector3(314,0,-47)],"b68442",false)
	add_vehicle([Vector3(601,0,-21),Vector3(601,0,-67),Vector3(648,0,-67),Vector3(648,0,-21)],"607c87",true)
	for walk in [[257,-24,302,-24],[256,-43,301,-43],[256,-70,303,-70],[606,-25,638,-25],[603,-74,641,-74],[703,-12,730,-12]]:
		spawn("civilian",PackedVector3Array([Vector3(walk[0],0,walk[1]),Vector3(walk[2],0,walk[3])]),"a45d49" if walk[0]<400 else "467274")
	for i in game.street.cars.size():
		var auto:AnimatableBody3D=game.street.cars[i]
		var x:=3.4 if i==0 else -2.8
		var other_x:=-2.8 if i==0 else 3.4
		var end_z:=8.0 if i==0 else -104.0
		var start_z:=-104.0 if i==0 else 8.0
		auto.position=Vector3(x,0,-71 if i==0 else -75)
		auto.rotation.y=PI if i==0 else 0.0
		auto.collision_mask=7
		traffic.append({"body":auto,"path":[Vector3(x,0,end_z),Vector3(other_x,0,end_z),Vector3(other_x,0,start_z),Vector3(x,0,start_z)],"index":0,"speed":3.7})

func add_vehicle(points:Array,color:String,bus:bool)->void:
	var car:=make_car(color,bus)
	car.position=points[0]
	traffic.append({"body":car,"path":points,"index":1,"speed":0.0})

func make_car(color:String,bus:bool)->AnimatableBody3D:
	var car:=AnimatableBody3D.new()
	car.sync_to_physics=false
	car.add_to_group("traffic")
	add_child(car)
	car.collision_mask=7
	var length:=5.9 if bus else 3.75
	game.street.collider(car,Vector3(0,1.22 if bus else .89,0),Vector3(1.8,2.16 if bus else 1.4,length))
	game.street.Rig.new().setup(game.street,car,"bus" if bus else "sedan",color)
	return car

func traffic_tick(dt:float)->void:
	for route in traffic:
		var body:AnimatableBody3D=route.body
		if body.get_meta("parked",false): continue
		var dest:Vector3=route.path[route.index]
		var dir:Vector3=(dest-body.position).normalized()
		var blocked:=false
		for animal in game.street.cows:
			var gap:Vector3=animal.position-body.position
			if gap.dot(dir)>0 and gap.dot(dir)<6.5 and absf(gap.dot(Vector3.UP.cross(dir)))<2.8: blocked=true
		for npc in actors:
			var gap:Vector3=npc.position-body.position
			if gap.dot(dir)>0 and gap.dot(dir)<6 and absf(gap.dot(Vector3.UP.cross(dir)))<1.3: blocked=true
		for other in traffic:
			if other.body==body: continue
			var offset:Vector3=other.body.position-body.position
			if offset.dot(dir)>0 and offset.dot(dir)<5.4 and absf(offset.dot(Vector3.UP.cross(dir)))<1.55: blocked=true
		var player_gap:Vector3=game.player.position-body.position
		if player_gap.dot(dir)>0 and player_gap.dot(dir)<5.5 and absf(player_gap.dot(Vector3.UP.cross(dir)))<1.4: blocked=true
		route.speed=move_toward(route.speed,0.0 if blocked else 5.6,dt*(8 if blocked else 2.1))
		var movement:=dir*minf(route.speed*dt,body.position.distance_to(dest))
		if game.pursuit.running:
			var unit:Node3D=game.pursuit.units[0].body
			var behind:=body.position-unit.position
			if behind.dot(dir)>0 and behind.dot(dir)<12 and absf(behind.dot(Vector3.UP.cross(dir)))<1.55:
				movement+=Vector3.UP.cross(dir)*dt*1.5
				route.speed=move_toward(route.speed,2,dt*4)
		if body.move_and_collide(movement): route.speed=0.0
		body.rotation.y=lerp_angle(body.rotation.y,atan2(-dir.x,-dir.z),dt*5)
		if body.position.distance_to(dest)<.22: route.index=(route.index+1)%route.path.size()

func honk(source:Vector3)->void:
	for animal in game.street.cows:
		if animal.position.distance_squared_to(source)<144 and absf(animal.position.x)<6:
			animal.direction=1. if animal.position.x>=0 else -1.
			animal.wait=0
	for npc in actors:
		if npc.position.distance_squared_to(source)<150 and npc.clear_to(source): npc.notice(source)

func observe_traffic()->void:
	for npc in actors:
		if npc.role!="civilian" or npc.position.distance_squared_to(game.player.position)>2304: continue
		if game.riding: npc.anticipate(game.player.position,game.horizontal)
		for route in traffic:
			var body:AnimatableBody3D=route.body
			if not body.get_meta("parked",false) and npc.position.distance_squared_to(body.position)<225:
				npc.anticipate(body.position,-body.transform.basis.z*float(route.speed))
		if game.showdown.active():
			for i in 2:
				var driver:AnimatableBody3D=game.showdown.chotu if i==0 else game.showdown.motu
				if driver.visible and npc.position.distance_squared_to(driver.position)<225:
					npc.anticipate(driver.position,-driver.transform.basis.z*float(game.showdown.speed[i]))
		if game.pursuit.running:
			for unit in game.pursuit.units:
				var body:AnimatableBody3D=unit.body
				if npc.position.distance_squared_to(body.position)<225:
					npc.anticipate(body.position,-body.transform.basis.z*float(unit.speed))

func report_incident()->void:
	last_seen=game.player.position
	honk(last_seen)
	game.city.report()
	dispatch(last_seen)
	game.say("Nagar Patrol · Collision reported. Pursuit level %d."%game.city.heat)

func dispatch(point:Vector3)->void:
	responders=officers.duplicate()
	responders.sort_custom(func(a:Node3D,b:Node3D): return a.position.distance_squared_to(point)<b.position.distance_squared_to(point))
	responders.resize(mini(game.city.heat,responders.size()))

func release_crew()->void:
	for i in rivals.size():
		var npc:CharacterBody3D=rivals[i]
		npc.position=Vector3(98+i*2,.1,-24-i*2)
		npc.velocity=Vector3.ZERO
		npc.contact_delay=1.5
		npc.retarget=0
	lost_crew=0

func tick(dt:float)->void:
	traffic_tick(dt)
	game.pursuit.tick(dt)
	if game.mode!="run": return
	sense_clock-=dt
	if sense_clock<=0:
		sense_clock=.14
		observe_traffic()
	tag_delay=maxf(0,tag_delay-dt)
	var seen:=false
	var crew_sees:=false
	var p:Vector3=game.player.position
	for npc in actors:
		var dist:float=npc.position.distance_to(p)
		var officer_called:bool=npc.role=="officer" and game.city.heat>0 and npc in responders
		var pursuit:bool=officer_called or (npc.role=="rival" and game.city.crew_after)
		if officer_called and dist<25 and npc.clear_to(p):
			seen=true
			last_seen=p
		# Keep invisible bodies moving so they cannot pin traffic at a crossing.
		npc.tick(dt,p,pursuit,game.speed if game.riding else 0,last_seen if officer_called else p,game.city.heat)
		if not pursuit: continue
		if npc.role=="officer":
			if dist<1.35 and npc.contact_delay<=0 and not game.pursuit.running:
				npc.contact_delay=3
				game.city_event("detained")
				return
		else:
			if dist<17 and npc.clear_to(p): crew_sees=true
			if dist<1.65 and npc.contact_delay<=0 and tag_delay<=0:
				npc.contact_delay=2.5
				tag_delay=2.5
				game.hurt(10)
				if game.mode!="run": return
				game.say("Loop Crew tagged you. Sprint or take Basanti!")
	var prior:int=game.city.heat
	tracked=seen
	game.city.update_heat(dt,seen or game.pursuit.running)
	if prior>0 and game.city.heat==0: game.say("Patrol called off the search.")
	if game.city.crew_after:
		lost_crew=0 if crew_sees else lost_crew+dt
		if lost_crew>=3.4:
			game.city.crew_after=false
			game.say("The reel is yours. Get it to Ferry FM.")

