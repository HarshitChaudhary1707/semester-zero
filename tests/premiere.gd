extends SceneTree
var g
var p
var errors:=0
func _initialize(): call_deferred("run")
func check(ok:bool,what:String):
	if not ok:
		errors+=1
		printerr("FAIL ",what)
	else: print("PASS ",what)
func start(id:int):
	g.take_job(id)
	p.retry()
	g.interact()
func paid(id:int):
	check(id in g.city.done and g.mode=="city_event" and not g.city.start(id),"paid once "+str(id))
	g.resume_run()
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("premiere-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	p=g.premiere
	g.enter_city()
	var cfg:=ConfigFile.new()
	cfg.load(g.save_path)
	cfg.set_value("day","waypoint",16)
	cfg.erase_section_key("day","job_count")
	cfg.save(g.save_path)
	g.load_run()
	check(g.waypoint_name()=="FERRY FM","legacy place tracking")
	start(12)
	p.tick(60)
	check(g.mode=="premiere_retry" and g.city.done.is_empty(),"losing race gives no pay")
	p.retry()
	g.interact()
	for i in 6:
		g.player.position=g.city.target()
		p.tick(3)
	paid(12)
	start(13)
	p.tick(5)
	g.player.position=Vector3.ZERO
	p.tick(5)
	check(g.mode=="premiere_retry","lost car resets")
	p.retry()
	g.interact()
	for i in 320:
		g.player.position=p.sedan.position+Vector3(15,0,0)
		p.tick(.1)
		if g.city.step==2: break
	check(g.city.step==2,"tail reaches Seva")
	g.player.position=g.city.target()
	g.interact()
	paid(13)
	start(14)
	p.stage.update(10)
	check(g.mode=="premiere_retry","dance needs inputs")
	p.retry()
	g.interact()
	for i in 8:
		p.stage.update(.84 if i==0 else 1.2)
		p.stage.key([KEY_A,KEY_S,KEY_D][p.stage.STEPS[i]])
	p.stage.update(.4)
	paid(14)
	start(15)
	p.tick(54)
	check(g.mode=="premiere_retry","wet film retry")
	p.retry()
	g.interact()
	for i in [2,0,1]:
		g.player.position=p.FLOATS[i]+Vector3.DOWN*.65
		p.tick(4.)
		if i==2:
			g.save_run()
			g.load_run()
			g.resume_run()
			check(p.collected(2) and not p.floats[2].visible,"swim order and time restored")
	g.player.position=g.city.target()
	g.interact()
	paid(15)
	start(16)
	g.speed=13
	p.tick(12)
	check(g.mode=="premiere_retry","bulb breaks at sustained speed")
	p.retry()
	g.interact()
	for i in 3:
		g.player.position=g.city.target()
		p.tick(3)
	g.player.position=g.city.target()
	g.interact()
	paid(16)
	start(17)
	check(p.stage.attempts()==8,"five crew favours grant five extra takes")
	for i in 3:
		p.stage.update(acos(1.-2.*p.stage.CUES[i])/(2.15+i*.48))
		p.stage.key(KEY_E)
	check(g.mode=="premiere_choice","three focused frames unlock ending")
	var before=g.city.snapshot()
	for choice in ["rex","crew"]:
		g.city.restore(before)
		p.stage.choice()
		p.stage.finish(choice)
		p.stage.roll(3)
		check(g.mode=="premiere_credits" and p.stage.closing.text.contains("PAID" if choice=="rex" else "TANI"),"distinct ending "+choice)
		if choice=="crew": p.stage.settle()
		else: p.stage.roll(6)
		paid(17)
		g.load_run()
		check(g.city.opener==choice and g.city.earned()==4690,"saved ending "+choice)
	DirAccess.remove_absolute(g.save_path)
	g.audio_player.stop()
	g.radio.stop_lines()
	g.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(180)
	print("Premiere errors ",errors)
	quit(errors)
