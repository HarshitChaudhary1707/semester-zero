extends SceneTree
# Run with godot --headless --path game --script ../tests/delivery.gd
# The delivery ledger is isolated from the real player's checkpoint.
var failures := 0

func check(passed:bool, message:String) -> void:
	if not passed:
		failures += 1
		printerr(message)

func _initialize() -> void:
	var script = load("res://scripts/delivery.gd")
	if not script:
		quit(1)
		return
	var contract = script.new()
	check(not contract.accept(false), "An order must follow roll call")
	check(contract.accept(true), "The first shift should be available after class")
	check(not contract.collect(false), "Pickup requires Basanti")
	check(contract.collect(true), "Rider can load the handi")
	var checkpoint = contract.snapshot()
	var resumed = script.new()
	resumed.restore(checkpoint)
	check(resumed.carrying(), "Transit resumes with the pot attached")
	check(resumed.complete(true), "Customer can pay the rider")
	check(resumed.earnings()==155, "A clean run earns the fare and the tip")
	check(not resumed.complete(true) and resumed.earnings()==155, "Repeat handoff must not pay twice")
	contract.jostle(100)
	check(not contract.complete(false), "A handoff on foot cannot collect the fare")
	check(contract.complete(true) and contract.earnings()==120, "A rough run still earns the guaranteed fare")
	var legacy = script.new()
	legacy.restore({})
	check(legacy.available() and legacy.earnings()==0, "Legacy saves start with an unpaid offer")
	if failures==0: print("PASS delivery gates, both fares, migration, checkpoint and duplicate payment")
	quit(failures)
