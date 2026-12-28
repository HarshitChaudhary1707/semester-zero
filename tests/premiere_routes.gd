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
	for id in [15,12,16]:
		game.take_job(id)
		game.premiere.retry()
		game.interact()
		if id==15:
			for i in [0,1,2]:
				await walk(game.premiere.FLOATS[i],760)
				print("can ",i," ",game.player.position," ",game.city.night)
			await walk(Vector3(346,0,-49),800)
			game.interact()
		else:
			for j in 3100:
				if game.mode!="run": break
				var delta:Vector3=(game.objective()-game.player.position).slide(Vector3.UP)
				var angle:=angle_difference(game.player.rotation.y,atan2(-delta.x,-delta.z))
				var target_speed:=minf(11 if id==12 else 9,3.8+delta.length()*.32)
				if absf(angle)>.45: target_speed=4.4
				game.stick=Vector2(-clampf(angle*2.7,-1,1),-target_speed/13.5)
				if j%300==0: print(id," ",game.city.step," ",game.player.position)
				if id==16 and game.city.step==4 and delta.length()<3:
					game.stick=Vector2.ZERO
					game.ui.braking=true
					await frames(40)
					game.ui.braking=false
					game.interact()
					break
				await physics_frame
		game.stick=Vector2.ZERO
		expect(id in game.city.done,"full course %d"%id)
		print(game.mode," ",game.player.position," ",game.premiere.reason)
		if game.city.active>=0: game.withdraw_job()
		else: game.resume_run()
	DirAccess.remove_absolute(game.save_path)
	quit(failures)
