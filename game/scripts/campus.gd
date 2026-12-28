extends Node3D

const Street = preload("res://scripts/street.gd")
const Delivery = preload("res://scripts/delivery.gd")
const Cast = preload("res://scripts/cast.gd")
const UI = preload("res://scripts/interface.gd")
const CityState=preload("res://scripts/city_state.gd")
const CityLife=preload("res://scripts/city_life.gd")
const Districts=preload("res://scripts/districts.gd")
const MissionMap=preload("res://scripts/mission_map.gd")
const SAVE := "user://campus_day.cfg"
var save_path:=SAVE
const GATE := Vector3(0,0,-104)
var street
var ui
var player := CharacterBody3D.new()
var avatar: Node3D
var camera := Camera3D.new()
var marker := Node3D.new()
var mission: Dictionary
var city:=CityState.new()
var money:=preload("res://scripts/wallet.gd").new()
var life:=CityLife.new()
var motors:=preload("res://scripts/motor_pool.gd").new()
var pursuit:=preload("res://scripts/pursuit.gd").new()
var city_mode:=false
var story_anchor:Dictionary={}
var selected_job:=0
var board_page:=0
var event_id:=""
const Region=preload("res://scripts/outer_region.gd")
var jump_requested:=false
var combat:=preload("res://scripts/roadblock.gd").new()
var landing:=0.0
var stamina:=100.0
var winded:=false
var dash_left:=0.0
var dash_dir:=Vector3.ZERO
var mode := "title"
var delivery := Delivery.new()
var driver_brake:=false
var camera_kick:=0.
var steering := 0.0
var lean := 0.0
var horizontal := Vector3.ZERO
var rider_hull := CollisionShape3D.new()
var riding := false
var finished := false
var tiffin := false
var asked := false
var attendance := 32
var aura := 0
var trust := 0
var time_left := 38.0
var speed := 0.0
var yaw := 0.0
var pitch := 0.0
var rear_camera:=false
var stick := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var brake_finger := -1
var cooldown := 0.0
var message := ""
var message_left := 0.0
var save_clock := 0.0
var bob := 0.0
var outcome := ""
var last_control := ""
var map_from_phone:=false
var map_selection:=-1
var map_places:=false
var waypoint:=-1
const ContactSite=preload("res://scripts/contact_site.gd")
var job_sites:Array[ContactSite]=[]
const PLACES:=[
	["Seva Clinic",Vector3(48,0,-21),"Old Market","FIRST AID","Restore health at the clinic."],
	["Pappu’s Kitchen",Delivery.KITCHEN,"Campus","CHAI BREAK","Stop for chai and recover stamina."],
	["Sunset Bench",Districts.BENCH,"Riverside","SIT AND LISTEN","Rest by the ferry landing."],
	["Motor Stand",Vector3(48,0,-54),"Old Market","TALK TO CREW","Meet the drivers at the stand."],
	["Ferry FM",Districts.STAGE,"Riverside","OPEN STORY MAP","Choose a story from Mira’s map."],
	["Ghat Bazaar",Vector3(277,0,-19),"Jheelpur","CALL BASANTI","Bring your scooter to the bazaar."],
	["Relay Lookout",Vector3(511,24,-24),"Kaal Ridge","TAKE A SELFIE","Open the camera at the summit."],
	["Dev Tal",Vector3(694,0,-49),"Devgarh","TAKE A SELFIE","Photograph the reservoir or walk in for a swim."]
]
var radio:=preload("res://scripts/radio_audio.gd").new()
var showdown:=preload("res://scripts/showdown.gd").new()
var premiere:=preload("res://scripts/premiere.gd").new()
var film:=preload("res://scripts/film_set.gd").new()
var broadcast:=preload("res://scripts/broadcast.gd").new()
var engine_sound:=preload("res://scripts/motor_sound.gd").new()
var audio_player := AudioStreamPlayer.new()

func _ready()->void:
	mission=JSON.parse_string(FileAccess.get_file_as_string("res://data/roll_call.json"))
	street=Street.new()
	add_child(street)
	add_child(player)
	player.collision_layer=4
	player.collision_mask=3
	avatar=street.person("314255","495044","mira")
	avatar.reparent(player,false)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.38
	capsule.height=1.78
	var col:=CollisionShape3D.new()
	col.shape=capsule
	player.add_child(col)
	col.position.y=.90
	var hull:=BoxShape3D.new()
	hull.size=Vector3(.72,.62,2.12)
	rider_hull.shape=hull
	player.add_child(rider_hull)
	rider_hull.position.y=.51
	rider_hull.disabled=true
	player.floor_snap_length=.30
	player.floor_stop_on_slope=true
	var floor_body:=StaticBody3D.new()
	var floor_shape:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(218,0.5,140)
	floor_shape.shape=slab
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	floor_body.position=Vector3(95,-0.25,-49)
	add_child(life)
	life.setup(self)
	build_sites()
	motors.setup(self)
	pursuit.setup(self)
	player.position=Vector3(0,0,4)
	add_child(camera)
	camera.current=true
	camera.fov=65
	camera.far=220
	add_child(marker)
	for i in range(2):
		street.part(marker,"cone",Vector3(0,i*0.45,0),Vector3(0.78,0.72,0.78),"ffce49",Vector3(0,0,PI))
	add_child(engine_sound)
	engine_sound.setup(self)
	add_child(audio_player)
	add_child(radio)
	add_child(combat)
	combat.setup(self)
	ui=UI.new()
	add_child(ui)
	add_child(broadcast)
	broadcast.setup(self)
	add_child(film)
	film.setup(self)
	add_child(showdown)
	showdown.setup(self)
	add_child(premiere)
	premiere.setup(self)
	camera_update(1.0)
	get_viewport().size_changed.connect(resized)
	resized()

func resized()->void:
	# Keep touch targets legible when a browser rotates to portrait.
	var pixels:=get_window().size
	var design:=Vector2i(720,900) if pixels.x<pixels.y else Vector2i(1280,720)
	if get_window().content_scale_size!=design: get_window().content_scale_size=design
	if ui==null: return
	match mode:
		"title": title()
		"run": ui.hud()
		"brief": brief()
		"phone": phone()
		"local_jobs": local_jobs()
		"settings": settings()
		"controls": controls()
		"kabir": meet_kabir()
		"kabir_reply": kabir_reply()
		"loaded": pickup_dialog()
		"roll": gate()
		"result": receipt()
		"map": route_map()
		"cheat": dialer()
		"photo": selfie()
		"replay": confirm_replay()
		"offer": salary_offer()
		"payment": payment_receipt()
		"wallet": money.open(self)
		"extras": extras()
		"board": city_board(board_page)
		"field_scene": field_scene()
		"ferry_cue","lake_sync": challenge.layout()
		"tape_edit": open_tape()
		"premiere_show": premiere.stage.draw_panel()
		"premiere_credits": premiere.stage.credits_view()
		"premiere_choice": premiere.stage.choice()
		"premiere_retry": premiere.retry_view()
		"job_offer": job_offer(selected_job)
		"city_event": event_dialog()
		"crew_deal": crew_dialog()
		"bench": bench_dialog()
		"rex": rex_dialog()
		"pawar": pawar_dialog()
		"intro": broadcast.intro_view()
		"showdown_card": showdown.card(showdown.card_id)
		"poster": film.poster_view()
		"film_mic": film.mic()
		"tuner": broadcast.render_tuner("Tani’s ident   /   LOW · LOW · HIGH")
		"stage_offer": broadcast.stage_offer()
		"live_set": broadcast.render_set()
		"chant": broadcast.render_chant()
		"offbeat": broadcast.retry_view()
		"encore": broadcast.render_encore()

func title()->void:
	mode="title"
	ui.title()

func start_game()->void:
	chime(340)
	if load_run():
		if city_mode: resume_run()
		elif delivery.active(): resume_run()
		elif delivery.earnings()>0: payment_receipt()
		elif finished: receipt()
		else: resume_run()
	else: broadcast.start_intro(false)

func brief()->void:
	mode="brief"
	ui.dialog("HOSTEL B   /   GROUP CHAT","PROXY LAG GAYI","",[["GET TO CLASS  →",resume_run]],mission.brief,mission.brief_exchange)

func controls()->void:
	if mode!="controls": last_control=mode
	mode="controls"
	ui.dialog("FIELD NOTES   /   CONTROLS","GETTING AROUND","Move with WASD or the arrow keys. Hold Shift to run. Press Space to jump or Q to dash. In Raasta Saaf, face enemies and press F to fire. Walk into either regional lake to swim. Drag to look around. E talks, boards Basanti, or drives a nearby auto or sedan. H sounds the horn. M opens the mission map. B opens the wallet. P or Esc pauses the game.",[["BACK",controls_back]],"Touch · Use the left stick to move, drag the right side to look and tap the gold action button. On Basanti, ease into turns. Hold Space or BRAKE to stop for pickup and handoff.")

func controls_back()->void:
	if last_control=="title": title()
	elif last_control=="settings": settings()
	else: phone()

func release_touches()->void:
	stick=Vector2.ZERO
	move_finger=-1
	look_finger=-1
	brake_finger=-1

func resume_run()->void:
	mode="run"
	refresh_sites()
	premiere.sync()
	combat.sync()
	street.city_light(city_mode)
	broadcast.sync_show()
	film.sync_set()
	showdown.sync()
	rider_hull.disabled=not riding
	street.pot.visible=delivery.carrying() and not city_mode
	ui.hud()
	save_run()
	if showdown.active() and not showdown.failed.is_empty(): showdown.card(showdown.failed)

const PauseMenu=preload("res://scripts/pause_menu.gd")

var settings_from_title:=false

func settings_back()->void:
	if settings_from_title: title()
	else: phone()

func settings()->void:
	if mode not in ["settings","controls"]: settings_from_title=mode=="title"
	mode="settings"
	PauseMenu.open(self,true)

func phone()->void:
	mode="phone"
	PauseMenu.open(self,false)

func wallet()->int:
	return int(mission.cash)+delivery.earnings()+city.earned()

func mission_directory()->Array[Dictionary]:
	var roll_status:="Active"
	var roll_hint:="Check in with Prof. Iyer at the clock tower."
	if finished:
		roll_status="Completed"
		roll_hint="Roll call recorded."
	elif city_mode:
		roll_status="Available"
		roll_hint="Return to Story to resume roll call."

	var salary_status:="Locked"
	var salary_hint:="Finish roll call to unlock Pappu’s shift."
	if delivery.stage==Delivery.Stage.PAID:
		salary_status="Completed"
		salary_hint="Campus Radio received the biryani."
	elif delivery.active():
		salary_status="Available" if city_mode else "Active"
		salary_hint="Return to Story to resume the delivery." if city_mode else destination_name().capitalize()
	elif finished:
		salary_status="Available"
		salary_hint="Pause and choose Pehli Salary to take the shift."

	var entries:Array[Dictionary]=[
		{"title":mission.title,"start":Vector3(0,0,4),"location":"Hostel B","status":roll_status,"next":roll_hint},
		{"title":delivery.details.title,"start":Vector3(Delivery.KITCHEN.x,0,-100),"location":"Clock Tower scooter stand","status":salary_status,"next":salary_hint}
	]
	var locations:=["Masala Chowk spice bell","Violet Arcade reel pickup","Old Market radio desk","Nagar Motor Stand","Violet Arcade receiver","Riverside film set","Nagar Motor Stand"]
	for index in city.jobs.size():
		var job:Dictionary=city.jobs[index]
		var start:=start_point(index)
		var status:="Available"
		var hint:="₹%d   •   %s"%[job.pay,job.speaker]
		if index in city.done:
			status="Completed"
			hint="Field fee received · ₹%d"%job.pay
		elif city.active==index:
			status="Active"
			hint=destination_name().capitalize()
		elif city_mode and city.active<0 and index==waypoint:
			status="Tracked"
			hint="Follow the gold route, then interact to hear the offer."
		elif city.active>=0:
			status="Locked"
			hint="Finish or leave your current mission."
		entries.append({"title":job.title,"start":start,"location":locations[index] if index<locations.size() else job.location,"status":status,"next":hint})
	return entries

func extras()->void:
	mode="extras"
	ui.dialog("PHONE   /   FREE ROAM","CAMPUS EXTRAS","Your camera roll and Basanti's old service log.",[["SELFIE CAMERA",selfie],["CHEAT DIALER",dialer],["CONTROLS",controls],["RESTART STORY",confirm_replay],["BACK",phone]])

func has_target()->bool:
	return (city.active>=0 or waypoint>=0) if city_mode else (not finished or delivery.stage!=Delivery.Stage.PAID)

func objective()->Vector3:
	if city_mode:
		if city.active<0: return waypoint_pos()
		if premiere.active(): return premiere.target()
		if city.jobs[city.active].get("requires_auto",false) and not field_vehicle_ready(): return motors.cars.rank_auto.body.position
		if showdown.active(): return showdown.target()
		if city.active==city.FILM: return film.target()
		if city.active==2 and (not riding or not motors.selected.is_empty()): return street.scooter.position
		return city.route_point()
	if finished and delivery.stage==Delivery.Stage.PAID: return Delivery.RADIO
	if delivery.active():
		if not on_basanti(): return street.scooter.position
		return Delivery.RADIO if delivery.carrying() else Delivery.KITCHEN
	return GATE

func destination_name()->String:
	if city_mode:
		if city.active<0:
			return waypoint_name()
		if premiere.active(): return premiere.label()
		if city.jobs[city.active].get("requires_auto",false) and not field_vehicle_ready(): return "BOARD AN AUTO"
		if showdown.active(): return showdown.objective()
		if city.active==2 and (not riding or not motors.selected.is_empty()): return "BOARD BASANTI"
		return city.route_label()
	if finished and delivery.available(): return "PAPPU’S NEXT SHIFT"
	if finished and delivery.stage==Delivery.Stage.PAID: return "CAMPUS RADIO • STORY MAP"
	if not delivery.active(): return "CLOCK TOWER"
	if not on_basanti(): return "BOARD BASANTI"
	return "CAMPUS RADIO" if delivery.carrying() else "PAPPU'S KITCHEN"

func route_map()->void:
	if mode!="map":
		map_from_phone=mode=="phone"
		map_places=waypoint>=city.jobs.size()
		map_selection=waypoint-city.jobs.size() if map_places else (waypoint+2 if waypoint>=0 else -1)
	mode="map"
	MissionMap.open(self)

func close_map()->void:
	if map_from_phone: phone()
	else: resume_run()

func salary_offer()->void:
	mode="offer"
	ui.dialog("PAPPU BHAIYA   /   SHIFT 01","PEHLI SALARY","",[["TAKE THE SHIFT",accept_shift],["MAYBE LATER",resume_run]],"Guaranteed ₹%d · ₹%d tip for at least %d%% intact."%[delivery.details.fare,delivery.details.tip,delivery.details.tip_condition],delivery.details.offer_exchange)

func accept_shift()->void:
	if not delivery.accept(finished): return
	motors.detach()
	# This is the explicitly offered clock-tower shift start, including the scooter.
	player.position=Vector3(Delivery.KITCHEN.x,.03,-100)
	player.rotation.y=PI
	yaw=PI
	riding=true
	stop_motion()
	street.scooter.position=player.position
	street.scooter.rotation.y=PI
	camera_update(1)
	resume_run()
	say("Follow the green awning. Brake beside Pappu's counter.")

func delivery_stop()->void:
	if not near(objective(),4.5) or not on_basanti(): return
	if absf(speed)>2.0:
		say("Slow to a stop beside the counter. Hold BRAKE or Space.")
		return
	if delivery.carrying():
		if delivery.complete(riding):
			delivery.paid_after=city.done.size()
			money.paid(self,delivery.earnings(),delivery.details.title)
			stop_motion()
			street.pot.hide()
			save_run()
			chime(790)
			payment_receipt()
	elif delivery.collect(riding):
		stop_motion()
		street.pot.show()
		save_run()
		pickup_dialog()

func pickup_dialog()->void:
	mode="loaded"
	ui.dialog("PAPPU’S KITCHEN   /   PICKUP","HANDI ON BOARD","",[["RIDE TO CAMPUS RADIO",resume_run]],"Keep at least 80% intact for the tip.",delivery.details.pickup_exchange)

func payment_receipt()->void:
	mode="payment"
	var tip:=delivery.earnings()-int(delivery.details.fare)
	ui.dialog("CAMPUS RADIO   /   PAID","FIRST PAYMENT","",[["STORY MAP",choose_city_job],["BACK TO CAMPUS",resume_run],["OPEN WALLET",money.open.bind(self)]],"Delivery ₹%d  +  tip ₹%d  =  ₹%d received\nWallet %s   ·   Biryani %d%% intact"%[delivery.details.fare,tip,delivery.earnings(),money.format_cash(wallet()),floori(delivery.condition)],delivery.details.clean_exchange if tip>0 else delivery.details.rough_exchange)

func stop_motion()->void:
	driver_brake=false
	speed=0.0
	steering=0.0
	lean=0.0
	horizontal=Vector3.ZERO
	player.velocity=Vector3.ZERO

func dialer()->void:
	mode="cheat"
	ui.dialog("PHONE   /   FREE ROAM","CHEAT DIALER","Two numbers in Basanti's old service log still pick up.",[["4040   /   CALL BASANTI",summon],["8080   /   BIG HEAD DAY",big_head],["BACK",phone]])

func summon()->void:
	street.scooter.position=player.position+Vector3(1,0,0)
	resume_run()
	say("Basanti  ·  Missed call? Main aa gayi.")
func big_head()->void:
	var head:=avatar.get_node("Head") as Node3D
	head.scale=Vector3.ONE if head.scale.x>1.1 else Vector3.ONE*1.7
	resume_run()
	say("Bunty  ·  Personal brand kaafi bada ho gaya.")

func selfie()->void:
	mode="photo"
	camera.position=player.position+Vector3(sin(player.rotation.y+0.45)*-3.5,2.3,cos(player.rotation.y+0.45)*-3.5)
	camera.look_at(player.position+Vector3.UP*1.55)
	ui.clean()
	ui.place(ui.button(ui.root,"TAKE SELFIE",take_photo,true),25,25,178,52)
	ui.place(ui.button(ui.root,"BACK",resume_run),216,25,100,52)

func take_photo()->void:
	mode="capture"
	ui.root.hide()
	await RenderingServer.frame_post_draw
	var photo:=get_viewport().get_texture().get_image()
	var path:="user://campus-selfie.png"
	var ok:=true
	if OS.has_feature("web"): JavaScriptBridge.download_buffer(photo.save_png_to_buffer(),"campus-selfie.png","image/png")
	else: ok=photo.save_png(path)==OK
	ui.root.show()
	resume_run()
	say("Selfie downloaded." if OS.has_feature("web") else ("Photo saved in your game data folder." if ok else "Photo could not be saved."))

func meet_kabir()->void:
	mode="kabir"
	ui.dialog("CANTEEN STOP   /   KABIR SETHI","TIFFIN DUTY","",[[mission.accept,carry_tiffin],[mission.decline,skip_tiffin]],"",mission.tiffin_exchange)

func carry_tiffin()->void:
	tiffin=true
	asked=true
	save_run()
	kabir_reply()

func skip_tiffin()->void:
	asked=true
	save_run()
	kabir_reply()

func kabir_reply()->void:
	mode="kabir_reply"
	ui.dialog("CANTEEN STOP   /   KABIR","TIFFIN DUTY","",[["BACK TO ROLL CALL",resume_run]],"",mission.tiffin_yes if tiffin else mission.tiffin_no)

func gate()->void:
	mode="roll"
	if time_left>0:
		ui.dialog("CLOCK TOWER   /   PROF. IYER","ROLL CALL","",[["PRESENT, SIR.",settle.bind("present")]],"",mission.on_time_exchange)
	else:
		ui.dialog("CLOCK TOWER   /   PROF. IYER","FASHIONABLY LATE","",[[mission.honest,settle.bind("makeup")],[mission.excuse,settle.bind("detention")]],"",mission.late_exchange)

func settle(result:String)->void:
	if finished: return
	outcome=result
	finished=true
	attendance=int(mission.attendance)+(2 if result=="present" else (1 if result=="makeup" else 0))
	aura+=3 if result=="present" else (1 if result=="makeup" else -1)
	trust=1 if tiffin else 0
	chime(690)
	save_run()
	receipt()

func receipt()->void:
	mode="result"
	var heading:="MARKED PRESENT" if outcome=="present" else ("HALF CREDIT" if outcome=="makeup" else "DETENTION DUTY")
	var reply:String=mission.honest if outcome=="makeup" else mission.excuse
	var exchange:Array=[]
	if outcome=="present":
		exchange.append(["Prof. Iyer","Sen, present. That's the first time today my pen has agreed with the group chat."])
	else:
		exchange.append(["Mira Sen",reply])
		exchange.append(["Prof. Iyer",str(mission[outcome])])
	if tiffin: exchange.append(["Kabir Sethi",str(mission.friend)])
	ui.dialog("ROLL CALL   /   MISSION RECEIPT",heading,"",[["MEET PAPPU  /  PEHLI SALARY",salary_offer],["EXPLORE CAMPUS",resume_run],["RESTART STORY",confirm_replay]],"Attendance 32%% → %d%%   /   Aura %+d   /   Kabir trust %+d"%[attendance,aura,trust],exchange)

func confirm_replay()->void:
	mode="replay"
	ui.dialog("STORY   /   REPLAY","ANOTHER SHOT?","Restart at Hostel B with 32% attendance. This replaces the saved run.",[["RESTART STORY",reset_game],["KEEP THIS RUN",phone]])

func reset_game()->void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	get_tree().reload_current_scene()

func near(p:Vector3,r:float)->bool:
	return Vector2(player.position.x-p.x,player.position.z-p.z).length()<r

func on_basanti()->bool:
	return riding and motors.selected.is_empty()

func vehicle_action()->String:
	if not motors.selected.is_empty(): return "PARK "+str(motors.cars[motors.selected].spec.name)
	if riding: return "GET OFF"
	var id:=motors.available_id()
	if not id.is_empty():
		var unit:Dictionary=motors.cars[id]
		if player.position.distance_to(unit.body.position)<player.position.distance_to(street.scooter.position):
			return "DRIVE "+str(unit.spec.name)
	return "RIDE BASANTI" if near(street.scooter.position,3.5) else ""

func action_name()->String:
	if premiere.active() and premiere.action()!="": return premiere.action()
	if city_mode and city.active<0:
		if waypoint>=0 and near(waypoint_pos(),3.8):
			if waypoint==city.jobs.size()+5 and riding: return vehicle_action()
			return "MEET "+short_contact(waypoint) if waypoint<city.jobs.size() else PLACES[waypoint-city.jobs.size()][3]
		var local:=nearby_jobs()
		if waypoint<0 and not riding and not local.is_empty() and (near(start_point(local[0]),1.2) or vehicle_action().is_empty()):
			return "MEET "+short_contact(local[0]) if local.size()==1 else "MEET CREW"
		if waypoint<0 and not riding and local.is_empty() and vehicle_action().is_empty():
			var place:=nearby_place()
			if place>=0: return PLACES[place][3]
	if city.diversion!="clinic" and near(Districts.CLINIC,3.6) and city.health<100: return "FIRST AID"
	if city_mode:
		if showdown.active():
			var action:=showdown.action()
			if not action.is_empty(): return action
		if city.active==city.FILM:
			var film_action:=film.action()
			if not film_action.is_empty(): return film_action
		if city.active==city.CARBON_COPY and not motors.selected.is_empty():
			if city.step==0 and near(city.target(),8): return "TAKE LEDGER"
			if city.step==3 and near(city.target(),5): return "SHOW LEDGER"
		if city.active>=0 and city.diversion=="" and near(city.target(),4.0):
			if city.jobs[city.active].has("scenes") and field_vehicle_ready() and field_terrain_ready():
				return str(city.jobs[city.active].scenes[city.step].action)
			if city.active==city.FEST and not riding: return "TUNE RECEIVER" if city.step==0 else "TAKE THE DECKS"
			if city.active==0 and not riding: return "RECORD" if not city.recording else ""
			if city.active==1: return "TAKE REEL" if city.step==0 else "GO LIVE"
			if city.active==2 and city.step==2 and riding and motors.selected.is_empty(): return "CUE STAGE"
		if not riding and city.heat==0 and not city.crew_after and near(Districts.BENCH,3):
			if player.position.distance_to(Districts.BENCH)<player.position.distance_to(street.scooter.position):
				return "SIT AND LISTEN"
		if city.active<0 and near(Districts.MARKET,2.0) and vehicle_action().is_empty(): return "STORY MAP"
		var vehicle:=vehicle_action()
		if not vehicle.is_empty(): return vehicle
		if near(Districts.MARKET,4): return "STORY MAP"
		return ""
	if finished and delivery.available() and near(GATE,6): return "TAKE PAPPU’S CALL"
	if finished and delivery.stage==Delivery.Stage.PAID and city.done.size()<city.jobs.size() and near(Delivery.RADIO,4.5): return "STORY MAP"
	if not finished and near(GATE,6): return "ROLL CALL"
	if not asked and not finished and near(street.kabir.position,4.8): return "TALK TO KABIR"
	if delivery.active() and on_basanti() and near(objective(),4.5):
		return "HAND OVER" if delivery.carrying() else "LOAD BIRYANI"
	return vehicle_action()

func interact()->void:
	if mode!="run": return
	var action:=action_name()
	if premiere.active() and action!="" and action==premiere.action():
		premiere.interact()
		return
	if city_mode and city.active<0:
		if waypoint<0:
			var place:=nearby_place()
			if place>=0 and action==PLACES[place][3]:
				visit_place(place)
				return
		if waypoint<0 and action.begins_with("MEET "):
			var local:=nearby_jobs()
			if local.size()==1 and vehicle_action().is_empty(): job_offer(local[0])
			else: local_jobs()
			return
		if waypoint>=0 and near(waypoint_pos(),3.8) and not (waypoint==city.jobs.size()+5 and riding):
			if riding and absf(speed)>2:
				say("Brake to interact.")
				return
			if waypoint<city.jobs.size(): job_offer(waypoint)
			else: visit_place(waypoint-city.jobs.size())
			return
	if city_mode and city.active>=0 and city.jobs[city.active].has("scenes") and action==city.jobs[city.active].scenes[city.step].action:
		if riding and absf(speed)>2.0: say("Brake at the marker.")
		else: field_scene()
		return
	match action:
		"HEAR REX OUT","QUESTION CHOTU","FACE MOTU","FACE REX": showdown.open_scene()
		"STRIKE POSE": film.pose()
		"SAY YOUR LINE": film.mic()
		"TUNE RECEIVER": broadcast.tuner()
		"TAKE THE DECKS": broadcast.stage_offer()
		"DRIVE AUTO","DRIVE SEDAN": motors.board(motors.available_id())
		"PARK AUTO","PARK SEDAN": motors.park()
		"TAKE LEDGER","SHOW LEDGER":
			if absf(speed)>2.1: say("Brake beside the desk first.")
			elif city.step==0: rex_dialog()
			else: pawar_dialog()
		"FIRST AID":
			city.health=100
			say("Seva Clinic · Patched up. Health restored.")
			save_run()
		"STORY MAP":
			if city_mode: city_board()
			else: choose_city_job()
		"SIT AND LISTEN":
			stamina=100
			play_field_sound(2)
			bench_dialog()
		"RECORD","TAKE REEL","GO LIVE","CUE STAGE": city_interact()
		"LOAD BIRYANI","HAND OVER": delivery_stop()
		"ROLL CALL": gate()
		"TAKE PAPPU’S CALL": salary_offer()
		"TALK TO KABIR": meet_kabir()
		"GET OFF":
			if absf(speed)>2:
				say("Brake before stepping off Basanti.")
				return
			riding=false
			rider_hull.disabled=true
			street.scooter.rotation.z=0
			stop_motion()
			var from:=player.position+Vector3.UP*.9
			for side in [1,-1]:
				var offset:Vector3=player.transform.basis.x*side*1.12
				var test:=PhysicsRayQueryParameters3D.create(from,from+offset*1.45,3,[player.get_rid()])
				if get_world_3d().direct_space_state.intersect_ray(test).is_empty():
					player.position+=offset
					break
			avatar.position=Vector3.ZERO
		"RIDE BASANTI": board_basanti()

func board_basanti()->void:
	riding=true
	rider_hull.disabled=false
	stop_motion()
	player.position=street.scooter.position
	player.rotation.y=street.scooter.rotation.y
	yaw=player.rotation.y
	say("Basanti  ·  W accelerates. A / D steer." if not ui.touch else "Basanti  ·  Push up to accelerate. Slide sideways to steer.")
	chime(210)

func say(line:String)->void:
	message=line
	message_left=3.6

func chime(hz:float)->void:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate=22050
	var frames:=2205
	var samples:=PackedByteArray()
	samples.resize(frames)
	for i in range(frames):
		var t:=float(i)/22050.0
		samples[i]=int(sin(TAU*hz*t)*exp(-t*36)*37)&255
	wav.data=samples
	audio_player.stream=wav
	audio_player.play()

func play_field_sound(stop:int,live_gap:=false)->void:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate=16000
	var data:=PackedByteArray()
	data.resize(38400 if live_gap else (32000 if stop in [2,3] else 15360))
	var chord:=[196.,246.94,293.66,392.]
	var notes:=[523.25,659.25,783.99,1046.5]
	for i in data.size():
		var t:=float(i)/wav.mix_rate
		var amplitude:float
		if stop==0:
			amplitude=(sin(TAU*693*t)+.39*sin(TAU*1580*t)+.18*sin(TAU*2910*t))*exp(-t*5.3)
		elif stop==3:
			var phase:=(t if t<1.2 else t-1.57) if live_gap else fmod(t,.94)
			var envelope:=clampf(minf(phase*10,(.65-phase)*8),0,1)
			amplitude=envelope*(sin(TAU*137*t)+.36*sin(TAU*275*t))
		elif stop==2:
			amplitude=0.0
			for string_index in chord.size():
				var phase:=t-string_index*.13
				if phase>=0:
					amplitude+=.36*sin(TAU*chord[string_index]*phase)*exp(-phase*3.0)
		else:
			var beat:=mini(3,int(t/.24))
			var local:=fmod(t,.24)
			amplitude=(sin(TAU*notes[beat]*local)+.22*sin(3*TAU*notes[beat]*local))*exp(-local*13)
		data[i]=int(amplitude*40)&255
	wav.data=data
	audio_player.stream=wav
	audio_player.play()

func _input(event:InputEvent)->void:
	if ui==null: return
	if event is InputEventKey and event.pressed and not event.echo:
		if mode=="wallet":
			if event.keycode in [KEY_B,KEY_ESCAPE,KEY_P]: money.back(self)
			get_viewport().set_input_as_handled()
			return
		if mode=="run" and event.keycode==KEY_B:
			money.open(self)
			return
		if mode=="premiere_credits":
			if event.keycode in [KEY_ESCAPE,KEY_E,KEY_SPACE]: premiere.stage.settle()
			get_viewport().set_input_as_handled()
			return
		if mode=="premiere_show":
			premiere.stage.key(event.keycode)
			get_viewport().set_input_as_handled()
			return
		if mode in ["ferry_cue","lake_sync"]:
			challenge.key(event.keycode)
			get_viewport().set_input_as_handled()
			return
		if mode=="tape_edit":
			tape.key(event.keycode)
			get_viewport().set_input_as_handled()
			return
		if mode=="live_set" and event.keycode in [KEY_E,KEY_SPACE]:
			broadcast.tap()
			get_viewport().set_input_as_handled()
			return
		if mode=="chant" and event.keycode in [KEY_1,KEY_2]:
			broadcast.chant_note(57 if event.keycode==KEY_1 else 72)
			return
		if mode=="intro" and event.keycode==KEY_E:
			broadcast.key_mic()
			return
		match event.keycode:
			KEY_P,KEY_ESCAPE:
				if mode=="map": close_map()
				elif mode=="run": phone()
				elif mode=="phone": resume_run()
				elif mode=="settings": settings_back()
				elif mode=="local_jobs": resume_run()
				elif mode=="controls": controls_back()
				elif mode=="photo": resume_run()
				return
			KEY_M:
				if mode=="map": close_map()
				elif mode in ["run","phone"]: route_map()
				return
			KEY_H: horn()
			KEY_E: interact()
			KEY_SPACE: request_jump()
			KEY_Q: dash()
			KEY_F: combat.fire()
	if mode!="run": return
	var dims:=get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and ui.touch and riding and ui.brake_button and ui.brake_button.get_global_rect().has_point(event.position):
			brake_finger=event.index
		elif event.pressed and ui.touch and event.position.x<dims.x*0.43 and event.position.y>dims.y*0.43:
			move_finger=event.index
			set_stick(event.position)
		elif event.pressed and event.position.x>dims.x*0.4 and event.position.y>90 and event.position.y<dims.y-100: look_finger=event.index
		elif not event.pressed:
			if event.index==move_finger:
				move_finger=-1
				stick=Vector2.ZERO
				if ui.joy: ui.knob.position=Vector2(43,43)
			if event.index==look_finger: look_finger=-1
			if event.index==brake_finger: brake_finger=-1
	elif event is InputEventScreenDrag:
		if event.index==move_finger: set_stick(event.position)
		elif event.index==look_finger: look(event.relative)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and not ui.touch:
		look(event.relative)

func set_stick(pos:Vector2)->void:
	if ui.joy==null: return
	stick=((pos-ui.joy.position-Vector2(66,66))/53.0).limit_length(1)
	ui.knob.position=Vector2(43,43)+stick*39
func look(delta:Vector2)->void:
	yaw-=delta.x*0.004*radio.sensitivity/100.
	pitch=clampf(pitch+delta.y*0.007*radio.sensitivity/100.,-1,1.7)

func request_jump()->void:
	if mode=="run" and not riding and player.is_on_floor() and not Region.swimming(player.position):
		jump_requested=true

func _physics_process(dt:float)->void:
	if mode!="run": return
	street.animate(dt)
	life.tick(dt)
	if mode!="run": return
	var motion:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")+stick
	motion+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	motion=motion.limit_length(1)
	cooldown=maxf(0,cooldown-dt)
	rider_hull.disabled=not riding
	var stride:=0.0
	var swim:=not riding and Region.swimming(player.position)
	var last_pos:=player.position
	if riding:
		stamina=minf(100,stamina+dt*9)
		drive(motion,dt)
		avatar.position=Vector3(0,.37,-.40) if not motors.selected.is_empty() else Vector3(0,.19,-.055)
	else:
		var running:bool=Input.is_key_pressed(KEY_SHIFT) or (ui.touch and stick.length()>.88)
		if stamina<=1.0: winded=true
		elif stamina>=20.0: winded=false
		running=running and not winded
		var desired:=Vector3(motion.x,0,motion.y).rotated(Vector3.UP,yaw)*(7.7 if running else 4.8)
		if swim:
			dash_left=0
			desired=Vector3(motion.x,0,motion.y).rotated(Vector3.UP,yaw)*3.0
			horizontal=horizontal.move_toward(desired,dt*8)
		elif dash_left>0:
			dash_left=maxf(0,dash_left-dt)
			horizontal=dash_dir*11.5
		else: horizontal=horizontal.move_toward(desired,dt*(32 if player.is_on_floor() else 8))
		stamina=clampf(stamina+(-4.2 if running and motion.length()>.2 else 9.0)*dt,0,100)
		if horizontal.length()>.15:
			player.rotation.y=lerp_angle(player.rotation.y,atan2(-horizontal.x,-horizontal.z),minf(1,dt*12))
		bob+=horizontal.length()*dt*2.45
		stride=sin(bob)*minf(horizontal.length()/7.5,.8)
		avatar.position=Vector3(0,absf(stride)*.032,0)
	player.velocity.x=horizontal.x
	player.velocity.z=horizontal.z
	player.velocity.y=-.5 if player.is_on_floor() else player.velocity.y-9.8*dt
	if swim:
		var depth_error:=Region.WATER_Y-.76+.065*sin(bob)-player.position.y
		player.velocity.y=clampf(player.velocity.y+(32*depth_error-8*player.velocity.y)*dt,-3,3)
	elif jump_requested and not riding and player.is_on_floor(): player.velocity.y=6.4
	jump_requested=false
	var fall_speed:=-player.velocity.y
	player.move_and_slide()
	landing=maxf(0,landing-dt*3.8)
	if player.is_on_floor() and fall_speed>4 and not swim and not riding:
		landing=1
		if fall_speed>10:
			hurt((fall_speed-10)*7)
			if mode!="run": return
	if riding and Region.lake_radius(player.position)<1.04 and Region.lake_radius(player.position)<Region.lake_radius(last_pos):
		player.position=last_pos
		speed=0
		horizontal=Vector3.ZERO
		say("Park on the shore and swim out.")
	for index in range(player.get_slide_collision_count()):
		var contact:=player.get_slide_collision(index)
		if absf(contact.get_normal().y)>.65: continue
		var obstacle:=contact.get_collider() as Node
		var n:=contact.get_normal().slide(Vector3.UP).normalized()
		var other:=contact.get_collider_velocity().slide(Vector3.UP).limit_length(22.)
		var impact:=maxf(0.,-(horizontal-other).dot(n))
		if riding: resolve_vehicle_contact(n,other)
		if impact>1.1 and cooldown<=0:
			if obstacle and obstacle.is_in_group("pedestrian"):
				obstacle.startle(player.position,impact)
				if riding and impact>3.5: life.report_incident()
			elif riding and impact>4.8 and obstacle and obstacle!=showdown.chotu and obstacle!=showdown.motu and (obstacle.is_in_group("traffic") or obstacle.is_in_group("patrol_car")): life.report_incident()
			if riding and impact>4.0: hurt(minf(27,impact*1.8))
			if mode!="run": return
			bump("Mira  ·  Even the cow has right of way." if obstacle and obstacle.is_in_group("cow") else "Mira  ·  Okay. That sound stays off the radio.",impact)
		if not riding: horizontal=horizontal.slide(n)
	if not motors.selected.is_empty():
		var body:AnimatableBody3D=motors.cars[motors.selected].body
		body.position=player.position
		var normal:=player.transform.basis.transposed()*player.get_floor_normal() if player.is_on_floor() else Vector3.UP
		var pitch_angle:=lerpf(body.rotation.x,atan2(normal.z,normal.y),minf(1,dt*11))
		var bank:=lerp_angle(body.rotation.z,-atan2(normal.x,normal.y),1.-exp(-dt*10))
		body.rotation=Vector3(pitch_angle,player.rotation.y,bank)
		avatar.rotation=Vector3(pitch_angle,0,bank+body.get_node("RunningGear").shell.rotation.z)
	elif riding:
		street.scooter.position=player.position
		var local_normal:=player.transform.basis.transposed()*player.get_floor_normal() if player.is_on_floor() else Vector3.UP
		var incline:=lerpf(street.scooter.rotation.x,atan2(local_normal.z,local_normal.y),minf(1,dt*11))
		street.scooter.rotation=Vector3(incline,player.rotation.y,lean)
		avatar.rotation.x=incline
		avatar.rotation.z=lean
	else: avatar.rotation=Vector3(-.85 if swim else 0.,0,0)
	Cast.pose(avatar,stride,riding,lean)
	if riding:
		var torso:Node3D=avatar.get_node("Torso")
		torso.rotation.y=steering*.54
		torso.rotation.x=-.10-(.14 if driver_brake and speed>1 else .045*absf(speed)/14.)
		for side in [-1,1]:
			var arm:Node3D=torso.get_node("LeftArm" if side<0 else "RightArm")
			arm.rotation.x+=side*steering*.49
			arm.get_node("Forearm").rotation.x-=side*steering*.38
	else: avatar.get_node("Torso").rotation.y=0
	if not riding:
		var airborne:=not player.is_on_floor() and not swim
		var lift:=clampf(player.velocity.y/6.4,-1,1)
		avatar.position.y+=.15 if swim else -.17*landing
		avatar.get_node("Torso").rotation.x=-.16*minf(1,horizontal.length()/7)-landing*.32
		for side:int in [-1,1]:
			var leg:Node3D=avatar.get_node("LeftLeg" if side<0 else "RightLeg")
			var arm:Node3D=avatar.get_node("Torso/LeftArm" if side<0 else "Torso/RightArm")
			arm.rotation.z=side*(.9-.55*lift) if airborne else 0.
			if airborne:
				leg.rotation.x=.42+side*.46*lift
				leg.get_node("Shin").rotation.x=-.7-.38*lift
			elif swim: leg.rotation.x=side*.26*sin(street.time*6)
			else:
				leg.rotation.x+=landing*.53
				leg.get_node("Shin").rotation.x-=landing*.94
				arm.get_node("Forearm").rotation.x+=.75*absf(stride)
	if swim:
		var sweep:float=street.time*2.8
		for side:int in [-1,1]:
			var arm:Node3D=avatar.get_node("Torso/LeftArm" if side<0 else "Torso/RightArm")
			arm.rotation.x=.8+side*sin(sweep)*1.15
			arm.get_node("Forearm").rotation.x=.52+side*cos(sweep)*.38
	if not motors.selected.is_empty(): avatar.get_node("Head/Helmet").hide()
	combat.tick(dt)
	if mode!="run": return
	if city_mode: tick_job(dt)
	if mode!="run": return
	if not city_mode and not finished:
		var past:=time_left
		time_left=maxf(0,time_left-dt)
		if past>0 and time_left==0: say("Last bell! Iyer is still at the tower. Go explain.")
	marker.visible=has_target()
	marker.position=objective()+Vector3(0,3.3+sin(street.time*2.6)*0.24,0)
	camera_update(dt)
	message_left=maxf(0,message_left-dt)
	ui.timer_text.text=("%02d s"%ceili(time_left)) if not finished and not city_mode else ""
	if city_mode and (city.active==2 or (city.diversion=="pass" and city.gate_index>0)): ui.timer_text.text="%02d s"%ceili(city.remaining)
	if has_target():
		ui.target_text.text="%s   ·   %d m"%[destination_name(),roundi(player.position.distance_to(objective()))]
	elif city_mode: ui.target_text.text=contact_hint()
	else: ui.target_text.text="ATTENDANCE %d%%"%attendance
	ui.ride_text.visible=riding
	if riding:
		ui.ride_text.text="%s   %02d km/h"%["BASANTI" if motors.selected.is_empty() else motors.cars[motors.selected].spec.name,roundi(absf(speed)*3.6)]
		if delivery.carrying() and not city_mode and on_basanti(): ui.ride_text.text+="   /   BIRYANI %d%%"%floori(delivery.condition)
	if ui.jump_button: ui.jump_button.visible=not riding and not swim

	if ui.horn_button: ui.horn_button.visible=riding
	if ui.rear_button: ui.rear_button.visible=riding
	if ui.brake_button: ui.brake_button.text="BRAKE" if riding else "DASH"
	ui.update_vitals(city.health,stamina,dt)
	ui.area_text.text=("SWIMMING   /   " if swim else "")+Districts.name_at(player.position)
	ui.notice.text="LOOP CREW   ·   RUN!" if city.crew_after else ""
	if city.heat>0:
		var status:="IN PURSUIT" if life.tracked else "SEARCH %ds"%ceili(city.search)
		ui.notice.text="PATROL %d/%d   ·   %s"%[city.heat,city.MAX_HEAT,status]
	if pursuit.running:
		ui.notice.text="PATROL CAR   %dm     REX’S MEN   %dm"%[roundi(player.position.distance_to(pursuit.units[0].body.position)),roundi(player.position.distance_to(pursuit.units[1].body.position))]
		if pursuit.stopped>.3: ui.notice.text="PULL-OVER   %.1f s"%maxf(0,3.6-pursuit.stopped)
	if premiere.active() and premiere.status()!="": ui.notice.text=premiere.status()
	if showdown.active() and city.step in [1,2]: ui.notice.text=showdown.status()
	if combat.active() and combat.alive()>0:
		ui.notice.text="PARK TO FIGHT" if riding else ("RELOADING" if combat.rounds==0 else "F • FIRE   %d/8     GUARDS %d"%[combat.rounds,combat.alive()])
	if city.diversion=="pass":
		ui.notice.text="BEAT THE RED JEEP   /   FOLLOW GOLD" if riding else "FIND A VEHICLE"
	if city.diversion=="clinic" and near(city.route_point(),9): ui.notice.text="BRAKE AT THE CLINIC"
	if ui.fire_button: ui.fire_button.visible=combat.pistol.visible
	if city_mode and city.recording: ui.target_text.text="RECORDING   %.1f / 2.0 s"%city.sample
	ui.tip_text.text=message if message_left>0 else ("Deliver Kabir's tiffin to the tower." if tiffin and not finished and not city_mode else "")
	var act:=action_name()
	ui.action_btn.visible=not act.is_empty()
	ui.action_btn.text=act
	save_clock+=dt
	if save_clock>=3:
		save_clock=0
		save_run()

func drive(motion:Vector2,dt:float)->void:
	var spec:Dictionary={} if motors.selected.is_empty() else motors.cars[motors.selected].spec
	var previous:=speed
	var brake:bool=Input.is_key_pressed(KEY_SPACE) or ui.braking or brake_finger!=-1
	var throttle:float=-motion.y
	var opposing:=throttle*speed<-.12
	driver_brake=brake or opposing
	var limit:=float(spec.get("limit",13.5))
	var ratio:=clampf(absf(speed)/limit,0.,1.)
	var grounded:=player.is_on_floor()
	if grounded:
		var normal:=player.get_floor_normal()
		var slope:=normal.dot(-player.transform.basis.z)
		if brake: speed=move_toward(speed,0,dt*float(spec.get("brake",10.5)))
		elif absf(throttle)<.05:
			speed=move_toward(speed,0,dt*(1.1+.024*speed*speed))
			if absf(speed)>.3: speed+=dt*4.2*slope
		else:
			var torque:=float(spec.get("accel",4.8))*(1.13-.4*ratio*ratio)
			var target:=throttle*(limit if throttle>0 else 3.6)
			if opposing: target=0
			var rate:=9.3 if opposing else maxf(1.8,torque+signf(throttle)*4.2*slope)
			speed=move_toward(speed,target,dt*rate)
	var angle:=lerpf(float(spec.get("turn",.55)),.19,ratio)
	var steer_rate:=float(spec.get("response",2.05))
	if absf(motion.x)<.05 or steering*motion.x>0: steer_rate*=1.44
	steering=move_toward(steering,-motion.x*angle,dt*steer_rate)
	var grip:=float(spec.get("grip",9.7))
	if brake: grip*=.77
	var max_yaw:=grip/maxf(1.,absf(speed))
	var yaw_rate:=clampf(speed*tan(steering)/float(spec.get("wheelbase",1.72)),-max_yaw,max_yaw) if grounded else 0.
	player.rotation.y+=yaw_rate*dt
	var acceleration:=(speed-previous)/dt
	var lateral:=speed*yaw_rate
	lean=lerpf(lean,clampf(atan2(lateral,9.8),-.39,.39)*(1.0 if spec.is_empty() else -.13),1.-exp(-dt*8))
	if grounded:
		var forward:Vector3=-player.transform.basis.z
		var right:Vector3=player.transform.basis.x
		var slip:=horizontal.dot(right)*exp(-dt*lerpf(17.,grip,ratio))
		horizontal=forward*speed+right*slip*minf(1.,absf(speed)*.7)
	if delivery.carrying() and not city_mode and on_basanti():
		var strain:=maxf(0,absf(lateral)-4.8)*.8+maxf(0,absf(acceleration)-8.5)*.8
		if absf(player.position.z+51.8)<1.2: strain+=maxf(0,absf(speed)-6)*5.5
		delivery.jostle(strain*dt)
		street.pot.rotation.z=lerpf(street.pot.rotation.z,lean*.48,minf(1,dt*5))
	if absf(speed)>.35 and look_finger==-1 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw=lerp_angle(yaw,player.rotation.y,1-exp(-dt*3.2))

func resolve_vehicle_contact(n:Vector3,other:Vector3)->void:
	# Resolve the closing component in the other vehicle's frame. A scrape
	# should preserve tangential speed even while damage is on cooldown.
	var closing:float=-(horizontal-other).dot(n)
	if closing<=0: return
	var bounce:=.12 if closing>3. else 0.
	horizontal+=n*closing*(1.+bounce)
	var tangent:=horizontal.slide(n)
	horizontal-=tangent.limit_length(.14*closing)
	speed=clampf(horizontal.dot(-player.transform.basis.z),-3.6,18.)

func bump(line:String,impact:float)->void:
	cooldown=1.6
	if riding:
		camera_kick=minf(.25,impact*.017)
		if not motors.selected.is_empty():
			motors.cars[motors.selected].body.get_node("RunningGear").bounce_v=-minf(1.,impact*.065)
	if not city_mode and on_basanti(): delivery.jostle(minf(30,impact*2.7))
	aura=maxi(-9,aura-1)
	say(line)
	if riding: engine_sound.impact(impact)
	else: chime(134)

func camera_update(dt:float)->void:
	var rear:bool=riding and ui!=null and (Input.is_key_pressed(KEY_C) or ui.looking_back)
	var angle:=player.rotation.y+PI if rear else yaw
	var offset:=Vector3(0,2.9+pitch,4.95 if not riding else 5.9).rotated(Vector3.UP,angle)
	if not motors.selected.is_empty(): offset*=1.28
	var fast:=smoothstep(3.,18.,absf(speed)) if riding else 0.
	camera.fov=lerpf(camera.fov,65.+fast*6.,1.-exp(-dt*4.))
	camera_kick=move_toward(camera_kick,0,dt*.85)
	offset.y+=fast*.28+camera_kick*sin(camera_kick*54.)
	var dest:=player.position+offset
	var focus:=player.position+Vector3.UP*1.35
	var query:=PhysicsRayQueryParameters3D.create(focus,dest,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): dest=hit.position+(focus-hit.position).normalized()*.25
	camera.position=dest if rear!=rear_camera else camera.position.lerp(dest,minf(1,dt*9))
	rear_camera=rear
	camera.look_at(player.position+Vector3.UP*1.17-Vector3.BACK.rotated(Vector3.UP,angle)*(1.25+fast*.92))

func save_run()->void:
	var cfg:=ConfigFile.new()
	var snapshot:={"job_count":city.jobs.size(),"waypoint":waypoint,"pos":player.position,"heading":player.rotation.y,"scooter":street.scooter.position,"scooter_heading":street.scooter.rotation.y,"riding":riding,"remaining":time_left,"tiffin":tiffin,"asked":asked,"finished":finished,"attendance":attendance,"aura":aura,"trust":trust,"outcome":outcome,"delivery":delivery.snapshot(),"city":city.snapshot(),"fleet":motors.snapshot(),"chase":pursuit.snapshot(),"showdown":showdown.snapshot(),"stamina":stamina,"winded":winded,"city_mode":city_mode,"story_anchor":story_anchor}
	for key in snapshot: cfg.set_value("day",key,snapshot[key])
	var pending:=save_path+".tmp"
	var error:=cfg.save(pending)
	if error==OK:
		error=DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(save_path))
	if error!=OK: push_warning("Could not save the Campus checkpoint: "+error_string(error))

func load_run()->bool:
	var cfg:=ConfigFile.new()
	if cfg.load(save_path)!=OK or not cfg.has_section_key("day","pos"): return false
	player.position=cfg.get_value("day","pos")
	player.rotation.y=cfg.get_value("day","heading",0.0)
	yaw=player.rotation.y
	street.scooter.position=cfg.get_value("day","scooter",Vector3(1.8,0,4))
	street.scooter.rotation.y=cfg.get_value("day","scooter_heading",0.0)
	riding=cfg.get_value("day","riding",false)
	time_left=cfg.get_value("day","remaining",38.0)
	for key in ["tiffin","asked","finished","attendance","aura","trust","outcome"]:
		set(key,cfg.get_value("day",key,get(key)))
	city.restore(cfg.get_value("day","city",{}))
	stamina=clampf(float(cfg.get_value("day","stamina",100.0)),0,100)
	winded=cfg.get_value("day","winded",false)
	city_mode=cfg.get_value("day","city_mode",false)
	waypoint=int(cfg.get_value("day","waypoint",-1))
	var old_count:int=cfg.get_value("day","job_count",12)
	if waypoint>=old_count: waypoint+=city.jobs.size()-old_count
	if not city_mode or city.active>=0 or waypoint in city.done or waypoint<0 or waypoint>=city.jobs.size()+PLACES.size(): waypoint=-1
	refresh_sites()
	story_anchor=cfg.get_value("day","story_anchor",{})
	showdown.clear()
	motors.restore(cfg.get_value("day","fleet",{}))
	motors.show_crew(city.active==city.CARBON_COPY and city.step==0)
	if city.chase_active(): pursuit.begin(cfg.get_value("day","chase",[]))
	else: pursuit.end()
	showdown.restore(cfg.get_value("day","showdown",{}))
	delivery.restore(cfg.get_value("day","delivery",{}))
	money.reset(wallet())
	rider_hull.disabled=not riding
	street.pot.visible=delivery.carrying() and not city_mode
	life.last_seen=player.position
	life.dispatch(player.position)
	if city.crew_after: life.release_crew()
	camera_update(1)
	return true

func enter_city(keep_location:=false)->void:
	if mode=="title": load_run()
	if not city_mode:
		story_anchor={"pos":player.position,"heading":player.rotation.y,"bike":street.scooter.position,"bike_yaw":street.scooter.rotation.y,"mounted":riding,"driver":motors.selected}
		city_mode=true
		if not keep_location: park_at(Districts.MARKET+Vector3(0,0,2.2))
	resume_run()
	say("Old Market · P pauses the game. M opens the map.")

func park_at(point:Vector3)->void:
	motors.detach()
	stop_motion()
	dash_left=0
	riding=false
	player.position=point+Vector3.UP*.08
	player.rotation.y=0
	yaw=0
	pitch=0
	street.scooter.position=point+Vector3(1.65,.02,.35)
	street.scooter.rotation=Vector3.ZERO
	avatar.position=Vector3.ZERO
	camera_update(1)

func return_to_story()->void:
	if city.active>=0 or city.heat>0:
		resume_run()
		say("Finish your assignment and clear the patrol alert first.")
		return
	motors.detach()
	city_mode=false
	waypoint=-1
	stop_motion()
	player.position=story_anchor.get("pos",Vector3(0,0,4))
	player.rotation.y=story_anchor.get("heading",0.0)
	yaw=player.rotation.y
	street.scooter.position=story_anchor.get("bike",Vector3(1.8,0,4))
	street.scooter.rotation=Vector3(0,story_anchor.get("bike_yaw",0.0),0)
	riding=story_anchor.get("mounted",false)
	var driver:String=story_anchor.get("driver","")
	if riding and motors.cars.has(driver):
		riding=false
		var body:AnimatableBody3D=motors.cars[driver].body
		body.position=player.position
		body.rotation.y=player.rotation.y
		motors.board(driver)
	camera_update(1)
	resume_run()
	if not finished and time_left>=37.99: brief()

func choose_city_job()->void:
	if not city_mode: enter_city()
	route_map()

func city_board(_page:int=0)->void:
	if city.active<0:
		map_from_phone=mode=="phone"
		map_places=false
		map_selection=selected_job+2 if mode=="job_offer" else -1
		mode="map"
		MissionMap.open(self)
		return
	mode="board"
	var job:Dictionary=city.jobs[city.active]
	ui.dialog("CURRENT MISSION",job.title.to_upper(),city.objective_name(),[["CONTINUE MISSION",resume_run],["LEAVE MISSION",city_event.bind("withdraw")]],"Wallet ₹%d"%wallet())

func job_offer(index:int)->void:
	mode="job_offer"
	selected_job=index
	var job:Dictionary=city.jobs[index]
	ui.dialog(job.speaker.to_upper()+"   /   NOVA NAGAR",str(job.title).to_upper(),"",[["START MISSION",take_job.bind(index)],["BACK TO STREET",resume_run],["STORY MAP",city_board]],"Payment ₹%d"%job.pay,[[job.speaker,job.offer],["Mira Sen",job.reply]])

func take_job(index:int)->void:
	if not city.start(index): return
	waypoint=-1
	if index in [city.CARBON_COPY,city.SHOWDOWN]:
		motors.show_crew(true)
		if motors.selected.is_empty():
			var stand_car:Dictionary=motors.cars.rank_auto
			stand_car.body.position=motors.RANK_AUTO
			stand_car.body.rotation=Vector3.ZERO
			stand_car.dirty=true
	if index==2:
		park_at(Districts.MARKET)
		riding=true
		player.position=street.scooter.position
	resume_run()
	var briefs:=["Dismount at the spice bell. Record two seconds of clean sound.","The reel is outside Violet Arcade. Look for the gold marker.","The ferry is boarding. Ride through both gold relay gates.","Drive an auto or sedan to Rex at the Old Market motor stand.","Blackout at Ferry FM. Dismount at Violet Arcade to tune the backup receiver.","Raghav is filming beyond the ferry stage. Dismount and find the gold light.","Meet Rex at the Old Market stand on Basanti, in an auto, or in a sedan."]
	say(briefs[index] if index<briefs.size() else str(city.jobs[index].brief))
	if index==city.FILM: radio.speak([film.SCRIPT.data.action])

func field_terrain_ready()->bool:
	if combat.active() and combat.alive()>0: return false
	var scene:Dictionary=city.jobs[city.active].scenes[city.step]
	if scene.get("swim",false): return not riding and Region.swimming(player.position)
	if scene.get("deck",false): return not riding and player.is_on_floor() and player.position.y>=25.15 and near(city.target(),2)
	return true

func field_vehicle_ready()->bool:
	if not city.jobs[city.active].get("requires_auto",false): return true
	return not motors.selected.is_empty() and motors.cars[motors.selected].spec.name=="AUTO"

const VOICE_CUES=preload("res://data/voice_cues.json")
var challenge:Control
var tape:Control

func open_recorder(next_mode:String)->void:
	mode=next_mode
	ui.clean()
	challenge=preload("res://scripts/field_recorder.gd").new()
	ui.root.add_child(challenge)
	challenge.setup(self)

func open_tape()->void:
	var retained:Array=tape.keep if mode=="tape_edit" and is_instance_valid(tape) else [true,true,true]
	mode="tape_edit"
	ui.clean()
	tape=preload("res://scripts/tape_edit.gd").new()
	tape.keep=retained
	ui.root.add_child(tape)
	tape.setup(self)

func field_scene(feedback:String="")->void:
	mode="field_scene"
	var job:Dictionary=city.jobs[city.active]
	var scene:Dictionary=job.scenes[city.step]
	var choices:Array=[]
	if city.active==9 and city.step==1:
		open_recorder("lake_sync")
		return
	if scene.get("ferry_tape",false):
		open_tape()
		return
	for answer in scene.answers:
		var decision:String=scene.get("routes",{}).get(answer,"")
		if scene.get("verdict",false): decision="union" if answer=="FILE WITH THE UNION" else "broadcast"
		choices.append([answer,field_answer.bind(bool(scene.answers[answer]),decision)])
	choices.append(["BACK TO STREET",resume_run])
	var body:String=scene.body
	if city.active==9 and city.step==0:
		if city.tape_release=="film": body="A projectionist heard Rex’s order at Raghav’s screening. He hands Mira a case. "+body
		elif city.tape_release=="radio": body="A boatman called Tani after the broadcast. ‘Buoy pe recording hai. Jaldi karo.’ "+body
	if city.active==7 and city.step==2 and city.helped_family:
		body="The girl takes a breath and smiles. ‘Didi, ab meter chala lo.’ Her father hands over two ferry tickets. Same serial number. Two charges."
	if city.active==7 and city.step==0:
		if city.rex_verdict=="refund": body="Raju opens Rex’s signed refund list. "+body
		elif city.rex_verdict=="onair": body="A caller from Rex’s broadcast has sent in a booking. "+body
	ui.dialog(job.title.to_upper(),scene.action,body,choices,feedback)
	if not feedback.is_empty(): return
	if city.active==7 and city.step==2 and city.helped_family: radio.speak([VOICE_CUES.data.clinic])
	elif city.active==9 and city.step==0 and city.tape_release=="radio": radio.speak([VOICE_CUES.data.boat])
	elif scene.has("voice"): radio.speak([scene.voice])


func field_answer(correct:bool,decision:="")->void:
	if mode!="field_scene": return
	if not correct:
		field_scene(city.jobs[city.active].scenes[city.step].hint)
		return
	if city.jobs[city.active].scenes[city.step].get("verdict",false):
		city.report_choice=decision if decision=="union" else "broadcast"
	if decision in ["radio","film"]: city.tape_release=decision
	if decision in ["pass","clinic"]: city.diversion=decision
	resume_run()
	advance_job()
	if decision=="pass": say("Bring a vehicle to Kaal Pass. The clock starts at the first marker.")
	if decision=="clinic": say("Stop the auto outside Seva Clinic for the inhaler.")

func city_interact()->void:
	if city.active<0 or not near(city.target(),4): return
	if city.active==0:
		if riding: return
		city.recording=true
		city.sample=0
		say("Stay still while Mira records.")
		play_field_sound(city.step)
		return
	if riding and absf(speed)>2.5:
		say("Brake to make the handoff.")
		return
	if city.active==2 and city.step==2:
		open_recorder("ferry_cue")
		return
	if city.active==1 and city.step==1 and city.crew_after:
		crew_dialog()
		return
	advance_job()

func rex_dialog()->void:
	mode="rex"
	ui.dialog("NAGAR MOTOR STAND   /   DISPUTED FARE","REX WANTS HIS COPY","",[["DRIVE WITH THE LEDGER",start_chase],["LEAVE IT HERE",resume_run]],"Get both reader stamps, then stop at Pawar’s desk.",[["Rex","That ledger is company property. Chotu, Motu, follow the meter. I’ll handle the complaint."],["Raju","Mira, take my carbon copy. Watch for the patrol lights behind you."]])

func start_chase()->void:
	if mode!="rex" or city.active!=city.CARBON_COPY or city.step!=0 or motors.selected.is_empty(): return
	city.advance()
	life.report_incident()
	motors.show_crew(false)
	pursuit.begin()
	resume_run()
	say("Pawar is behind you. Drive through the Market reader.")

func pawar_dialog()->void:
	mode="pawar"
	ui.dialog("NAGAR PATROL   /   TWO STAMPS","WHO OWNS THE STAND?","",[["HAND OVER THE LEDGER",close_case]],"Both witness stamps verified.",[["Rex","Constable, surely a gentleman’s word is enough."],["Constable Pawar","Both meters say Raju. Your men even signed for the carbon paper."]])

func close_case()->void:
	if mode!="pawar" or not city.chase_active() or city.step!=3: return
	end_case()
	advance_job()

func end_case()->void:
	motors.show_crew(false)
	pursuit.end()
	city.heat=0
	city.search=0
	life.dispatch(player.position)

func bench_dialog()->void:
	mode="bench"
	ui.dialog("RIVERSIDE   /   FIELD NOTES","THE SUNSET BENCH","",[["GET BACK UP",resume_run]],"Stamina restored.",[["Mira Sen","Every time the ferry comes in, that guitarist plays the same four notes. Today the last one lands with the horn."]])

func crew_dialog()->void:
	mode="crew_deal"
	ui.dialog("FERRY FM   /   SOUND CHECK","OPEN MIC TRUCE","",[["GIVE THEM TEN SECONDS",air_truce],["KEEP THE MIC",resume_run]],"The stage is live.",[["Campus Radio","Loop Crew followed you to the mic. They want ten seconds on air for their station ID."],["Mira Sen","Ten seconds. And I get the last word."]])

func air_truce()->void:
	if mode!="crew_deal" or city.active!=1 or city.step!=1 or not near(Districts.STAGE,4): return
	city.crew_after=false
	advance_job()

func advance_job()->void:
	selected_job=city.active
	if city.advance():
		money.paid(self,city.jobs[selected_job].pay,city.jobs[selected_job].title)
		chime(820)
		city_event("complete")
		return
	if city.crew_after:
		life.release_crew()
		say("Loop Crew! Get the reel to Ferry FM. Sprint or dash on foot.")
	else:
		chime(535)
		say("Next stop · "+city.objective_name().capitalize())
	save_run()

func tick_diversion(dt:float)->void:
	if city.diversion=="clinic":
		if field_vehicle_ready() and near(city.route_point(),5) and absf(speed)<1.5:
			city.health=100
			city.helped_family=true
			city.diversion=""
			say("Inhaler collected. Health restored. Take the family to Riverside.")
			save_run()
		return
	if city.diversion!="pass": return
	if city.gate_index>0:
		city.remaining=maxf(0,city.remaining-dt)
		if city.remaining<=0:
			city.diversion=""
			say("Pawar • Jeep nikal gayi. Teen log hain depot pe.")
			save_run()
			return
	if not riding or not near(city.route_point(),6): return
	if city.gate_index==0: city.remaining=24
	city.gate_index+=1
	chime(740)
	if city.gate_index==city.GATES.size():
		city.diversion=""
		city.remaining=0
		combat.intercept_backup()
		say("Pawar • Jeep rok li. Ab do hi hain. Driver ko nikaal.")
	save_run()

func tick_job(dt:float)->void:
	if premiere.active():
		premiere.tick(dt)
		return
	if city.diversion!="": tick_diversion(dt)
	if showdown.active(): showdown.tick(dt)
	if city.active==city.FILM: film.tick(dt)
	if city.active==0 and city.recording:
		if riding or horizontal.length()>.32 or not near(city.target(),4):
			city.recording=false
			city.sample=0
			say("Too much handling noise. Stop and record again.")
		else:
			city.sample+=dt
			if city.sample>=2: advance_job()
	elif city.active==2:
		city.remaining-=dt
		if city.remaining<=0:
			city.cancel()
			city_event("ferry")
		elif city.step<2 and riding and motors.selected.is_empty() and near(city.target(),4): advance_job()
	elif city.chase_active() and city.step in [1,2] and not motors.selected.is_empty() and near(city.target(),5):
		advance_job()
		chime(665)
		say("Reader stamped the carbon copy. Next stop · "+city.objective_name().capitalize())

func horn()->void:
	if mode!="run" or not riding: return
	life.honk(player.position)
	chime(240 if motors.selected.is_empty() else 305)

func _process(dt:float)->void:
	if mode in ["ferry_cue","lake_sync"]: challenge.tick(dt)
	if mode=="run" and money.amount>0:
		if not money.sounded:
			money.sounded=true
			radio.motif([76,83])
		money.tick(dt)
	if mode=="premiere_show": premiere.stage.update(dt)
	elif mode=="premiere_credits": premiere.stage.roll(dt)
	if broadcast.game!=null: broadcast.update(dt)
	if pursuit.running: pursuit.siren.stream_paused=mode!="run"

func dash()->void:
	if Region.swimming(player.position) or not player.is_on_floor(): return
	if mode!="run" or riding or stamina<23 or dash_left>0: return
	dash_dir=horizontal.normalized() if horizontal.length()>1 else -player.transform.basis.z
	dash_left=.32
	stamina-=23

func hurt(amount:float)->void:
	if dash_left>0: return
	city.health=maxf(0,city.health-amount)
	if city.health<=0: city_event("clinic")

func city_event(id:String)->void:
	if showdown.active() and city.step in [1,2] and id in ["clinic","detained"]:
		city.heat=0
		city.search=0
		city.health=100 if id=="clinic" else maxf(45,city.health)
		life.dispatch(player.position)
		showdown.fail(id)
		return
	if city.chase_active() and id in ["clinic","detained","chase_lost"]:
		end_case()
		city.cancel()
		if id!="clinic": id="chase_lost"
	event_id=id
	if id in ["clinic","detained","chase_lost"]:
		city.heat=0
		city.search=0
		city.health=100 if id=="clinic" else maxf(45,city.health)
		if city.active==2: city.cancel()
		if premiere.active():
			city.step=0
			city.night={}
		if city.diversion=="pass" and city.gate_index>0:
			city.gate_index=0
			city.remaining=0
		if city.crew_after:
			city.crew_after=false
			city.step=0
		city.recording=false
		park_at(Districts.CLINIC if city_mode else Vector3(0,0,4))
	event_dialog()
	save_run()

func event_dialog()->void:
	mode="city_event"
	match event_id:
		"complete":
			var job:Dictionary=city.jobs[selected_job]
			var choices:Array=[["BACK TO THE CITY",resume_run],["CHOOSE ON MAP",city_board]]
			var outcome_text:=""
			if selected_job==17: outcome_text=city.premiere_result()
			elif selected_job==8 and city.tape_release!="": outcome_text=MissionMap.Guide.describe(self,10)
			elif selected_job==11: outcome_text=city.aftermath()
			ui.dialog("FIELD TAPE   /   PAID",str(job.title).to_upper(),outcome_text,choices,"+%s earned   /   Wallet %s"%[money.format_cash(job.pay),money.format_cash(wallet())],[[job.get("finish_speaker",job.speaker),job.finish]])
		"chase_lost": ui.dialog("NAGAR PATROL   /   MOTOR STAND","PULLED OVER","Pawar logs the disputed fare. Raju has a spare carbon sheet at the stand.",[["RETRY CARBON COPY",take_job.bind(city.CARBON_COPY)],["BACK TO CITY",resume_run]])
		"ferry": ui.dialog("FERRY FM   /   OFF AIR","MISSED THE BOAT","The ferry horn plays Mira off. The next sailing is ready when you are.",[["TRY NEXT SAILING",take_job.bind(2)],["FREE ROAM",resume_run]])
		"withdraw": ui.dialog("STORY MAP","LEAVE MISSION?","You can restart this mission from the story map. Your other progress is safe.",[["KEEP PLAYING",resume_run],["LEAVE MISSION",withdraw_job]])
		"clinic": ui.dialog("SEVA CLINIC","BACK ON YOUR FEET","The nurse returns Mira's keys. Health restored. Your progress and wallet are safe.",[["BACK OUTSIDE",resume_run]])
		"detained": ui.dialog("NAGAR PATROL","WRITTEN WARNING","Constable Pawar files a noise complaint on Basanti's behalf. Patrol alert cleared. Your keys are on the desk.",[["COLLECT KEYS",resume_run]])

func withdraw_job()->void:
	if showdown.active(): showdown.clear()
	if city.chase_active(): end_case()
	motors.show_crew(false)
	city.cancel()
	resume_run()

func start_point(index:int)->Vector3:
	if index==2: return Districts.MARKET
	var stop:Array=city.jobs[index].stops[0]
	return Vector3(stop[1],0,stop[2])

func build_sites()->void:
	var locations:Dictionary={}
	for i in city.jobs.size():
		var point:=start_point(i)
		if not locations.has(point):
			var site:=ContactSite.new()
			site.position=point+Vector3.UP*.13
			add_child(site)
			job_sites.append(site)
			locations[point]=site
		locations[point].members.append(i)

func refresh_sites()->void:
	for site in job_sites: site.refresh(self)

func short_contact(index:int)->String:
	var contact:String=city.jobs[index].speaker
	match contact:
		"Reel Raghav": return "RAGHAV"
		"Constable Pawar": return "PAWAR"
		"Campus Radio": return "RADIO"
	return contact.get_slice(" ",0).to_upper()

func contact_hint()->String:
	var closest:ContactSite
	var nearest:=8.0
	for site in job_sites:
		if not site.visible: continue
		var distance:=player.position.distance_to(site.position)
		if distance<nearest:
			nearest=distance
			closest=site
	if closest==null: return "TAP RADAR FOR STORY MAP" if ui.touch else "M  •  STORY MAP"
	if closest.available.size()==1:
		var id:=closest.available[0]
		return short_contact(id)+"  /  "+str(city.jobs[id].title).to_upper()
	var names:=PackedStringArray()
	for id in closest.available:
		var contact:=short_contact(id)
		if not names.has(contact): names.append(contact)
	return "  +  ".join(names)+"   /   %d STORIES"%closest.available.size()

func nearby_jobs()->Array[int]:
	var result:Array[int]=[]
	for i in city.jobs.size():
		if i not in city.done and near(start_point(i),3.5): result.append(i)
	return result

func local_ride()->void:
	var action:=vehicle_action()
	resume_run()
	if action=="RIDE BASANTI": board_basanti()
	elif action.begins_with("DRIVE"): motors.board(motors.available_id())

func local_jobs()->void:
	mode="local_jobs"
	var choices:Array=[]
	var ride:=vehicle_action()
	if not ride.is_empty(): choices.append([ride,local_ride])
	for i in nearby_jobs():
		choices.append(["%s   /   %s"%[short_contact(i),city.jobs[i].title.to_upper()],job_offer.bind(i)])
	choices.append(["OPEN MAP",route_map])
	choices.append(["BACK TO STREET",resume_run])
	ui.dialog(Districts.name_at(player.position),"WHO’S HERE?","",choices)

func waypoint_pos()->Vector3:
	if waypoint<0: return player.position
	return start_point(waypoint) if waypoint<city.jobs.size() else PLACES[waypoint-city.jobs.size()][1]

func waypoint_name()->String:
	if waypoint<0: return "FREE ROAM"
	return str(city.jobs[waypoint].title if waypoint<city.jobs.size() else PLACES[waypoint-city.jobs.size()][0]).to_upper()

func track_destination(id:int)->void:
	if city.active>=0: return
	if not city_mode: enter_city(true)
	waypoint=-1 if id==waypoint else id
	resume_run()
	say("Route cleared." if waypoint<0 else "Follow gold to "+waypoint_name()+". Stop and interact there.")

func nearby_place()->int:
	for i in PLACES.size():
		if near(PLACES[i][1],2.8): return i
	return -1

func visit_place(id:int)->void:
	waypoint=-1
	refresh_sites()
	match id:
		0:
			city.health=100
			say("Seva Clinic • Health restored.")
		1:
			stamina=100
			winded=false
			say("Pappu • Chai meri taraf se. Stamina restored.")
		2:
			stamina=100
			play_field_sound(2)
			bench_dialog()
		3: local_jobs()
		4: city_board()
		5: summon()
		6,7: selfie()
	save_run()
