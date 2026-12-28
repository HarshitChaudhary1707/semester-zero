extends SceneTree

var game
var failures:=0

func _initialize()->void: call_deferred("exercise")

func expect(ok:bool,label:String)->void:
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func frames(n:int)->void:
	for i in n: await physics_frame

func walk(point:Vector3,count:int)->void:
	for i in count:
		var delta:Vector3=point-game.player.position
		delta.y=0
		if delta.length()<.4: break
		var local:=delta.normalized().rotated(Vector3.UP,-game.yaw)
		game.stick=Vector2(local.x,local.z)
		await physics_frame
	game.stick=Vector2.ZERO
	await frames(8)

func exercise()->void:
	game=load("res://campus.tscn").instantiate()
	game.save_path=OS.get_temp_dir().path_join("region-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await process_frame
	game.enter_city()
	game.park_at(Vector3(198,0,-19))
	game.take_job(9)
	game.interact()
	game.field_answer(true)
	await walk(Vector3(346,0,-19),2200)
	expect(game.player.position.x>344,"walk through Riverside gate into Jheelpur")
	await walk(Vector3(346,0,-76),1200)
	expect(game.Region.swimming(game.player.position) and not game.player.is_on_floor(),"swim at deep recorder buoy")
	game.interact()
	expect(game.mode=="lake_sync","buoy accepts swimmer")
	if game.mode=="lake_sync":
		for i in 3: game.challenge.key(KEY_D)
		for i in 2: game.challenge.key(KEY_S)
		game.challenge.key(KEY_E)
	await walk(Vector3(346,0,-19),1200)
	expect(game.player.is_on_floor() and not game.Region.swimming(game.player.position),"walk out onto shore")
	await walk(Vector3(277,0,-19),1000)
	game.interact()
	game.field_answer(true)
	expect(9 in game.city.done,"Jheel Ka Signal pays")
	game.take_job(10)
	game.interact()
	game.field_answer(true)
	await walk(Vector3(508,0,-19),3600)
	expect(game.player.position.y>22,"climb Kaal Ridge on foot")
	await walk(Vector3(511,24,-25),160)
	game.request_jump()
	await walk(Vector3(511,24,-28),75)
	await frames(72)
	expect(game.player.is_on_floor() and game.player.position.y>=25.15,"land on relay deck")
	game.interact()
	expect(game.mode=="field_scene","relay accepts jumper")
	if game.mode=="field_scene":
		game.field_answer(true)
		await walk(Vector3(694,0,-19),2800)
		await walk(Vector3(694,0,-76),1300)
		expect(game.Region.swimming(game.player.position),"swim at Dev Tal")
		game.interact()
		game.field_answer(true)
		await walk(Vector3(694,0,-19),1300)
		await walk(Vector3(649,0,-19),800)
		game.interact()
		game.field_answer(true)
		expect(10 in game.city.done,"Devgarh bulletin pays")
	DirAccess.remove_absolute(game.save_path)
	quit(failures)
