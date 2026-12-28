extends RefCounted

var game:Node
var units:Array=[]
var running:=false
var flash:=0.0
var stopped:=0.0
var enemy_delay:=0.0
var trail:Array[Vector3]=[]
var sight:=false
var beacons:Array=[]
var siren:=AudioStreamPlayer3D.new()

func setup(owner_game:Node)->void:
	game=owner_game
	for i in 2:
		var body:AnimatableBody3D=game.life.make_car("e1ddce" if i==0 else "6d2539",false)
		units.append({"body":body,"speed":0.0,"aim":Vector3.ZERO,"target":Vector3.ZERO,"think":0.0,"side":1. if i==0 else -1.})
		body.collision_layer=0
		body.collision_mask=0
		body.hide()
		for side in [-1,1]:
			game.street.part(body,"box",Vector3(side*.94,.94,0),Vector3(.04,.15,3.3),"345478" if i==0 else "c9a227")
		if i==0:
			game.street.part(body,"box",Vector3(0,1.61,0),Vector3(1.12,.11,.3),"383843")
			for side in [-1,1]:
				game.street.part(body,"box",Vector3(side*.31,1.725,0),Vector3(.48,.22,.30),"618ae3" if side>0 else "eb505b")
				beacons.append(body.get_child(-1))
			body.add_child(siren)
		else:
			game.street.part(body,"box",Vector3(0,1.10,1.65),Vector3(1.86,.09,.32),"392d36")
	siren.max_distance=65
	siren.unit_size=9
	siren.volume_db=-14
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate=11025
	var data:=PackedByteArray()
	data.resize(11025)
	var phase:=0.0
	for i in data.size():
		var t:=float(i)/11025
		phase+=TAU*(530+180*sin(TAU*t))/11025
		data[i]=int(sin(phase)*48)&255
	wav.data=data
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=data.size()
	siren.stream=wav

func begin(saved:Array=[])->void:
	end()
	running=true
	for i in units.size():
		var u:Dictionary=units[i]
		var body:AnimatableBody3D=u.body
		body.position=[Vector3(48,0,-35),Vector3(45,0,-40)][i]
		body.rotation.y=0
		if saved.size()==2:
			body.position=saved[i][0]
			body.rotation.y=saved[i][1]
		body.collision_layer=1
		body.collision_mask=7
		body.show()
		u.think=0.0
		u.speed=clampf(float(saved[i][2]),0,14) if saved.size()==2 and saved[i].size()>2 else 0.0
		u.target=game.player.position
	siren.play()

func end()->void:
	trail.clear()
	running=false
	sight=false
	stopped=0
	enemy_delay=0
	siren.stop()
	for u in units:
		u.body.hide()
		u.body.collision_layer=0
		u.body.collision_mask=0

func snapshot()->Array:
	var result:Array=[]
	if running:
		for u in units: result.append([u.body.position,u.body.rotation.y,u.speed])
	return result

func clear_segment(body:AnimatableBody3D,start:Vector3,dest:Vector3)->bool:
	var edges:Vector3=Vector3.UP.cross((dest-start).normalized())*.9
	for edge in [-1,1]:
		var ray:=PhysicsRayQueryParameters3D.create(start+Vector3.UP*.84+edges*edge,dest+Vector3.UP*.84+edges*edge,1,[body.get_rid()])
		if not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return false
	return true

func route(body:AnimatableBody3D,target:Vector3,side:float)->Vector3:
	var pos:=body.position
	if clear_segment(body,pos,target): return target
	var graph:AStar3D=game.street.districts.grid
	var points:=graph.get_point_path(graph.get_closest_point(pos),graph.get_closest_point(target))
	for i in range(points.size()-1,-1,-1):
		var point:=points[i]
		# The closest graph node can be the junction we just left. Don't
		# reverse into it when a crossing vehicle briefly blocks the lane.
		if i==0 and (point-pos).dot(target-pos)<0: continue
		if pos.distance_to(point)>3.0 and clear_segment(body,pos,point): return point
	# Creep around the side of a stopped vehicle before returning to the road.
	var forward:=(target-pos).slide(Vector3.UP).normalized()
	for sign_value:float in [side,-side]:
		var detour:=pos+forward*3.3+Vector3.UP.cross(forward)*sign_value*3.4
		if clear_segment(body,pos,detour): return detour
	return pos

func tick(dt:float)->void:
	if not running: return
	var player_pos:Vector3=game.player.position
	if trail.is_empty() or player_pos.distance_squared_to(trail.back())>25.:
		trail.append(player_pos)
		if trail.size()>16: trail.pop_front()
	flash+=dt
	beacons[0].visible=fmod(flash,.32)<.16
	beacons[1].visible=not beacons[0].visible
	enemy_delay=maxf(0,enemy_delay-dt)
	for i in units.size():
		var u:Dictionary=units[i]
		var body:AnimatableBody3D=u.body
		var gap:=body.position.distance_to(player_pos)
		u.think-=dt
		if u.think<=0:
			u.think=.27+i*.07
			var visible:=gap<38 and clear_segment(body,body.position,player_pos)
			if i==0: sight=visible
			if visible: u.target=player_pos
			elif i==0:
				# Follow the most recent visible stretch of road before guessing a turn.
				for j in range(trail.size()-1,-1,-1):
					var p:=trail[j]
					var ahead:Vector3=p-body.position
					if ahead.length_squared()>48.*48. or ahead.dot(player_pos-body.position)<0: continue
					if ahead.length_squared()>16. and clear_segment(body,body.position,p):
						u.target=p
						break
				if body.position.distance_to(u.target)<5: u.target=player_pos
			elif body.position.distance_to(u.target)<5: u.target=game.city.target()
			u.aim=route(body,u.target,u.side)
		var delta:Vector3=(u.aim-body.position).slide(Vector3.UP)
		var desired:=0.0
		if delta.length()>1.0:
			var heading:=atan2(-delta.x,-delta.z)
			var error:=angle_difference(body.rotation.y,heading)
			body.rotation.y=rotate_toward(body.rotation.y,heading,dt*(1.75 if absf(error)>.3 else 1.25))
			desired=(13.4 if i==0 else 12.2)*clampf(1.0-absf(error)*.48,.19,1)
			if gap<3.4: desired=minf(desired,2.0)
		u.speed=move_toward(u.speed,desired,dt*(7.5 if desired<u.speed else 4.1))
		var motion:Vector3=-body.transform.basis.z*u.speed*dt
		var contact:=body.move_and_collide(motion)
		if contact:
			u.speed*=.75
			u.think=minf(u.think,.09)
			if i==1 and contact.get_collider()==game.player and enemy_delay<=0:
				enemy_delay=5.5
				game.hurt(8)
				if not running: return
				game.say("Motu nudged the bumper. Keep the ledger moving!")
		if i==0:
			stopped=stopped+dt if gap<5.0 and absf(game.speed)<1.8 else 0.
			if stopped>3.6 and not (game.city.step==3 and game.near(game.city.target(),5)):
				game.city_event("chase_lost")
				return
