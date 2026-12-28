extends SceneTree
var game
func _initialize()->void: call_deferred("run")
func run()->void:
	game=load("res://campus.tscn").instantiate()
	game.save_path=OS.get_temp_dir().path_join("block-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await process_frame
	game.enter_city()
	game.take_job(11)
	for i in 2:
		game.park_at(game.city.target()+Vector3(0,0,8))
		for frame in 4: await physics_frame
		assert(game.combat.alive()==2+i)
		for n in 10:
			if game.combat.alive()==0: break
			game.combat.fire()
			for frame in 18: await physics_frame
			if game.combat.rounds==0:
				for frame in 85: await physics_frame
		assert(game.combat.alive()==0)
		game.player.position=game.city.target()
		game.interact()
		assert(game.mode=="field_scene")
		game.field_answer(true)
	game.player.position=game.city.target()
	game.interact()
	game.field_answer(true)
	assert(11 in game.city.done)
	print("PASS both roadblocks, reload and payout")
	DirAccess.remove_absolute(game.save_path)
	quit()
