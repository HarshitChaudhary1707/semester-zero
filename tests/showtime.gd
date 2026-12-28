extends SceneTree

var g
var failures:=0

func _initialize()->void: call_deferred("run")
func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAIL ",msg)
	if not ok: failures+=1
func frames(n:int)->void:
	for i in n: await physics_frame
func walk_to(pos:Vector3)->void:
	for i in 1800:
		var gap:Vector3=(pos-g.player.position).slide(Vector3.UP)
		if gap.length()<.65: break
		var local:=gap.normalized().rotated(Vector3.UP,-g.yaw)
		g.stick=Vector2(local.x,local.z)
		await physics_frame
	g.stick=Vector2.ZERO
	await frames(16)
	check(g.player.position.distance_to(pos)<2.8,"walked to "+str(pos))
func run()->void:
	g=load("res://campus.tscn").instantiate()
	g.save_path="user://showtime-test-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await process_frame
	g.start_game()
	check(g.mode=="intro" and g.radio.voice.playing and g.radio.music.playing,"fresh start plays the narrated opening and score")
	for i in 2: g.broadcast.update(g.broadcast.shot_time+.2)
	check(g.broadcast.intro_index==2,"opening reaches Mira’s microphone")
	g.broadcast.key_mic()
	g.broadcast.update(1.9)
	check(g.mode=="brief" and g.radio.voice.playing,"keying the mic opens voiced roll call")
	g.enter_city()
	g.take_job(g.city.FEST)
	check(g.broadcast.dark,"accepting the festival job changes the stage and light")
	await walk_to(Vector3(96,0,-48))
	g.interact()
	check(g.mode=="tuner","arcade receiver opens on foot")
	g.broadcast.lock()
	check(g.city.step==0 and g.mode=="tuner","wrong frequency leaves receiver available")
	g.broadcast.turn_dial(1)
	g.broadcast.lock()
	check(g.city.step==1 and g.mode=="run","correct ident locks")
	g.load_run()
	check(g.city.step==1 and g.city.active==g.city.FEST,"frequency checkpoint survives reload")
	await walk_to(Vector3(144,0,-48))
	await walk_to(Vector3(183,0,-48))
	g.interact()
	check(g.mode=="stage_offer","ferry stage offers two performance routes")
	g.broadcast.start_set()
	g.broadcast.update(7.0)
	check(g.mode=="offbeat" and g.city.step==1,"missing beats permits a second take")
	g.broadcast.start_chant()
	for note in [72,57,57]: g.broadcast.chant_note(note)
	check(g.mode=="chant" and g.broadcast.answer.is_empty(),"wrong chant resets just the phrase")
	for note in [57,57,72]: g.broadcast.chant_note(note)
	check(g.mode=="encore" and g.city.earned()==450,"crowd ending pays immediately")
	g.broadcast.collect()
	check(g.mode=="city_event" and not g.broadcast.dark,"receipt restores city light")
	g.resume_run()
	g.take_job(g.city.FILM)
	for index in 2:
		await walk_to(g.film.target())
		# Wait for the travelling light to come back to Mira.
		for frame in 700:
			if g.action_name()=="STRIKE POSE": break
			await physics_frame
		g.interact()
		if index==0:
			g.stick=Vector2.RIGHT
			await frames(15)
			g.stick=Vector2.ZERO
			await frames(20)
			check(g.city.step==0 and not g.film.holding,"moving during a pose calls a retake")
		for attempt in 4:
			if g.city.step!=index: break
			await walk_to(g.film.target())
			for frame in 500:
				if g.action_name()=="STRIKE POSE": break
				await physics_frame
			g.interact()
			await frames(50)
		check(g.city.step==index+1,"held film mark %d"%(index+1))
	await walk_to(Vector3(190,0,-88))
	g.interact()
	check(g.mode=="film_mic","director asks for closing line")
	g.film.poster(1)
	check(g.mode=="poster" and g.city.earned()==750 and g.film.line_choice==1,"chosen closing line and acting fee")
	g.film.finish()
	g.load_run()
	check(g.city.trailer==1 and g.MissionMap.Guide.describe(g,8).contains(g.film.SCRIPT.data.poster[1][1]),"trailer reaches Rex after reload")
	check(g.city.earned()==750 and g.city.done.size()==2,"both fees persist once")
	g.broadcast.start_intro(true)
	g.broadcast.finish_intro()
	check(g.mode=="title" and g.city.earned()==750,"intro replay skips safely with existing progress")
	# A second independent performance exercises the timed route.
	g.city.restore({})
	g.enter_city()
	g.city.restore({})
	g.take_job(g.city.FEST)
	g.city.advance()
	g.broadcast.stage_offer()
	g.broadcast.start_set()
	for beat in 4:
		g.broadcast.update(2.4 if beat==0 else .6)
		g.broadcast.tap()
		g.broadcast.tap()
	check(g.mode=="encore" and g.broadcast.hits==4 and g.city.earned()==450,"four distinct downbeats complete the live set")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	g.radio.voice.stop()
	g.radio.music.stop()
	g.radio.cue.stop()
	g.audio_player.stop()
	g.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(220)
	quit(failures)
