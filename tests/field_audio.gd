extends SceneTree
var g
var failures:=0
func _initialize(): call_deferred("run")
func check(ok:bool,what:String):
	if not ok:
		failures+=1
		printerr("FAIL ",what)
	else: print("PASS ",what)
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("field-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	g.take_job(2)
	g.city.step=2
	g.player.position=g.city.target()
	g.speed=0
	g.interact()
	check(g.mode=="ferry_cue" and 2 not in g.city.done,"riding through both gates alone does not win")
	if g.mode=="ferry_cue":
		g.challenge.key(KEY_E)
		check(g.mode=="ferry_cue","early sign-off stays in play")
		g.city.remaining=.1
		g.challenge.tick(.2)
		check(g.event_id=="ferry" and g.city.active==-1,"missed boat does not pay")
		g.take_job(2)
		g.city.step=2
		g.player.position=g.city.target()
		g.speed=0
		g.interact()
		g.challenge.tick(1.2)
		g.challenge.key(KEY_E)
		check(2 in g.city.done and g.radio.voice.playing,"clean sign-off pays with recorded dialogue")
	g.resume_run()
	g.city.cancel()
	g.take_job(9)
	g.city.step=1
	g.field_scene()
	check(g.mode=="lake_sync","recorder opens signal recovery")
	if g.mode=="lake_sync":
		g.challenge.key(KEY_E)
		check(g.city.step==1,"imperfect match blocked")
		g.challenge.key(KEY_RIGHT)
		root.size=Vector2i(540,960)
		await process_frame
		g.resized()
		var view=root.get_visible_rect().size
		check(g.challenge.width+g.challenge.origin.x<=view.x and g.challenge.origin.x>=0,"controls fit rotated viewport")
		check(g.challenge.offset_ticks==-2,"resize preserves calibration")
		for i in 2: g.challenge.key(KEY_RIGHT)
		for i in 2: g.challenge.key(KEY_DOWN)
		g.challenge.key(KEY_E)
		check(g.city.step==2 and g.mode=="run","synchronised recorder unlocks ticket comparison")
	g.city.cancel()
	g.take_job(8)
	g.city.step=1
	g.field_scene()
	g.tape.toggle_clip(1)
	g.tape.preview()
	g.tape._process(2.5)
	check(g.radio.voice.playing and int(g.tape.cursor)==2,"cut skips witness and plays Rex")
	g.tape.leave()
	check(not g.radio.voice.playing,"leaving stops tape")
	g.radio.stop_lines()
	DirAccess.remove_absolute(g.save_path)
	g.queue_free()
	await process_frame
	await process_frame
	quit(failures)
