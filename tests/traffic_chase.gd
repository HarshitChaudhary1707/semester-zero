extends SceneTree

var game
var failures:=0

func _initialize()->void: call_deferred("exercise")

func verify(condition:bool,description:String)->void:
	print("PASS " if condition else "FAIL ",description)
	if not condition: failures+=1

func ticks(count:int)->void:
	for frame in count: await physics_frame

func drive_to(destination:Vector3,stop:bool=false)->void:
	for frame in 1000:
		if game.mode!="run": break
		var delta:Vector3=(destination-game.player.position).slide(Vector3.UP)
		if delta.length()<2.5: break
		var angle:=angle_difference(game.player.rotation.y,atan2(-delta.x,-delta.z))
		var target_speed:=minf(12,4.2+delta.length()*.38)
		if absf(angle)>.45: target_speed=5.3
		game.stick=Vector2(-clampf(angle*2.7,-1,1),-target_speed/float(game.motors.cars[game.motors.selected].spec.limit))
		await physics_frame
	game.stick=Vector2.ZERO
	if stop:
		game.ui.braking=true
		await ticks(90)
		game.ui.braking=false
	verify(game.player.position.distance_to(destination)<5.2,"drive to "+str(destination)+" reached "+str(game.player.position))

func exercise()->void:
	game=load("res://campus.tscn").instantiate()
	game.save_path="user://city-test-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.enter_city()
	var bike:Vector3=game.street.scooter.position
	game.player.position=game.motors.RANK_AUTO+Vector3(-1.4,0,0)
	game.interact()
	verify(game.motors.selected=="rank_auto","enter an auto at the rank")
	game.stick=Vector2.UP
	await ticks(90)
	game.stick=Vector2.ZERO
	game.ui.braking=true
	await ticks(70)
	game.ui.braking=false
	verify(game.player.position.distance_to(game.motors.RANK_AUTO)>3 and game.street.scooter.position==bike,"auto drives independently of Basanti")
	var parked:Vector3=game.player.position
	game.interact()
	verify(not game.riding and game.player.position.distance_to(parked)>1.15,"exit beside the parked auto")
	game.take_job(game.city.CARBON_COPY)
	game.player.position=game.motors.RANK_CAR+Vector3(1.4,0,0)
	game.interact()
	verify(game.motors.selected=="rank_car","enter the sedan")
	game.interact()
	verify(game.mode=="rex","collecting the ledger opens Rex’s confrontation")
	game.start_chase()
	verify(game.pursuit.running and game.city.step==1,"taking the ledger dispatches both vehicles")
	var patrol_start:Vector3=game.pursuit.units[0].body.position
	var rival_start:Vector3=game.pursuit.units[1].body.position
	await drive_to(Vector3(47.5,0,-91.5))
	verify(game.city.step==2 and game.pursuit.units[0].body.position.distance_to(patrol_start)>5 and game.pursuit.units[1].body.position.distance_to(rival_start)>5,"moving patrol and enemy cars pursue the first stamp")
	game.save_run()
	var pursuit_pos:Vector3=game.pursuit.units[0].body.position
	game.load_run()
	verify(game.city.step==2 and game.motors.selected=="rank_car" and game.pursuit.units[0].body.position.distance_to(pursuit_pos)<.1,"reload restores driver, stamps and actual patrol position")
	await drive_to(Vector3(96,0,-91.5))
	await drive_to(Vector3(96,0,-48))
	await drive_to(Vector3(96,0,-19))
	await drive_to(Vector3(54,0,-19),true)
	verify(game.pursuit.units[0].body.position.distance_to(game.player.position)<20,"the patrol rounds the last corner and follows Mira to the desk")
	game.interact()
	verify(game.mode=="pawar","both stamps open the evidence handoff")
	game.close_case()
	verify(game.city.earned()==320 and game.city.heat==0 and not game.pursuit.running,"Pawar clears the charge and Raju pays once")
	game.close_case()
	verify(game.city.earned()==320,"no duplicate payment")
	game.resume_run()
	var civilian=game.life.actors[0]
	civilian.position=Vector3(48,0,-65)
	civilian.panic=0
	civilian.anticipate(Vector3(48,0,-61),Vector3(0,0,-9))
	verify(civilian.panic>0 and civilian.sidestep!=Vector3.ZERO,"pedestrian predicts an approaching vehicle")
	civilian.panic=0
	game.life.honk(civilian.position+Vector3.RIGHT*2)
	verify(civilian.watch>0,"a nearby pedestrian turns to a horn")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.audio_player.stop()
	game.pursuit.siren.stop()
	game.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(210)
	quit(failures)
