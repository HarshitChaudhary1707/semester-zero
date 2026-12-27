extends SceneTree

var failures:=0

func check(ok:bool,description:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL ",description)

func _initialize()->void:
	call_deferred("exercise")

func exercise()->void:
	var game=load("res://campus.tscn").instantiate()
	var tmp:=OS.get_temp_dir().path_join("radio-handoff-%d.cfg"%Time.get_ticks_usec())
	game.save_path=tmp
	root.add_child(game)
	await process_frame
	game.enter_city()
	game.take_job(0)
	game.advance_job()
	game.advance_job()
	check(game.city.done==[0] and game.mode=="city_event","mission three pays out")
	var next:Button
	for button in game.ui.root.find_children("*","Button",true,false):
		if button.text.begins_with("NEXT"): next=button
	check(next!=null,"receipt offers next mission")
	if next: next.pressed.emit()
	check(game.mode=="job_offer" and game.selected_job==1,"receipt directs Mira to Wrong Frequency")
	game.resume_run()
	game.save_run()
	game.load_run()
	check(game.has_target() and game.destination_name().contains("WRONG FREQUENCY"),"idle save retains named radio lead")
	game.city.done=[0,1,2,3,4,5,6]
	for index in [7,8]:
		game.take_job(index)
		if index==7:
			check(game.destination_name()=="BOARD AN AUTO","night shift leads to the auto first")
			game.motors.board("rank_auto")
		while game.city.active==index:
			game.player.position=game.city.target()
			game.speed=0
			game.interact()
			check(game.mode=="field_scene","street action opens checkpoint")
			if game.mode!="field_scene": break
			var before:int=game.city.step
			game.field_answer(false)
			check(game.city.step==before,"wrong clue keeps checkpoint")
			game.field_answer(true)
		check(index in game.city.done,"new mission paid")
	check(game.city.next_job()==9,"regional jobs follow the city assignments")
	game.city.done.append_array([9,10])
	check(not game.has_target() and game.city.next_job()==-1,"end of campaign clears the lead")
	DirAccess.remove_absolute(tmp)
	game.queue_free()
	await process_frame
	print("Radio handoff checks: ",failures," failures")
	quit(failures)
