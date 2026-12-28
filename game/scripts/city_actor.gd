extends CharacterBody3D

const Cast=preload("res://scripts/cast.gd")
var role:String
var rig:Node3D
var route:PackedVector3Array
var stop_index:=0
var impulse:=Vector3.ZERO
var locomotion:=Vector3.ZERO
var panic:=0.0
var fright_from:=Vector3.ZERO
var stagger:=0.0
var retarget:=0.0
var next_point:=Vector3.ZERO
var phase:=0.0
var contact_delay:=0.0
var pursue:=false
var sidestep:=Vector3.ZERO
var watch:=0.0
var attention:=Vector3.ZERO
var road_graph:AStar3D
var stuck:=0.
var avoidance:=Vector3.ZERO
var dodge_left:=0.
var attempts:=0

func configure(street:Node3D,kind:String,points:PackedVector3Array,color:String)->void:
	role=kind
	route=points
	position=points[0]
	stop_index=1
	next_point=points[1]
	road_graph=street.districts.grid
	collision_layer=2
	collision_mask=7
	add_to_group("pedestrian")
	var cap:=CapsuleShape3D.new()
	cap.height=1.76
	cap.radius=.32
	var col:=CollisionShape3D.new()
	col.shape=cap
	col.position.y=.88
	add_child(col)
	rig=street.person(color,"39414a" if kind=="officer" else "53524b",kind)
	rig.reparent(self,false)
	if kind=="officer":
		street.part(rig,"tube",Vector3(0,1.75,0),Vector3(.28,.11,.29),"364b60")
		street.part(rig,"box",Vector3(0,1.72,-.125),Vector3(.23,.028,.16),"344758")
		street.part(rig,"box",Vector3(.12,1.29,-.116),Vector3(.057,.066,.025),"efca76")
		street.part(rig,"box",Vector3(-.13,1.38,-.10),Vector3(.077,.10,.048),"37404a")
		street.part(rig,"tube",Vector3(0,.97,0),Vector3(.35,.044,.24),"514838")
		for shoulder in [-1,1]:
			street.part(rig,"box",Vector3(shoulder*.205,1.397,0),Vector3(.108,.034,.13),"5b6559")
	elif kind=="rival":
		street.part(rig,"ball",Vector3(0,1.72,0),Vector3(.27,.16,.26),"7d386d")
		street.part(rig,"box",Vector3(0,1.16,.135),Vector3(.27,.29,.088),"52344f")
		for side in [-1,1]:
			street.part(rig,"box",Vector3(side*.138,1.24,-.101),Vector3(.033,.34,.022),"dc9daf")
			street.part(rig,"box",Vector3(side*.048,1.19,.187),Vector3(.042,.12,.012),"ebbbc4",Vector3(0,0,-.40))
	elif color in ["ba6953","877b52","a36264"]:
		street.part(rig,"box",Vector3(.14,1.18,-.11),Vector3(.095,.36,.042),"dba665",Vector3(0,0,-.13))
		street.part(rig,"ball",Vector3(0,1.67,.11),Vector3(.22,.19,.15),"443331")
	else:
		street.part(rig,"ball",Vector3(0,1.22,.13),Vector3(.31,.38,.14),"554a49")
	floor_snap_length=.24

func clear_to(target:Vector3)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(position+Vector3.UP*.95,target+Vector3.UP*.95,1,[get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func notice(source:Vector3)->void:
	if role!="civilian" or panic>0: return
	attention=source
	watch=1.05
	retarget=0

func anticipate(origin:Vector3,movement:Vector3)->void:
	if role!="civilian" or panic>.25 or movement.length_squared()<8: return
	var relative:=(position-origin).slide(Vector3.UP)
	var arrival:=relative.dot(movement)/movement.length_squared()
	if arrival<0 or arrival>1.05: return
	var lateral:=relative-movement*arrival
	if lateral.length_squared()>3.1: return
	var side:=Vector3.UP.cross(movement.normalized())
	if side.dot(relative)<0: side=-side
	var dest:=position+side*2.7
	if not clear_to(dest):
		dest=position-side*2.7
		if not clear_to(dest):
			notice(origin)
			return
	sidestep=dest
	fright_from=origin
	panic=1.15
	watch=0
	retarget=0

func startle(source:Vector3,force:float)->void:
	fright_from=source
	sidestep=Vector3.ZERO
	panic=3.4
	var away:=(position-source).slide(Vector3.UP).normalized()
	if away.length_squared()<.1: away=Vector3.RIGHT
	impulse=away*minf(force*.53,4.5)
	stagger=.46
	retarget=0.0

func routed_point(target:Vector3)->Vector3:
	if clear_to(target): return target
	var start:=road_graph.get_closest_point(position)
	var end:=road_graph.get_closest_point(target)
	var points:=road_graph.get_point_path(start,end)
	# Pick the furthest unobstructed junction on the street graph.
	for i in range(points.size()-1,-1,-1):
		if clear_to(points[i]) and position.distance_to(points[i])>1.0: return points[i]
	return road_graph.get_point_position(start)

func tick(dt:float,player_pos:Vector3,called:bool,_rider_speed:float,chase_target:Vector3,alert:int)->void:
	contact_delay=maxf(0,contact_delay-dt)
	stagger=maxf(0,stagger-dt)
	panic=maxf(0,panic-dt)
	var distance:=position.distance_to(player_pos)
	rig.visible=distance<62
	pursue=called
	var target:=route[stop_index]
	var pace:=1.55
	if pursue:
		target=chase_target
		pace=5.0+alert*.48 if role=="officer" else 5.25
	if panic>0 and not pursue:
		var away:=(position-fright_from).slide(Vector3.UP).normalized()
		target=sidestep if sidestep!=Vector3.ZERO else position+away*3
		if not clear_to(target): target=route[stop_index]
		pace=4.4
	elif watch>0 and not pursue:
		watch-=dt
		target=position
		pace=0
		var glance:=(attention-position).slide(Vector3.UP)
		if glance.length_squared()>.1: rotation.y=lerp_angle(rotation.y,atan2(-glance.x,-glance.z),minf(1,dt*6))
	elif not pursue and position.distance_to(target)<1.2:
		stop_index=(stop_index+1)%route.size()
		target=route[stop_index]
	retarget-=dt
	if retarget<=0:
		retarget=.22 if distance<28 else .65
		next_point=routed_point(target)
	var aim:=(next_point-position).slide(Vector3.UP)
	var desired:=aim.normalized()*pace if aim.length()>.28 else Vector3.ZERO
	dodge_left=maxf(0,dodge_left-dt)
	if dodge_left>0 and pace>0: desired=avoidance*minf(pace,2.6)
	if stagger>0: desired*=.2
	locomotion=locomotion.move_toward(desired,dt*12)
	var planar:=locomotion
	impulse=impulse.move_toward(Vector3.ZERO,dt*13)
	velocity.x=planar.x+impulse.x
	velocity.z=planar.z+impulse.z
	velocity.y=-.5 if is_on_floor() else velocity.y-9.8*dt
	var before:=position
	move_and_slide()
	if pace>0 and stagger<=0 and (position-before).slide(Vector3.UP).length()<dt*.26:
		stuck+=dt
	elif dodge_left<=0:
		stuck=0
		if get_real_velocity().length()>1: attempts=0
	if stuck>.48:
		stuck=0
		attempts+=1
		retarget=0
		var forward:=(target-position).slide(Vector3.UP).normalized()
		var side:=Vector3.UP.cross(forward)
		if get_instance_id()%2==0: side=-side
		if attempts>1 and not pursue and panic<=0:
			stop_index=(stop_index+1)%route.size()
			attempts=0
		for escape in [side,-side,-forward]:
			if escape.length_squared()>.5 and not test_move(global_transform,escape*.95):
				avoidance=escape
				dodge_left=.84
				break
	if desired.length_squared()>.1: rotation.y=lerp_angle(rotation.y,atan2(-desired.x,-desired.z),minf(1,dt*8))
	if rig.visible:
		phase+=get_real_velocity().slide(Vector3.UP).length()*dt*2.7
		Cast.pose(rig,sin(phase)*minf(.73,planar.length()*.23),false,0)
		rig.rotation.x=-stagger*.55-.095*clampf((planar.length()-2.0)/4.0,0,1)
