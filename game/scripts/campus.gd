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
var stamina:=100.0
var winded:=false
var dash_left:=0.0
var dash_dir:=Vector3.ZERO
var mode := "title"
var delivery := Delivery.new()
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
var radio:=preload("res://scripts/radio_audio.gd").new()
var showdown:=preload("res://scripts/showdown.gd").new()
var film:=preload("res://scripts/film_set.gd").new()
var broadcast:=preload("res://scripts/broadcast.gd").new()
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
	add_child(audio_player)
	add_child(radio)
	ui=UI.new()
	add_child(ui)
	add_child(broadcast)
	broadcast.setup(self)
	add_child(film)
	film.setup(self)
	add_child(showdown)
	showdown.setup(self)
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
		"extras": extras()
		"board": city_board(board_page)
		"field_scene": field_scene()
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
	ui.title(FileAccess.file_exists(save_path))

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
	ui.dialog("FIELD NOTES   /   CONTROLS","GETTING AROUND","Move with WASD or the arrow keys. Hold Shift to run. Press J to jump. Walk into either regional lake to swim. Drag to look around. E talks, boards Basanti, or drives a nearby auto or sedan. H sounds the horn. M opens the mission map. P opens your phone and pauses the clock.",[["BACK",controls_back]],"Touch · Use the left stick to move, drag the right side to look and tap the gold action button. On Basanti, ease into turns. Hold Space or BRAKE to stop for pickup and handoff.")

func controls_back()->void:
	if last_control=="title": title()
	else: phone()

func release_touches()->void:
	stick=Vector2.ZERO
	move_finger=-1
	look_finger=-1
	brake_finger=-1

func resume_run()->void:
	mode="run"
	street.city_light(city_mode)
	broadcast.sync_show()
	film.sync_set()
	showdown.sync()
	rider_hull.disabled=not riding
	street.pot.visible=delivery.carrying() and not city_mode
	ui.hud()
	save_run()
	if showdown.active() and not showdown.failed.is_empty(): showdown.card(showdown.failed)

func phone()->void:
	mode="phone"
	if city_mode:
		var entries:Array=[["BACK TO THE CITY",resume_run],["RADIO JOBS",city_board],["CITY MAP",route_map]]
		if city.active<0: entries.append(["RETURN TO STORY",return_to_story])
		var memo:=""
		if city.rex_verdict=="refund": memo="   ·   Refund list signed"
		elif city.rex_verdict=="onair": memo="   ·   Rex interview archived"
		ui.dialog("MIRA'S PHONE   /   NOVA NAGAR","CITY DESK","",entries,"Wallet ₹%d   ·   %d / %d jobs finished"%[wallet(),city.done.size(),city.jobs.size()]+memo,[["Campus Radio","The desk is open. Pick up a field assignment or take Basanti around the city."]])
		return
	var actions:Array=[["BACK TO CAMPUS",resume_run],["CITY MAP",route_map],["RADIO JOBS / FREE ROAM",enter_city]]
	var speaker: String = "Kabir Sethi"
	var line:String=mission.brief_exchange[0][1]
	if finished:
		if delivery.available():
			actions.insert(1,["NEW JOB  /  PEHLI SALARY",salary_offer])
			speaker="Pappu Bhaiya"
			line="Delivery khali hai. First shift logi, Mira?"
		elif delivery.active():
			speaker="Pappu Bhaiya"
			line=destination_name().capitalize()+". That's your next stop."
		else:
			actions.insert(1,["PAYMENT RECEIPT",payment_receipt])
			speaker="Campus Radio"
			line="Lunch arrived. Check your first payment."
		if not delivery.active(): actions.append(["FREE ROAM EXTRAS",extras])
	ui.dialog("MIRA'S PHONE   /   CLOCK PAUSED","CAMPUS GROUP","",actions,"Wallet ₹%d   /   Debt ₹2,00,000\nAttendance %d%%    Aura %+d    Kabir trust %+d"%[wallet(),attendance,aura,trust],[[speaker,line]])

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
		salary_hint="Take Pappu’s shift from the Campus Group on Mira’s phone."

	var entries:Array[Dictionary]=[
		{"title":mission.title,"start":Vector3(0,0,4),"location":"Hostel B","status":roll_status,"next":roll_hint},
		{"title":delivery.details.title,"start":Vector3(Delivery.KITCHEN.x,0,-100),"location":"Clock Tower scooter stand","status":salary_status,"next":salary_hint}
	]
	var locations:=["Masala Chowk spice bell","Violet Arcade reel pickup","Old Market radio desk","Nagar Motor Stand","Violet Arcade receiver","Riverside film set","Nagar Motor Stand"]
	for index in city.jobs.size():
		var job:Dictionary=city.jobs[index]
		var first:Array=job.stops[0]
		var start:=Vector3(float(first[1]),0,float(first[2]))
		# This timed job places Mira on Basanti at the desk before its first relay.
		if index==2: start=Districts.MARKET
		var status:="Available"
		var hint:="Accept from Radio Jobs in Explore City."
		if index in city.done:
			status="Completed"
			hint="Field fee received · ₹%d"%job.pay
		elif city.active==index:
			status="Active"
			hint=destination_name().capitalize()
		elif city_mode and city.active<0 and index==city.next_job():
			status="Next"
			hint="Take this assignment from the radio desk or Mira’s phone."
		elif city.active>=0:
			status="Locked"
			hint="Finish or withdraw from the current radio job."
		entries.append({"title":job.title,"start":start,"location":locations[index] if index<locations.size() else job.location,"status":status,"next":hint})
	return entries

func extras()->void:
	mode="extras"
	ui.dialog("PHONE   /   FREE ROAM","CAMPUS EXTRAS","Your camera roll and Basanti's old service log.",[["SELFIE CAMERA",selfie],["CHEAT DIALER",dialer],["CONTROLS",controls],["REPLAY DAY",confirm_replay],["BACK",phone]])

func has_target()->bool:
	return (city.active>=0 or city.next_job()>=0) if city_mode else (not finished or delivery.stage!=Delivery.Stage.PAID or city.next_job()>=0)

func objective()->Vector3:
	if city_mode:
		if city.active<0: return Districts.MARKET
		if city.jobs[city.active].get("requires_auto",false) and not field_vehicle_ready(): return motors.cars.rank_auto.body.position
		if showdown.active(): return showdown.target()
		if city.active==city.FILM: return film.target()
		if city.active==2 and (not riding or not motors.selected.is_empty()): return street.scooter.position
		return city.target()
	if finished and delivery.stage==Delivery.Stage.PAID: return Delivery.RADIO
	if delivery.active():
		if not on_basanti(): return street.scooter.position
		return Delivery.RADIO if delivery.carrying() else Delivery.KITCHEN
	return GATE

func destination_name()->String:
	if city_mode:
		if city.active<0:
			var next:=city.next_job()
			return "RADIO DESK • "+str(city.jobs[next].title).to_upper() if next>=0 else "FREE ROAM"
		if city.jobs[city.active].get("requires_auto",false) and not field_vehicle_ready(): return "BOARD AN AUTO"
		if showdown.active(): return showdown.objective()
		if city.active==2 and (not riding or not motors.selected.is_empty()): return "BOARD BASANTI"
		return city.objective_name()
	if finished and delivery.available(): return "PAPPU’S NEXT SHIFT"
	if finished and delivery.stage==Delivery.Stage.PAID: return "CAMPUS RADIO • NEXT JOB"
	if not delivery.active(): return "CLOCK TOWER"
	if not on_basanti(): return "BOARD BASANTI"
	return "CAMPUS RADIO" if delivery.carrying() else "PAPPU'S KITCHEN"

func route_map()->void:
	if mode!="map":
		map_from_phone=mode=="phone"
		map_selection=-1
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
	ui.dialog("CAMPUS RADIO   /   PAID","FIRST PAYMENT","",[["NEXT RADIO ASSIGNMENT",next_radio_offer],["BACK TO CAMPUS",resume_run],["OPEN WALLET",phone]],"Delivery ₹%d  +  tip ₹%d  =  ₹%d received\nWallet ₹%d → ₹%d   ·   Biryani %d%% intact"%[delivery.details.fare,tip,delivery.earnings(),wallet()-delivery.earnings(),wallet(),floori(delivery.condition)],delivery.details.clean_exchange if tip>0 else delivery.details.rough_exchange)

func stop_motion()->void:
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
	ui.dialog("DAY 01   /   MISSION RECEIPT",heading,"",[["NEXT JOB  /  PEHLI SALARY",salary_offer],["EXPLORE CAMPUS",resume_run],["REPLAY DAY",confirm_replay]],"Attendance 32%% → %d%%   /   Aura %+d   /   Kabir trust %+d"%[attendance,aura,trust],exchange)

func confirm_replay()->void:
	mode="replay"
	ui.dialog("DAY 01   /   REPLAY","ANOTHER SHOT?","Restart at Hostel B with 32% attendance. This replaces the saved run.",[["RESTART DAY",reset_game],["KEEP THIS RUN",phone]])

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
	if near(Districts.CLINIC,3.6) and city.health<100: return "FIRST AID"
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
		if city.active>=0 and near(city.target(),4.0):
			if city.jobs[city.active].has("scenes") and field_vehicle_ready() and field_terrain_ready():
				return str(city.jobs[city.active].scenes[city.step].action)
			if city.active==city.FEST and not riding: return "TUNE RECEIVER" if city.step==0 else "TAKE THE DECKS"
			if city.active==0 and not riding: return "RECORD" if not city.recording else ""
			if city.active==1: return "TAKE REEL" if city.step==0 else "GO LIVE"
			if city.active==2 and city.step==2 and riding and motors.selected.is_empty(): return "CUE STAGE"
		if not riding and city.heat==0 and not city.crew_after and near(Districts.BENCH,3):
			if player.position.distance_to(Districts.BENCH)<player.position.distance_to(street.scooter.position):
				return "SIT AND LISTEN"
		if city.active<0 and city.next_job()>=0 and near(Districts.MARKET,2.0): return "RADIO JOBS"
		var vehicle:=vehicle_action()
		if not vehicle.is_empty(): return vehicle
		if near(Districts.MARKET,4): return "RADIO JOBS"
		return ""
	if finished and delivery.available() and near(GATE,6): return "TAKE PAPPU’S CALL"
	if finished and delivery.stage==Delivery.Stage.PAID and city.next_job()>=0 and near(Delivery.RADIO,4.5): return "NEXT RADIO JOB"
	if not finished and near(GATE,6): return "ROLL CALL"
	if not asked and not finished and near(street.kabir.position,4.8): return "TALK TO KABIR"
	if delivery.active() and on_basanti() and near(objective(),4.5):
		return "HAND OVER" if delivery.carrying() else "LOAD BIRYANI"
	return vehicle_action()

func interact()->void:
	if mode!="run": return
	var action:=action_name()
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
		"RADIO JOBS": city_board()
		"SIT AND LISTEN":
			stamina=100
			play_field_sound(2)
			bench_dialog()
		"RECORD","TAKE REEL","GO LIVE","CUE STAGE": city_interact()
		"LOAD BIRYANI","HAND OVER": delivery_stop()
		"ROLL CALL": gate()
		"NEXT RADIO JOB": next_radio_offer()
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
		"RIDE BASANTI":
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

func play_field_sound(stop:int)->void:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate=16000
	var data:=PackedByteArray()
	data.resize(32000 if stop in [2,3] else 15360)
	var chord:=[196.,246.94,293.66,392.]
	var notes:=[523.25,659.25,783.99,1046.5]
	for i in data.size():
		var t:=float(i)/wav.mix_rate
		var amplitude:float
		if stop==0:
			amplitude=(sin(TAU*693*t)+.39*sin(TAU*1580*t)+.18*sin(TAU*2910*t))*exp(-t*5.3)
		elif stop==3:
			var phase:=fmod(t,.94)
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
				elif mode=="photo": resume_run()
				return
			KEY_M:
				if mode=="map": close_map()
				elif mode in ["run","phone"]: route_map()
				return
			KEY_H: horn()
			KEY_E: interact()
			KEY_SPACE: dash()
			KEY_J: request_jump()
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
	yaw-=delta.x*0.004
	pitch=clampf(pitch+delta.y*0.007,-1,1.7)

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
		else: horizontal=horizontal.move_toward(desired,dt*32)
		stamina=clampf(stamina+(-4.2 if running and motion.length()>.2 else 9.0)*dt,0,100)
		if horizontal.length()>.15:
			player.rotation.y=lerp_angle(player.rotation.y,atan2(-horizontal.x,-horizontal.z),minf(1,dt*12))
		bob+=horizontal.length()*dt*2.45
		stride=sin(bob)*minf(horizontal.length()/7.5,.8)
		avatar.position=Vector3(0,absf(stride)*.032,0)
	player.velocity.x=horizontal.x
	player.velocity.z=horizontal.z
	player.velocity.y=-.5 if player.is_on_floor() else player.velocity.y-9.8*dt
	if swim: player.velocity.y=clampf((Region.WATER_Y-.86-player.position.y)*5,-2,2)
	elif jump_requested and not riding and player.is_on_floor(): player.velocity.y=6.4
	jump_requested=false
	player.move_and_slide()
	if riding and Region.lake_radius(player.position)<1.04 and Region.lake_radius(player.position)<Region.lake_radius(last_pos):
		player.position=last_pos
		speed=0
		horizontal=Vector3.ZERO
		say("Park on the shore and swim out.")
	for index in range(player.get_slide_collision_count()):
		var contact:=player.get_slide_collision(index)
		if absf(contact.get_normal().y)>.65: continue
		var obstacle:=contact.get_collider() as Node
		var impact:=maxf(0,-horizontal.dot(contact.get_normal()))
		if obstacle and obstacle.is_in_group("traffic"): impact=maxf(impact,1.8)
		if impact>1.1 and cooldown<=0:
			if obstacle and obstacle.is_in_group("pedestrian"):
				obstacle.startle(player.position,impact)
				if riding and impact>3.5: life.report_incident()
			elif riding and impact>4.8 and obstacle and obstacle!=showdown.chotu and obstacle!=showdown.motu and (obstacle.is_in_group("traffic") or obstacle.is_in_group("patrol_car")): life.report_incident()
			if riding and impact>4.0: hurt(minf(27,impact*1.8))
			if mode!="run": return
			bump("Mira  ·  Even the cow has right of way." if obstacle and obstacle.is_in_group("cow") else "Mira  ·  Okay. That sound stays off the radio.",impact)
		horizontal=horizontal.slide(contact.get_normal())
	if not motors.selected.is_empty():
		var body:AnimatableBody3D=motors.cars[motors.selected].body
		body.position=player.position
		body.rotation=Vector3(0,player.rotation.y,lean)
	elif riding:
		street.scooter.position=player.position
		var local_normal:=player.transform.basis.transposed()*player.get_floor_normal() if player.is_on_floor() else Vector3.UP
		var incline:=lerpf(street.scooter.rotation.x,atan2(local_normal.z,local_normal.y),minf(1,dt*11))
		street.scooter.rotation=Vector3(incline,player.rotation.y,lean)
		street.roll_wheels(speed*dt,steering)
		avatar.rotation.x=incline
		avatar.rotation.z=lean
	else: avatar.rotation=Vector3(-.85 if swim else 0.,0,0)
	Cast.pose(avatar,stride,riding,lean)
	if swim:
		var sweep:float=street.time*2.8
		for side:int in [-1,1]:
			var arm:Node3D=avatar.get_node("Torso/LeftArm" if side<0 else "Torso/RightArm")
			arm.rotation.x=.8+side*sin(sweep)*1.15
			arm.get_node("Forearm").rotation.x=.52+side*cos(sweep)*.38
	if not motors.selected.is_empty(): avatar.get_node("Head/Helmet").hide()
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
	if city_mode and city.active==2: ui.timer_text.text="%02d s"%ceili(city.remaining)
	if has_target():
		ui.target_text.text="%s   ·   %d m"%[destination_name(),roundi(player.position.distance_to(objective()))]
	else: ui.target_text.text="ATTENDANCE %d%%    WALLET ₹%d"%[attendance,wallet()]
	ui.ride_text.visible=riding
	if riding:
		ui.ride_text.text="%s   %02d km/h"%["BASANTI" if motors.selected.is_empty() else motors.cars[motors.selected].spec.name,roundi(absf(speed)*3.6)]
		if delivery.carrying() and not city_mode and on_basanti(): ui.ride_text.text+="   /   BIRYANI %d%%"%floori(delivery.condition)
	if ui.jump_button: ui.jump_button.visible=not riding and not swim
	if swim: ui.area_text.text="SWIMMING"
	if ui.horn_button: ui.horn_button.visible=riding
	if ui.rear_button: ui.rear_button.visible=riding
	if ui.brake_button: ui.brake_button.text="BRAKE" if riding else "DASH"
	ui.vitals.text="HP %d   /   STAMINA %d"%[ceili(city.health),ceili(stamina)]
	ui.health_bar.size.x=ui.health_bar.get_meta("width")*city.health/100.0
	ui.area_text.text="DAY 01   /   "+Districts.name_at(player.position)
	ui.notice.text="LOOP CREW   ·   RUN!" if city.crew_after else ""
	if city.heat>0:
		var status:="IN PURSUIT" if life.tracked else "SEARCH %ds"%ceili(city.search)
		ui.notice.text="PATROL %d/%d   ·   %s"%[city.heat,city.MAX_HEAT,status]
	if pursuit.running:
		ui.notice.text="PATROL CAR   %dm     REX’S MEN   %dm"%[roundi(player.position.distance_to(pursuit.units[0].body.position)),roundi(player.position.distance_to(pursuit.units[1].body.position))]
		if pursuit.stopped>.3: ui.notice.text="PULL-OVER   %.1f s"%maxf(0,3.6-pursuit.stopped)
	if showdown.active() and city.step in [1,2]: ui.notice.text=showdown.status()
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
	if brake: speed=move_toward(speed,0,dt*float(spec.get("brake",10.5)))
	elif absf(throttle)<.05: speed=move_toward(speed,0,dt*(1.35+.025*speed*speed))
	else:
		var opposing:=throttle*speed<-.12
		var limit:=float(spec.get("limit",13.5)) if throttle>0 else 3.0
		speed=move_toward(speed,throttle*limit,dt*(9.3 if opposing else float(spec.get("accel",4.8))))
	# Bicycle steering geometry. Steering angle tapers with speed and tyres
	# shed lateral velocity gradually, so corners have an actual turning radius.
	var max_angle:=lerpf(float(spec.get("turn",.55)),.19,clampf(absf(speed)/float(spec.get("limit",13.5)),0,1))
	steering=move_toward(steering,-motion.x*max_angle,dt*1.65)
	var yaw_rate:=speed*tan(steering)/float(spec.get("wheelbase",1.72))
	player.rotation.y+=yaw_rate*dt
	var acceleration:=(speed-previous)/dt
	var lateral:=speed*yaw_rate
	lean=lerpf(lean,clampf(atan2(lateral,9.8),-.39,.39)*(1.0 if spec.is_empty() else .15),minf(1,dt*7))
	horizontal=horizontal.lerp(-player.transform.basis.z*speed,1-exp(-dt*11))
	if delivery.carrying() and not city_mode and on_basanti():
		var strain:=maxf(0,absf(lateral)-4.8)*.8+maxf(0,absf(acceleration)-8.5)*.8
		if absf(player.position.z+51.8)<1.2: strain+=maxf(0,absf(speed)-6)*5.5
		delivery.jostle(strain*dt)
		street.pot.rotation.z=lerpf(street.pot.rotation.z,lean*.48,minf(1,dt*5))
	if absf(speed)>.35 and look_finger==-1 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw=lerp_angle(yaw,player.rotation.y,1-exp(-dt*3.2))

func bump(line:String,impact:float)->void:
	cooldown=1.6
	speed*=.26
	if not city_mode and on_basanti(): delivery.jostle(minf(30,impact*2.7))
	aura=maxi(-9,aura-1)
	say(line)
	chime(134)

func camera_update(dt:float)->void:
	var rear:bool=riding and ui!=null and (Input.is_key_pressed(KEY_C) or ui.looking_back)
	var angle:=player.rotation.y+PI if rear else yaw
	var offset:=Vector3(0,2.9+pitch,4.95 if not riding else 5.9).rotated(Vector3.UP,angle)
	if not motors.selected.is_empty(): offset*=1.28
	var dest:=player.position+offset
	var focus:=player.position+Vector3.UP*1.35
	var query:=PhysicsRayQueryParameters3D.create(focus,dest,1,[player.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): dest=hit.position+(focus-hit.position).normalized()*.25
	camera.position=dest if rear!=rear_camera else camera.position.lerp(dest,minf(1,dt*9))
	rear_camera=rear
	camera.look_at(player.position+Vector3.UP*1.17-Vector3.BACK.rotated(Vector3.UP,angle)*1.25)

func save_run()->void:
	var cfg:=ConfigFile.new()
	var snapshot:={"pos":player.position,"heading":player.rotation.y,"scooter":street.scooter.position,"scooter_heading":street.scooter.rotation.y,"riding":riding,"remaining":time_left,"tiffin":tiffin,"asked":asked,"finished":finished,"attendance":attendance,"aura":aura,"trust":trust,"outcome":outcome,"delivery":delivery.snapshot(),"city":city.snapshot(),"fleet":motors.snapshot(),"chase":pursuit.snapshot(),"showdown":showdown.snapshot(),"stamina":stamina,"winded":winded,"city_mode":city_mode,"story_anchor":story_anchor}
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
	story_anchor=cfg.get_value("day","story_anchor",{})
	showdown.clear()
	motors.restore(cfg.get_value("day","fleet",{}))
	motors.show_crew(city.active==city.CARBON_COPY and city.step==0)
	if city.chase_active(): pursuit.begin(cfg.get_value("day","chase",[]))
	else: pursuit.end()
	showdown.restore(cfg.get_value("day","showdown",{}))
	delivery.restore(cfg.get_value("day","delivery",{}))
	rider_hull.disabled=not riding
	street.pot.visible=delivery.carrying() and not city_mode
	life.last_seen=player.position
	life.dispatch(player.position)
	if city.crew_after: life.release_crew()
	camera_update(1)
	return true

func enter_city()->void:
	if mode=="title": load_run()
	if not city_mode:
		story_anchor={"pos":player.position,"heading":player.rotation.y,"bike":street.scooter.position,"bike_yaw":street.scooter.rotation.y,"mounted":riding,"driver":motors.selected}
		city_mode=true
		park_at(Districts.MARKET)
	resume_run()
	say("Old Market · Open the phone for radio jobs or a street map.")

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

func next_radio_offer()->void:
	if not city_mode: enter_city()
	var index:=city.next_job()
	if index>=0: job_offer(index)
	else: city_board()

func city_board(page:int=0)->void:
	mode="board"
	var choices:Array=[]
	if city.active>=0:
		choices.append(["CONTINUE ASSIGNMENT",resume_run])
		choices.append(["WITHDRAW FROM JOB",city_event.bind("withdraw")])
	else:
		var pending:Array[int]=[]
		for index in city.jobs.size():
			if index not in city.done: pending.append(index)
		board_page=clampi(page,0,maxi(0,ceili(pending.size()/4.0)-1))
		for index in pending.slice(board_page*4,board_page*4+4):
			choices.append(["%s   /   ₹%d"%[str(city.jobs[index].title).to_upper(),city.jobs[index].pay],job_offer.bind(index)])
		if (board_page+1)*4<pending.size(): choices.append(["MORE JOBS →",city_board.bind(board_page+1)])
		if board_page>0: choices.append(["← PREVIOUS JOBS",city_board.bind(board_page-1)])
	choices.append(["FREE ROAM",resume_run])
	var text:="Pick an assignment from the radio desk. Your pay goes straight to Mira's wallet."
	if city.active>=0: text="%s is on air. Next stop: %s."%[city.jobs[city.active].title,city.objective_name()]
	elif city.done.size()==city.jobs.size(): text="Every assignment is signed off. The streets and Basanti are yours."
	ui.dialog("CAMPUS RADIO   /   FIELD WORK","RADIO JOBS",text,choices,"%d / %d finished    Wallet ₹%d"%[city.done.size(),city.jobs.size(),wallet()])
	ui.column.add_theme_constant_override("separation",6)

func job_offer(index:int)->void:
	mode="job_offer"
	selected_job=index
	var job:Dictionary=city.jobs[index]
	ui.dialog("CAMPUS RADIO   /   ASSIGNMENT",str(job.title).to_upper(),"",[["TAKE THE JOB",take_job.bind(index)],["BACK TO DESK",city_board]],"Payment ₹%d"%job.pay,[[job.speaker,job.offer],["Mira Sen",job.reply]])

func take_job(index:int)->void:
	if not city.start(index): return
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
	var scene:Dictionary=city.jobs[city.active].scenes[city.step]
	if scene.get("swim",false): return not riding and Region.swimming(player.position)
	if scene.get("deck",false): return not riding and player.is_on_floor() and player.position.y>=25.15 and near(city.target(),2)
	return true

func field_vehicle_ready()->bool:
	if not city.jobs[city.active].get("requires_auto",false): return true
	return not motors.selected.is_empty() and motors.cars[motors.selected].spec.name=="AUTO"

func field_scene(feedback:String="")->void:
	mode="field_scene"
	var job:Dictionary=city.jobs[city.active]
	var scene:Dictionary=job.scenes[city.step]
	var choices:Array=[]
	for answer in scene.answers:
		choices.append([answer,field_answer.bind(bool(scene.answers[answer]))])
	choices.append(["BACK TO STREET",resume_run])
	ui.dialog(job.title.to_upper(),scene.action,scene.body,choices,feedback)
	if scene.get("ferry_tape",false): play_field_sound(3)

func field_answer(correct:bool)->void:
	if mode!="field_scene": return
	if not correct:
		field_scene(city.jobs[city.active].scenes[city.step].hint)
		return
	resume_run()
	advance_job()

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

func tick_job(dt:float)->void:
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
	if broadcast.game!=null: broadcast.update(dt)
	if pursuit.running: pursuit.siren.stream_paused=mode!="run"

func dash()->void:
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
			var choices:Array=[["RADIO JOBS",city_board],["BACK TO THE CITY",resume_run]]
			var next:=city.next_job()
			if next>=0: choices.push_front(["NEXT • "+str(city.jobs[next].title).to_upper(),next_radio_offer])
			ui.dialog("FIELD TAPE   /   PAID",str(job.title).to_upper(),"",choices,"₹%d received   /   Wallet ₹%d"%[job.pay,wallet()],[[job.get("finish_speaker",job.speaker),job.finish]])
		"chase_lost": ui.dialog("NAGAR PATROL   /   MOTOR STAND","PULLED OVER","Pawar logs the disputed fare. Raju has a spare carbon sheet at the stand.",[["RETRY CARBON COPY",take_job.bind(city.CARBON_COPY)],["BACK TO CITY",resume_run]])
		"ferry": ui.dialog("FERRY FM   /   OFF AIR","MISSED THE BOAT","The ferry horn plays Mira off. The next sailing is ready when you are.",[["TRY NEXT SAILING",take_job.bind(2)],["FREE ROAM",resume_run]])
		"withdraw": ui.dialog("RADIO DESK","HAND BACK THE JOB?","The desk will keep this assignment available. You can pick it up again from the start.",[["KEEP THE JOB",resume_run],["HAND IT BACK",withdraw_job]])
		"clinic": ui.dialog("SEVA CLINIC","BACK ON YOUR FEET","The nurse returns Mira's keys. Health restored. Your paid jobs and wallet are safe.",[["BACK OUTSIDE",resume_run]])
		"detained": ui.dialog("NAGAR PATROL","WRITTEN WARNING","Constable Pawar files a noise complaint on Basanti's behalf. Patrol alert cleared. Your keys are on the desk.",[["COLLECT KEYS",resume_run]])

func withdraw_job()->void:
	if showdown.active(): showdown.clear()
	if city.chase_active(): end_case()
	motors.show_crew(false)
	city.cancel()
	resume_run()
