extends SceneTree
var g
func _initialize(): call_deferred("run")
func choose(prefix:String):
	g.field_scene()
	for b in g.ui.column.get_children():
		if b is Button and b.text.begins_with(prefix):
			b.pressed.emit()
			return
	assert(false,"choice missing")
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("choices-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	g.take_job(7)
	g.motors.board("rank_auto")
	g.city.step=1
	choose("SEVA")
	assert(g.city.diversion=="clinic" and g.objective().x==48)
	g.player.position=g.objective()
	g.city.health=40
	g.speed=0
	g.tick_job(.1)
	assert(g.city.health==100 and g.city.helped_family and g.objective().x==150)
	g.motors.detach()
	g.city.cancel()
	for fast in [false,true]:
		g.take_job(11)
		choose("RACE")
		g.riding=true
		g.player.position=g.objective()
		g.tick_job(.1)
		assert(g.city.gate_index==1 and g.city.remaining==24)
		g.city.restore(g.city.snapshot())
		assert(g.city.diversion=="pass" and g.objective().x==511)
		g.phone()
		await physics_frame
		assert(g.city.remaining==24)
		g.resume_run()
		g.combat.sync()
		assert(g.combat.backup.visible)
		if fast:
			for i in 2:
				g.player.position=g.objective()
				g.tick_job(8)
		else: g.tick_job(25)
		assert(g.city.diversion=="" and g.combat.alive()==(2 if fast else 3))
		g.city.cancel()
		g.resume_run()
	print("PASS clinic stop, race reload, pause, win and timeout")
	DirAccess.remove_absolute(g.save_path)
	quit()
