extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("pause-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	g.phone()
	await process_frame
	assert(not g.radio.voice.playing and g.ui.speakers.is_empty())
	g.settings()
	assert(g.ui.root.find_children("*","HSlider",true,false).size()>=3)
	g.phone()
	g.resume_run()
	var r=g.ui.root.get_node("Radar")
	g.yaw=-PI/2
	g.camera_update(1)
	await process_frame
	assert(r.project(g.player.position).distance_to(r.size/2)<.01)
	assert(r.project(g.player.position+Vector3.RIGHT*10).y<r.size.y/2)
	print("PASS silent pause, sliders, rotating east-up radar")
	DirAccess.remove_absolute(g.save_path)
	quit()
