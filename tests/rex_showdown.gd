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
		await ticks(36)
		game.ui.braking=false
	verify(game.player.position.distance_to(destination)<5.2,"drive to "+str(destination)+" reached "+str(game.player.position))

func press_button(caption:String)->void:
	for node in game.ui.column.get_children():
		if node is Button and node.text==caption:
			node.pressed.emit()
			return
	verify(false,"missing choice "+caption)

func exercise()->void:
	game=load("res://campus.tscn").instantiate()
	game.save_path="user://rex-test-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game.enter_city()
	game.city_board()
	var sheet=game.ui.root.get_node("MissionMap")
	sheet.rows[8].pressed.emit()
	verify(sheet.accept_button.text=="MEET REX","map offers Rex meeting")
	sheet.accept_button.pressed.emit()
	verify(game.radio.voice.playing,"Rex's offer is voiced")
	press_button("START MISSION")
	game.player.position=game.motors.RANK_AUTO+Vector3(-1.4,0,0)
	game.interact()
	game.interact()
	verify(game.showdown.card_id=="summons","Rex opens the interview from the driver's seat")
	press_button("ASK FOR THE ORIGINAL")
	press_button("FOLLOW CHOTU")
	var origin:Vector3=game.showdown.motu.position
	await ticks(1100)
	verify(game.showdown.failed in ["cornered","lost"],"inaction can lose the moving chase")
	game.load_run()
	game.resume_run()
	press_button("RETRY THIS LEG")
	verify(game.city.step==1 and game.showdown.failed=="" and game.riding,"retry restores the first chase leg and ride")
	await drive_to(Vector3(48,0,-91.5))
	await drive_to(Vector3(94,0,-91.5))
	verify(game.showdown.waypoint>=1 and game.showdown.motu.position.distance_to(origin)>10,"Chotu rounds the turn and Motu follows")
	game.save_run()
	var leader:Vector3=game.showdown.chotu.position
	game.load_run()
	verify(game.showdown.chotu.position.distance_to(leader)<.1,"reload preserves the moving quarry")
	await drive_to(Vector3(92.3,0,-48.7),true)
	for i in 600:
		if game.showdown.stopped or game.mode!="run": break
		await physics_frame
	verify(game.showdown.chotu.position.distance_to(Vector3(94,0,-48))<4 and game.showdown.stopped,"Chotu stops in Neon Strip")
	game.interact()
	press_button("ASK FOR THE METER PHOTO")
	press_button("COMPARE RECEIPT 17")
	press_button("TAKE THE CARBONS")
	verify(game.city.step==2 and game.showdown.motu.visible,"Motu takes up the second leg")
	await drive_to(Vector3(152,0,-48),true)
	game.interact()
	press_button("TURN UP THE RADIO")
	press_button("SHOW BOTH RECEIPTS")
	press_button("MEET REX AT FERRY FM")
	await drive_to(Vector3(183,0,-48),true)
	game.save_run()
	var crossroads:=ConfigFile.new()
	crossroads.load(game.save_path)
	for verdict in ["onair","refund"]:
		crossroads.save(game.save_path)
		game.load_run()
		game.resume_run()
		game.interact()
		press_button("LET REX ANSWER")
		verify(game.showdown.card_id=="last" and game.motors.crew[2].visible,"both witnesses face Rex")
		press_button("PUT REX LIVE ON AIR" if verdict=="onair" else "GET EVERY REFUND IN WRITING")
		press_button("VIEW FIELD FEE")
		verify(game.city.rex_verdict==verdict and game.city.earned()==550 and game.radio.voice.playing,"voiced fee and verdict "+verdict)
		game.load_run()
		game.resume_run()
		verify(game.city.rex_verdict==verdict and not game.city.start(game.city.SHOWDOWN) and game.city.earned()==550,"settlement survives reload and pays once")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.radio.stop_lines()
	game.audio_player.stop()
	game.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(240)
	quit(failures)
