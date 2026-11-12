extends SceneTree
# godot --headless --path game --script ../tests/city_state.gd

var failures:=0

func check(passed:bool,message:String)->void:
	if not passed:
		failures+=1
		printerr(message)

func _initialize()->void:
	var state=load("res://scripts/city_state.gd").new()
	state.restore({})
	check(state.active==-1 and state.health==100 and state.earned()==0,"Legacy story checkpoints should open with a healthy, unpaid city.")
	check(state.start(1) and not state.start(0),"Only one radio assignment can run at a time.")
	state.advance()
	var next=load("res://scripts/city_state.gd").new()
	next.restore(state.snapshot())
	check(next.step==1 and next.crew_after,"Reload should retain the reel and its pursuing crew.")
	check(next.advance() and next.earned()==160,"The completed broadcast pays its fare.")
	check(not next.start(1) and not next.advance() and next.earned()==160,"Reloading a paid broadcast cannot pay twice.")
	check(next.start(2) and next.remaining==65,"The ferry contract starts a fresh sailing.")
	next.remaining=17
	state.restore(next.snapshot())
	check(state.remaining==17,"The ferry clock survives a checkpoint.")
	state.cancel()
	check(state.earned()==160 and state.start(2),"Withdrawal keeps earned money and permits a retry.")
	for i in 6: state.report()
	check(state.heat==5,"Patrol response is capped at five.")
	state.update_heat(8,true)
	state.update_heat(5,false)
	check(state.heat==5 and state.search>0,"An active search persists after breaking sight.")
	state.update_heat(20,false)
	check(state.heat==0,"An unsuccessful search expires.")
	if failures==0: print("PASS city contracts, payouts, legacy saves, pursuit and retry state")
	quit(failures)
