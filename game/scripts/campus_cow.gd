extends AnimatableBody3D

var model:=Node3D.new()
var head:=Node3D.new()
var tail:=Node3D.new()
var legs:Array[Node3D]=[]
var direction:=1.
var wait:=0.
var blocked:=0.
var phase:=0.

func setup(w:Node3D,at:Vector2)->void:
	sync_to_physics=false
	position=Vector3(at.x,0,at.y)
	direction=-signf(at.x)
	collision_mask=7
	add_to_group("cow")
	w.collider(self,Vector3(0,.82,0),Vector3(2.56,1.45,1.07))
	add_child(model)
	model.rotation.y=PI if direction<0 else 0.
	w.part(model,"ball",Vector3(0,1,0),Vector3(2.25,1.14,1.05),w.CREAM)
	w.part(model,"ball",Vector3(-.5,1.17,0),Vector3(.95,.85,1.02),"af7952")
	model.add_child(head)
	head.position=Vector3(.81,1.32,0)
	w.part(head,"ball",Vector3(.38,.06,0),Vector3(.8,.8,.64),"bb8c63")
	w.part(head,"ball",Vector3(.64,-.13,0),Vector3(.54,.35,.56),"72534a")
	for side in [-1,1]:
		w.part(head,"cone",Vector3(.23,.46,.21*side),Vector3(.12,.39,.12),w.INK,Vector3(side*.4,0,0))
		w.part(head,"ball",Vector3(.49,.17,.29*side),Vector3(.11,.11,.08),w.INK)
		w.part(head,"ball",Vector3(.13,.19,.38*side),Vector3(.3,.14,.35),"9a6346")
		for x in [-.7,.7]:
			var leg:=Node3D.new()
			model.add_child(leg)
			legs.append(leg)
			leg.position=Vector3(x,.82,side*.31)
			w.part(leg,"tube",Vector3(0,-.36,0),Vector3(.17,.74,.17),"b58b64")
			w.part(leg,"box",Vector3(0,-.74,0),Vector3(.2,.14,.18),w.INK)
	model.add_child(tail)
	tail.position=Vector3(-1,1.27,0)
	w.part(tail,"tube",Vector3(-.1,-.32,0),Vector3(.075,.76,.075),"966447",Vector3(0,0,-.28))
	w.part(tail,"ball",Vector3(-.21,-.72,0),Vector3(.15,.3,.15),w.INK)

func tick(dt:float,t:float)->void:
	var moving:=false
	wait=maxf(0,wait-dt)
	if wait<=0:
		var step:=direction*dt*1.28
		if move_and_collide(Vector3(step,0,0)):
			blocked+=dt
		else:
			blocked=0
			phase+=dt*5
			moving=true
		if position.x*direction>=8.35 or blocked>.85:
			wait=4.5 if blocked==0 else .35
			direction*=-1
			blocked=0
	model.rotation.y=lerp_angle(model.rotation.y,PI if direction<0 else 0.,minf(1,dt*6))
	head.rotation.z=lerpf(head.rotation.z,(-.86 if wait>.6 else 0.)+.07*sin(t*3),dt*5)
	tail.rotation.x=sin(t*2)*.48
	for i in legs.size():
		legs[i].rotation.z=sin(phase)*(.29 if moving else 0.)*(1 if i in [0,3] else -1)
