extends SceneTree

const TITLES := [
	"Proxy Lag Gayi", "Pehli Salary", "Bazaar B-Side", "Wrong Frequency",
	"Last Ferry Live", "Carbon Copy", "DJ Nahi Aaya", "Hero Entry", "Hisaab Barabar",
	"Aakhri Local", "Gumshuda Awaaz", "Jheel Ka Signal", "Pahaad Par Relay", "Raasta Saaf",
	"Meter Down", "Do Gaadi Door", "Gully Step", "Reel Overboard", "Handle With Pyaar", "Housefull"
]

var game
var failures := 0

func _initialize() -> void:
	call_deferred("exercise")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ", description)
	else:
		printerr("FAIL ", description)
		failures += 1

func directory_contract() -> void:
	var entries: Array = game.mission_directory()
	var titles: Array = []
	for entry in entries:
		titles.append(entry.title)
		check(entry.start is Vector3 and not entry.location.is_empty(), entry.title + " has a place on the map")
	check(titles == TITLES, "all twenty playable missions appear in story and radio order")
	check(entries[0].status == "Active" and entries[1].status == "Locked", "a fresh story begins with roll call and unlocks salary later")
	check(entries[5].start == entries[8].start, "Carbon Copy and Hisaab Barabar share the motor stand")

func load_old_save() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("day", "pos", Vector3(0, 0, -90))
	legacy.set_value("day", "finished", true)
	check(legacy.save(game.save_path) == OK and game.load_run(), "checkpoint from before city jobs loads")
	var entries: Array = game.mission_directory()
	check(entries[0].status == "Completed" and entries[1].status == "Available", "legacy roll call completion unlocks the salary mission")
	check(game.delivery.accept(true), "Mira takes the salary mission")
	check(game.mission_directory()[1].status == "Active", "accepted delivery appears as active")
	game.delivery.collect(true)
	game.delivery.complete(true)
	check(game.mission_directory()[1].status == "Completed", "payment marks the salary mission completed")

func exercise() -> void:
	game = load("res://campus.tscn").instantiate()
	game.save_path = OS.get_temp_dir().path_join("mission-map-%d.cfg" % Time.get_ticks_usec())
	root.add_child(game)
	await process_frame
	directory_contract()
	load_old_save()
	game.enter_city()
	game.take_job(0)
	game.city.advance()
	game.city.advance()
	game.take_job(3)
	game.phone()
	var entries: Array = game.mission_directory()
	check(entries[2].status == "Completed" and entries[5].status == "Active", "paid and active radio jobs have different statuses")
	check(not entries[5].next.is_empty(), "the active job names its next stop")
	await exercise_map()
	DirAccess.remove_absolute(game.save_path)
	game.radio.stop_lines()
	game.audio_player.stop()
	game.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(180)
	quit(failures)

func exercise_map() -> void:
	var before: Dictionary = game.city.snapshot()
	var wallet: int = game.wallet()
	var objective: Vector3 = game.objective()
	var position: Vector3 = game.player.position
	var timer: float = game.time_left
	var clicked := false
	for button in game.ui.root.find_children("*", "Button", true, false):
		if button.text.contains("MAP"):
			button.pressed.emit()
			clicked = true
			break
	check(clicked and game.mode == "map", "phone opens the mission map")
	await process_frame
	await process_frame
	var screen = game.ui.root.find_child("MissionMap", true, false)
	if not screen:
		check(false, "map view is present")
		return
	check(screen.selected == 5, "opening a map selects the active radio job")
	var scroll:ScrollContainer=screen.rows[-1].get_parent().get_parent()
	scroll.ensure_control_visible(screen.rows[-1])
	await process_frame
	check(scroll.get_global_rect().intersects(screen.rows[-1].get_global_rect()), "last mission can be reached by scrolling")
	check(screen.rows.size() == TITLES.size(), "directory has a selectable row for every mission")
	var centers: PackedVector2Array = screen.map.pin_centers()
	check(centers.size() == TITLES.size(), "map draws one activity symbol per mission")
	if centers.size() != TITLES.size():
		return
	check(centers[5].distance_to(centers[8]) > 20, "shared motor stand pins have distinct touch targets")
	for i in TITLES.size():
		screen.rows[i].pressed.emit()
		check(screen.selected == i and screen.title_label.text.contains(TITLES[i].to_upper()), "select " + TITLES[i] + " from the directory")
		check(screen.map.get_rect().size.x > 0 and Rect2(Vector2.ZERO, screen.map.size).has_point(centers[i]), "marker lies inside the map for " + TITLES[i])
	for i in TITLES.size():
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = centers[i]
		click.pressed = true
		screen.map._gui_input(click)
		check(screen.selected == i and screen.map.selected == i, "map marker selects " + TITLES[i])
	var tap := InputEventScreenTouch.new()
	tap.position = centers[1]
	tap.pressed = true
	screen.map._gui_input(tap)
	check(screen.selected == 1, "touching the salary pin displays the delivery")
	var return_button: Button
	for button in screen.find_children("*", "Button", true, false):
		if button.text == "BACK":
			return_button = button
			break
	check(return_button != null, "map provides a return to phone")
	if return_button: return_button.pressed.emit()
	check(game.mode == "phone", "Back returns to the opening phone screen")
	check(game.city.snapshot() == before and game.wallet() == wallet and game.objective() == objective, "browsing other missions preserves the job, current objective and wallet")
	check(game.player.position == position and game.time_left == timer, "browsing pauses the mission clock and player")
	game.resume_run()
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_M
	shortcut.pressed = true
	game._input(shortcut)
	check(game.mode == "map", "M opens the map from gameplay")
	game._input(shortcut)
	check(game.mode == "run", "map opened in the street returns directly to the game")
