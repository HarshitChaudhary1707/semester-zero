extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("street-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	g.park_at(Vector3(20,0,-48))
	var bodies:Array=[]
	bodies.append_array(g.street.cows)
	bodies.append_array(g.life.actors)
	for route in g.life.traffic: bodies.append(route.body)
	var travel:={}
	for body in bodies: travel[body]=0.
	for i in 24:
		var start:={}
		for body in bodies: start[body]=body.position
		for tick in 60: await physics_frame
		for body in bodies: travel[body]+=body.position.distance_to(start[body])
	var fails:=0
	for i in bodies.size():
		var body:Node3D=bodies[i]
		print(i," travel ",snappedf(travel[body],.1)," end ",body.position)
		if travel[body]<6: fails+=1
	DirAccess.remove_absolute(g.save_path)
	print("Stalled bodies ",fails)
	quit(fails)
