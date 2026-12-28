extends SceneTree
var g
var failures:=0
func _initialize(): call_deferred("run")
func expect(ok:bool,what:String):
	if not ok:
		failures+=1
		printerr("FAIL ",what)
	else: print("PASS ",what)
func labels():
	var result=[]
	for n in g.ui.root.find_children("*","Control",true,false):
		if n is Button or n is Label: result.append(n.text)
	return " ".join(result)
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("title-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	expect("START STORY" in labels() and "DAY 01" not in labels() and "SETTINGS" in labels(),"fresh menu")
	g.settings()
	g.controls()
	g.controls_back()
	if g.has_method("settings_back"): g.settings_back()
	expect(g.mode=="title" and not FileAccess.file_exists(g.save_path) and not g.radio.voice.playing,"settings returns silently without creating a save")
	g.enter_city()
	g.city.done=[0,1]
	g.take_job(12)
	g.save_run()
	var before=FileAccess.get_sha256(g.save_path)
	var balance=g.money.format_cash(g.wallet())
	g.city.cancel()
	g.city.done.clear()
	g.title()
	expect("CONTINUE" in labels() and "02 / 20" in labels() and balance in labels() and "METER DOWN" in labels(),"live save preview")
	g.broadcast.start_intro(true)
	g.broadcast.finish_intro()
	expect(before==FileAccess.get_sha256(g.save_path) and g.city.active==-1,"replay and preview leave save untouched")
	g.start_game()
	expect(g.city.active==12 and g.mode=="run","restore active mission")
	DirAccess.remove_absolute(g.save_path)
	quit(failures)
