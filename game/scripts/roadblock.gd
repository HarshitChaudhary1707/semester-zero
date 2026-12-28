extends Node3D

var game:Node
var guards:Array[Dictionary]=[]
var stage:=-1
var backup:AnimatableBody3D
var cooldown:=0.0
var rounds:=8
var pistol:=Node3D.new()
var shot:=AudioStreamPlayer.new()
var flash:=OmniLight3D.new()

func setup(owner_game:Node)->void:
	game=owner_game
	backup=game.life.make_car("9e372c",false)
	backup.remove_from_group("traffic")
	game.street.part(backup,"box",Vector3(0,1.48,1.29),Vector3(1.74,.88,.9),"9e372c")
	game.street.part(backup,"tube",Vector3(0,1.18,1.96),Vector3(.78,.23,.78),"25292d",Vector3(PI*.5,0,0))
	for side in [-1,1]:
		game.street.part(backup,"box",Vector3(side*.66,2.02,.28),Vector3(.08,.12,2.45),"252b30")
	update_backup()
	game.avatar.add_child(pistol)
	pistol.visible=false
	equip(pistol)
	add_child(shot)
	add_child(flash)
	flash.light_color=Color("#ffbb60")
	flash.light_energy=0
	var sound:=AudioStreamWAV.new()
	sound.mix_rate=22050
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=PackedByteArray()
	samples.resize(8800)
	var rng:=RandomNumberGenerator.new()
	rng.seed=43
	for i in 4400:
		var t:=float(i)/22050
		samples.encode_s16(i*2,int(21000*exp(-30*t)*(.7*rng.randf_range(-1,1)+.3*sin(TAU*108*t))))
	sound.data=samples
	shot.stream=sound
	shot.volume_db=-8

func equip(root:Node3D)->void:
	game.street.part(root,"box",Vector3(.23,1.31,-.72),Vector3(.09,.105,.39),"252932")
	game.street.part(root,"box",Vector3(.23,1.22,-.61),Vector3(.085,.19,.12),"463532")

func active()->bool:
	return game.city_mode and game.city.active>=0 and game.city.jobs[game.city.active].get("armed",false)

func update_backup()->void:
	var racing:bool=active() and game.city.diversion=="pass"
	backup.visible=racing
	backup.collision_layer=1 if racing else 0
	backup.collision_mask=7 if racing else 0
	if not racing: return
	var fraction:float=1.-game.city.remaining/24. if game.city.gate_index>0 else 0.
	var x:=lerpf(407,595,fraction)
	backup.position=game.Region.lane_point(x,3.4,.04)
	backup.look_at(game.Region.lane_point(x+1,3.4,.04))

func sync()->void:
	update_backup()
	var next:int=game.city.step if active() else -1
	pistol.visible=false
	if next==stage: return
	for guard in guards: guard.body.queue_free()
	guards.clear()
	stage=next
	rounds=8
	cooldown=0
	if stage<0: return
	var scene:Dictionary=game.city.jobs[game.city.active].scenes[stage]
	for i in int(scene.get("guards",0)):
		var body:Node3D=game.street.person("8e302e","393847","rival")
		body.position=game.city.target()+Vector3(4*(i-1),0,-4-i*2)
		equip(body)
		var bar:=Label3D.new()
		bar.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		bar.position.y=2.18
		bar.font_size=48
		bar.modulate=Color("#ff7259")
		body.add_child(bar)
		if game.city.guard_health.size()<=i: game.city.guard_health.append(100)
		if game.city.guard_health[i]==0:
			bar.hide()
			body.hide()
		guards.append({"slot":i,"body":body,"bar":bar,"hp":game.city.guard_health[i],"timer":1.6+i*.8,"fall":0.0,"home":body.position})

func intercept_backup()->void:
	sync_if_changed()
	if guards.size()!=3: return
	var guard:Dictionary=guards[2]
	guard.hp=0
	game.city.guard_health[2]=0
	guard.body.hide()

func alive()->int:
	var count:=0
	for guard in guards:
		if guard.hp>0: count+=1
	return count

func clear_path(body:Node3D)->bool:
	var start:Vector3=game.player.position+Vector3.UP*1.32
	var end:=body.position+Vector3.UP*1.32
	var ray:=PhysicsRayQueryParameters3D.create(start,end,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func blast(from:Vector3,to:Vector3)->void:
	shot.play()
	flash.position=from
	flash.light_energy=3
	var line:=Node3D.new()
	add_child(line)
	line.position=from.lerp(to,.5)
	line.look_at(to)
	game.street.part(line,"box",Vector3.ZERO,Vector3(.025,.025,from.distance_to(to)),"ffca63")
	get_tree().create_timer(.065).timeout.connect(line.queue_free)

func fire()->void:
	if game.mode!="run" or not active() or not pistol.visible or cooldown>0: return
	var target:Dictionary={}
	var best:=32.0
	for guard in guards:
		var delta:Vector3=guard.body.position-game.player.position
		if guard.hp<=0 or delta.length()>best or not clear_path(guard.body): continue
		if delta.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP,game.yaw))<.35: continue
		best=delta.length()
		target=guard
	if target.is_empty():
		game.say("Face a guard within 32 m. Move past cover for a clear shot.")
		return
	var pos:Vector3=target.body.position
	game.player.rotation.y=atan2(game.player.position.x-pos.x,game.player.position.z-pos.z)
	blast(game.player.position+Vector3.UP*1.3,pos+Vector3.UP*1.2)
	target.hp=maxi(0,target.hp-35)
	game.city.guard_health[target.slot]=target.hp
	rounds-=1
	cooldown=.28 if rounds>0 else 1.35
	if target.hp==0:
		target.bar.hide()
		if alive()==0: game.say("Road clear. Check the marker.")

func tick(dt:float)->void:
	sync_if_changed()
	if backup.visible or game.city.diversion=="pass": update_backup()
	flash.light_energy=maxf(0,flash.light_energy-dt*38)
	if stage<0: return
	cooldown=maxf(0,cooldown-dt)
	if rounds==0 and cooldown==0: rounds=8
	pistol.visible=alive()>0 and not game.riding and not game.Region.swimming(game.player.position)
	if pistol.visible:
		game.avatar.get_node("Torso/RightArm").rotation.x=1.48+minf(.18,cooldown)
	for i in guards.size():
		var guard:=guards[i]
		var body:Node3D=guard.body
		if guard.hp<=0:
			guard.fall=minf(1,guard.fall+dt*1.7)
			body.rotation.x=1.51*smoothstep(0,1,guard.fall)
			body.position.y=.13*guard.fall
			continue
		var delta:Vector3=game.player.position-body.position
		guard.bar.visible=delta.length()<40
		guard.bar.text="▰".repeat(ceili(guard.hp/20.0))+"  %d"%guard.hp
		if delta.length()>29: continue
		body.rotation.y=atan2(-delta.x,-delta.z)
		body.position.x=guard.home.x+sin(game.street.time*1.6+i)*1.65
		body.get_node("Torso/RightArm").rotation.x=1.5
		if not clear_path(body):
			guard.timer=maxf(guard.timer,.85)
			continue
		guard.timer-=dt
		guard.bar.modulate=Color.YELLOW if guard.timer<.55 else Color("#ff7259")
		if guard.timer<=0:
			guard.timer=2.65
			blast(body.position+Vector3.UP*1.32,game.player.position+Vector3.UP*1.2)
			game.hurt(12)
			if game.mode!="run": return

func sync_if_changed()->void:
	if stage!=(game.city.step if active() else -1): sync()
