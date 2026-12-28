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
	var chooser:Button
	for button in game.ui.root.find_children("*","Button",true,false):
		check(not button.text.begins_with("NEXT"),"payout never assigns the following job")
		if button.text=="CHOOSE ON MAP": chooser=button
	check(chooser!=null,"receipt offers free choice")
	if chooser: chooser.pressed.emit()
	check(game.mode=="map" and game.city.active<0,"receipt opens map without starting a job")
	game.resume_run()
	game.save_run()
	game.load_run()
	check(not game.has_target() and game.destination_name()=="FREE ROAM","idle save remains open for exploration")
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
			if index==8 and game.city.step==1:
				check(game.mode=="tape_edit","arcade deck opens")
				if game.mode!="tape_edit": break
				game.tape.submit()
				check(game.city.step==1,"witness stays protected")
				game.tape.key(KEY_2)
				game.tape.key(KEY_1)
				game.tape.submit()
				check(game.city.step==1,"horns required")
				game.tape.key(KEY_1)
				game.tape.key(KEY_E)
				check(game.city.step==2,"clean cut accepted")
				if game.city.step!=2: break
				continue
			check(game.mode=="field_scene","street action opens checkpoint")
			if game.mode!="field_scene": break
			var before:int=game.city.step
			game.field_answer(false)
			check(game.city.step==before,"wrong clue keeps checkpoint")
			if index==8 and before==2:
				var old=game.city.snapshot()
				for release in ["film","radio"]:
					game.city.restore(old)
					game.field_scene()
					game.field_answer(true,release)
					game.city.restore(game.city.snapshot())
					check(game.city.tape_release==release,"release survives save")
			else: game.field_answer(true)
		check(index in game.city.done,"new mission paid")
	check(not game.has_target(),"regional contracts are optional")
	game.city.done.append_array(range(9,game.city.jobs.size()))
	check(not game.has_target() and game.city.done.size()==game.city.jobs.size(),"end of campaign clears the lead")
	DirAccess.remove_absolute(tmp)
	game.queue_free()
	await process_frame
	print("Radio handoff checks: ",failures," failures")
	quit(failures)
