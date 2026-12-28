extends SceneTree
var g
var failures:=0
func _initialize(): call_deferred("run")
func check(ok:bool,description:String):
	if not ok:
		failures+=1
		printerr("FAIL ",description)
	else: print("PASS ",description)
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("contacts-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	g.street.scooter.position=Vector3.ZERO
	check(g.job_sites.all(func(s): return not (s is Label3D) and s.position.y<.4),"all street contacts use ground markers")
	g.player.position=g.start_point(5)
	await physics_frame
	await physics_frame
	check("RAGHAV" in g.ui.target_text.text and "HERO ENTRY" in g.ui.target_text.text,"film set identifies the actor and scene")
	check(g.ui.action_btn.text=="MEET RAGHAV","single contact gets a named action")
	g.interact()
	check(g.mode=="job_offer" and g.selected_job==5,"meet Raghav without accepting")
	g.resume_run()
	g.player.position=g.start_point(3)
	g.interact()
	check(g.mode=="local_jobs","shared contact point opens choices")
	var choices:=[]
	for node in g.ui.column.get_children():
		if node is Button: choices.append(node.text)
	check(choices.any(func(s):return "REX" in s and "HISAAB" in s) and choices.any(func(s):return "RAJU" in s and "CARBON" in s),"separate contacts at the same stand")
	g.city.done=[3,7]
	g.resume_run()
	g.interact()
	check(g.mode=="job_offer" and g.selected_job==6,"last contact remains available after other stories finish")
	g.resume_run()
	g.track_destination(5)
	check(g.job_sites.all(func(s):return not s.visible),"tracking only shows the selected route")
	g.track_destination(5)
	g.route_map()
	await process_frame
	await process_frame
	var sheet=g.ui.root.get_node("MissionMap")
	var icons:=[]
	for item in sheet.entries:
		if item.get("icon") is Texture2D and item.icon not in icons: icons.append(item.icon)
	check(icons.size()==20,"each mission has its own activity symbol")
	g.radio.stop_lines()
	DirAccess.remove_absolute(g.save_path)
	g.queue_free()
	await process_frame
	quit(failures)
