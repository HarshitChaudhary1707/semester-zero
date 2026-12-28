extends SceneTree
var errors:=0
var game
func check(ok:bool,what:String):
	if not ok:
		errors+=1
		printerr("FAIL ",what)
	else: print("PASS ",what)

func _initialize(): call_deferred("run")
func run():
	game=load("res://campus.tscn").instantiate()
	game.save_path=OS.get_temp_dir().path_join("rides-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await process_frame
	game.enter_city()
	var car=game.motors.cars.rank_car.body
	var auto=game.motors.cars.rank_auto.body
	check(car.has_node("RunningGear") and auto.has_node("RunningGear"),"sedan and auto have articulated wheels")
	if errors: quit(1); return
	var rig=car.get_node("RunningGear")
	check(rig.axles.size()==4 and auto.get_node("RunningGear").axles.size()==3,"four and three wheel layouts")
	car.position=Vector3(48,0,-65)
	game.motors.board("rank_car")
	game.stick=Vector2.UP
	for i in 65: await physics_frame
	check(absf(rig.axles[0].get_child(0).rotation.x)>.01,"wheels rotate while driving")
	check(game.speed>4 and rig.shell.rotation.x>0,"nose lifts under power")
	game.stick=Vector2(.65,-.75)
	for i in 9: await physics_frame
	check(rig.axles[0].rotation.y<0 and absf(rig.shell.rotation.z)>.001,"wheels steer and body rolls")
	game.ui.braking=true
	game.stick=Vector2.ZERO
	for i in 13: await physics_frame
	check(rig.braking and rig.shell.rotation.x<0,"nose dips and brake lights switch on")
	for i in 50: await physics_frame
	check(game.speed==0 and game.horizontal.length()<.1,"braking holds still")
	game.ui.braking=false
	game.stick=Vector2.DOWN
	for i in 55: await physics_frame
	check(game.speed<0 and rig.reversing,"reverse lamps")
	game.stick=Vector2.ZERO
	game.stop_motion()
	game.motors.park()
	check(not game.riding and game.avatar.visible,"driver exits")
	game.player.rotation.y=0
	game.speed=12
	game.horizontal=Vector3(1,0,-12)
	game.resolve_vehicle_contact(Vector3.LEFT,Vector3.ZERO)
	check(game.speed>10 and absf(game.horizontal.x)<.25,"glancing impact keeps forward momentum")
	game.resolve_vehicle_contact(Vector3.BACK,Vector3.ZERO)
	check(absf(game.speed)<2.5,"head-on impact removes forward speed")
	DirAccess.remove_absolute(game.save_path)
	game.queue_free()
	await process_frame
	await process_frame
	quit(errors)
