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
		if game.city.diversion=="pass": target_speed=13.5
		if absf(angle)>.45: target_speed=5.3
		game.stick=Vector2(-clampf(angle*2.7,-1,1),-target_speed/13.5)
		await physics_frame
	game.stick=Vector2.ZERO
	if stop:
		game.ui.braking=true
		await ticks(90)
		game.ui.braking=false
	verify(game.player.position.distance_to(destination)<5.2,"drive to "+str(destination)+" reached "+str(game.player.position))


func exercise()->void:
	game=load("res://campus.tscn").instantiate()
	game.save_path="user://pass-test-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.enter_city()
	game.park_at(Vector3(161,0,-48))
	game.street.scooter.rotation.y=-PI/2
	game.interact()
	verify(game.riding,"board Basanti on bridge")
	await drive_to(Vector3(183,0,-48),true)
	await drive_to(Vector3(185,0,-21),true)
	for x in [205,300]:
		await drive_to(Vector3(x,0,-19))
	game.take_job(11)
	game.field_scene()
	game.field_answer(true,"pass")
	for x in [398,430,462,494,526,558,590,649]:
		await drive_to(Vector3(x,game.Region.height_at(x,-19),game.Region.road_z(x)))
	verify(game.city.health>99,"no collision damage across the pass")
	verify(game.combat.alive()==2 and game.city.diversion=="","overtake the jeep and intercept the third guard")
	game.city.cancel()
	game.park_at(Vector3(649,0,-19))
	var state:Dictionary=game.city.snapshot()
	for choice in ["broadcast","union"]:
		game.city.restore(state)
		game.take_job(11)
		game.city.step=2
		game.field_scene()
		for button in game.ui.column.get_children():
			if button is Button and button.text.begins_with("AIR" if choice=="broadcast" else "FILE"):
				button.pressed.emit()
				break
		game.city.restore(game.city.snapshot())
		verify(game.city.report_choice==choice and 11 in game.city.done,"persist ending "+choice)
	DirAccess.remove_absolute(game.save_path)
	quit(failures)
