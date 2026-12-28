extends Node

const SCRIPT=preload("res://data/showdown.json")
const ROUTE:=[Vector3(48,0,-91.5),Vector3(94,0,-91.5),Vector3(94,0,-48)]
const RANK:=Vector3(48,0,-54)
const BRIDGE:=Vector3(152,0,-48)
const STAGE:=Vector3(183,0,-48)
var game:Node
var chotu:AnimatableBody3D
var motu:AnimatableBody3D
var homes:Array[Transform3D]=[]
var staged:=false
var waypoint:=0
var gap_clock:=0.
var boxed:=0.
var stalled:=0.
var stopped:=false
var speed:=[0.,0.]
var reaction:=[0.,0.]
var aim:=[Vector3.ZERO,Vector3.ZERO]
var failed:=""
var card_id:=""
var speaking:=-1
var beat:=0.0

func setup(owner_game:Node)->void:
	game=owner_game
	game.radio.turn_started.connect(speaker_changed)
	for person in game.motors.crew: homes.append(person.transform)
	chotu=game.street.make_auto()
	motu=game.life.make_car("702235",false)
	for side in [-1,1]:
		game.street.part(chotu,"box",Vector3(side*.835,.89,0),Vector3(.04,.15,2.4),"f0ac39")
		game.street.part(motu,"box",Vector3(side*.937,.92,0),Vector3(.04,.13,3.45),"caac66")
	sign_on(chotu,"CHOTU",Vector3(0,2.17,.66))
	sign_on(motu,"REX FINANCE",Vector3(0,1.77,1.28))
	hide_cars()

func sign_on(body:Node3D,words:String,pos:Vector3)->void:
	var sign:=Label3D.new()
	sign.text=words
	sign.font=preload("res://art/type/Display.ttf")
	sign.font_size=48
	sign.pixel_size=.004
	sign.outline_size=7
	sign.modulate=Color("#ffe5a9")
	sign.position=pos
	body.add_child(sign)

func car_active(body:AnimatableBody3D,enabled:bool)->void:
	body.visible=enabled
	body.collision_layer=1 if enabled else 0
	body.collision_mask=7 if enabled else 0

func hide_cars()->void:
	car_active(chotu,false)
	car_active(motu,false)

func active()->bool:
	return game.city_mode and game.city.active==game.city.SHOWDOWN

func clear()->void:
	hide_cars()
	if staged:
		for i in homes.size():
			var person:Node3D=game.motors.crew[i]
			person.transform=homes[i]
			person.get_node("Head").rotation.x=0
			person.get_node("Torso/RightArm/Forearm").rotation.x=0
			person.get_node("Torso/LeftArm/Forearm").rotation.x=0
		game.motors.show_crew(false)
	staged=false
	failed=""
	card_id=""
	boxed=0.
	gap_clock=0.

func actor(index:int,pos:Vector3,angle:float)->void:
	var person:Node3D=game.motors.crew[index]
	person.show()
	person.position=pos
	person.rotation.y=angle

func cast_scene()->void:
	staged=true
	game.motors.show_crew(false)
	match game.city.step:
		0:
			for i in homes.size():
				game.motors.crew[i].transform=homes[i]
			game.motors.show_crew(true)
		1:
			if stopped:
				actor(1,chotu.position+Vector3(1.7,.03,0),-.8)
		2:
			actor(1,Vector3(97,.03,-46),-.7)
			if game.near(BRIDGE,9): actor(2,BRIDGE+Vector3(1.6,.03,-2.8),-.25)
		3:
			actor(0,STAGE+Vector3(2.2,.03,-2.4),-.5)
			actor(1,STAGE+Vector3(.65,.03,-3.5),-.4)
			actor(2,STAGE+Vector3(3.8,.03,-1.65),-.75)

func sync()->void:
	if active(): cast_scene()
	elif staged: clear()

func target()->Vector3:
	return chotu.position if game.city.step==1 else game.city.target()

func objective()->String:
	if game.city.step==1: return "QUESTION CHOTU" if stopped else "TAIL THE YELLOW AUTO"
	if game.city.step==3: return "FACE REX AT FERRY FM"
	return game.city.objective_name()

func action()->String:
	if game.city.step==0 and game.riding and game.near(RANK,8): return "HEAR REX OUT"
	if game.city.step==1 and stopped and game.near(chotu.position,6): return "QUESTION CHOTU"
	if game.city.step==2 and game.near(BRIDGE,5): return "FACE MOTU"
	if game.city.step==3 and game.near(STAGE,5): return "FACE REX"
	return ""

func open_scene()->void:
	if game.riding and absf(game.speed)>2.1:
		game.say("Brake to talk.")
		return
	var key:String=["summons","copy","bridge","gawaahi"][game.city.step]
	if key=="bridge": cast_scene()
	card(key)

func card(key:String)->void:
	card_id=key
	game.mode="showdown_card"
	var actions:Array
	var title:String
	var hint:=""
	var turns=SCRIPT.data[key]
	if turns[0] is String: turns=[turns]
	match key:
		"summons":
			title="DO BAAR KIRAYA?"
			actions=[["ASK FOR THE ORIGINAL",card.bind("order")],["BACK TO THE STAND",game.resume_run]]
		"order":
			title="LAAL BAHI"
			actions=[["FOLLOW CHOTU",launch]]
			hint="Stay near the yellow auto through Old Market and Neon Strip."
		"copy","copy_wrong":
			title="EK RIDE, DO PARCHI"
			actions=[["COMPARE RECEIPT 17",card.bind("copy_right")],["ASK FOR THE METER PHOTO",card.bind("copy_wrong")]]
		"copy_right":
			title="RECEIPT 17"
			actions=[["TAKE THE CARBONS",next_leg]]
			hint="Two charges. Same receipt number."
		"bridge","bridge_wrong":
			title="MOTU KA HISSA"
			actions=[["SHOW BOTH RECEIPTS",card.bind("bridge_right")],["TURN UP THE RADIO",card.bind("bridge_wrong")]]
		"bridge_right":
			title="GAVAAH MIL GAYA"
			actions=[["MEET REX AT FERRY FM",witness]]
		"gawaahi":
			title="DONO GAVAAH"
			actions=[["LET REX ANSWER",card.bind("last")]]
		"last":
			title="HISAAB BARABAR"
			actions=[["GET EVERY REFUND IN WRITING",settle.bind("refund")],["PUT REX LIVE ON AIR",settle.bind("onair")]]
			hint="Receipt 17  /  Chotu’s carbon copy  /  Motu’s testimony"
		"refund","onair":
			title="SIGNED BY REX" if key=="refund" else "REX ON RECORD"
			actions=[["VIEW FIELD FEE",field_fee]]
		"lost","cornered","detained","clinic":
			title={"lost":"AUTO NIKAL GAYA","cornered":"MOTU NE ROK LIYA","detained":"PAWAR KI SEETI","clinic":"SEVA CLINIC"}[key]
			actions=[["RETRY THIS LEG",retry],["HAND BACK THE JOB",game.withdraw_job]]
	game.ui.dialog("FERRY FM   /   FIELD INTERVIEW",title,"",actions,hint,turns)
	game.ui.frame_interview()
	frame_cast()

func frame_cast()->void:
	var person_index:=0
	if card_id.begins_with("copy") or card_id=="corner": person_index=1
	elif card_id.begins_with("bridge") or card_id=="gawaahi": person_index=2
	if speaking>=0 and game.motors.crew[speaking].visible: person_index=speaking
	var subject:Node3D=game.motors.crew[person_index]
	var focus:Vector3=subject.position+Vector3.UP*1.29 if subject.visible else game.player.position+Vector3.UP
	var offset:=Vector3(-2.25,.48,2.65)
	game.camera.position=focus+offset
	game.camera.look_at(focus)
	if game.ui.landscape: game.camera.look_at(focus-game.camera.transform.basis.x*1.85)
	for person in game.motors.crew:
		if person.visible:
			var toward:Vector3=game.camera.position-person.position
			person.rotation.y=atan2(-toward.x,-toward.z)

func speaker_changed(index:int)->void:
	speaking=-1
	if game.mode!="showdown_card" or card_id.is_empty() or index<0: return
	var turns:Array=SCRIPT.data[card_id]
	var line:Array=turns if turns[0] is String else turns[index]
	speaking=["Rex","Chotu","Motu"].find(line[0])
	frame_cast()

func _process(dt:float)->void:
	if not staged or game.mode!="showdown_card": return
	beat+=dt
	for i in game.motors.crew.size():
		var person:Node3D=game.motors.crew[i]
		if not person.visible: continue
		var emphasis:=sin(beat*(4 if i==0 else 6)) if i==speaking else 0.0
		person.get_node("Head").rotation.x=.058*emphasis
		person.get_node("Torso/RightArm/Forearm").rotation.x=.45+.31*emphasis
		person.get_node("Torso/LeftArm/Forearm").rotation.x=.86 if i==1 else .19

func launch()->void:
	if not active() or game.city.step!=0 or card_id!="order": return
	game.city.advance()
	start_cars()
	game.resume_run()
	game.say("Tail Chotu’s yellow auto. Motu is behind you.")

func start_cars()->void:
	waypoint=0
	stopped=false
	boxed=0.
	gap_clock=0.
	stalled=0.
	failed=""
	chotu.position=Vector3(48,0,-64)
	chotu.rotation=Vector3.ZERO
	motu.position=Vector3(48,0,-34) if game.city.step==1 else Vector3(92,0,-60)
	motu.rotation=Vector3.ZERO if game.city.step==1 else Vector3(0,PI,0)
	for i in 2:
		speed[i]=0.
		reaction[i]=0.
	car_active(chotu,game.city.step==1)
	car_active(motu,true)
	cast_scene()

func next_leg()->void:
	if not active() or game.city.step!=1 or card_id!="copy_right": return
	game.city.advance()
	car_active(chotu,false)
	boxed=0
	gap_clock=0
	game.resume_run()
	bark("radio_motu")

func witness()->void:
	if not active() or game.city.step!=2 or card_id!="bridge_right": return
	game.city.advance()
	hide_cars()
	game.resume_run()
	game.say("Motu will testify. Rex is waiting across the bridge.")

func settle(verdict:String)->void:
	if not active() or game.city.step!=3 or card_id!="last": return
	game.city.rex_verdict=verdict
	game.selected_job=game.city.active
	game.city.advance()
	game.money.paid(game,game.city.jobs[game.selected_job].pay,game.city.jobs[game.selected_job].title)
	game.event_id="complete"
	game.save_run()
	card(verdict)

func field_fee()->void:
	clear()
	game.event_dialog()

func bark(key:String)->void:
	var turn:Array=SCRIPT.data[key]
	game.say(str(turn[0])+"   /   "+str(turn[1]))
	game.message_left=6.0
	game.radio.speak([turn])

func drive(i:int,body:AnimatableBody3D,goal:Vector3,pace:float,dt:float)->float:
	reaction[i]-=dt
	if reaction[i]<=0:
		reaction[i]=.22+i*.08
		aim[i]=game.pursuit.route(body,goal,1. if i==0 else -1.)
	var delta:Vector3=(aim[i]-body.position).slide(Vector3.UP)
	var desired:=0.
	if delta.length()>.85:
		var heading:=atan2(-delta.x,-delta.z)
		var err:=angle_difference(body.rotation.y,heading)
		body.rotation.y=rotate_toward(body.rotation.y,heading,dt*1.85)
		desired=pace*clampf(1.-absf(err)*.5,.18,1.)
	speed[i]=move_toward(speed[i],desired,dt*(4.8 if desired>speed[i] else 8.))
	var before:=body.position
	var hit:=body.move_and_collide(-body.transform.basis.z*float(speed[i])*dt)
	if hit:
		speed[i]*=.65
		reaction[i]=minf(reaction[i],.07)
	return body.position.distance_to(before)

func tick(dt:float)->void:
	if not active() or game.city.step not in [1,2] or not failed.is_empty(): return
	var p:Vector3=game.player.position
	if game.city.step==1 and not stopped:
		var distance:=chotu.position.distance_to(p)
		var moved:=drive(0,chotu,ROUTE[waypoint],9.2 if distance<23 else 7.7,dt)
		stalled=stalled+dt if moved<dt*.4 else 0.
		if chotu.position.distance_to(ROUTE[waypoint])<2.1:
			waypoint+=1
			reaction[0]=0
			if waypoint==1: bark("corner")
		if waypoint==ROUTE.size() or stalled>5.:
			stopped=true
			cast_scene()
			game.say("Chotu has pulled over. Brake beside his auto and question him.")
		gap_clock=gap_clock+dt if distance>50. else 0.
		if gap_clock>5.:
			fail("lost")
			return
	var gap:=motu.position.distance_to(p)
	drive(1,motu,p,12.1 if gap>5 else 2.1,dt)
	var safe:bool=(game.city.step==1 and stopped and game.near(chotu.position,8)) or (game.city.step==2 and game.near(BRIDGE,8))
	boxed=boxed+dt if not safe and gap<5. and absf(game.speed)<1.8 else 0.
	if boxed>4.5: fail("cornered")

func fail(reason:String)->void:
	failed=reason
	game.stop_motion()
	card(reason)
	game.save_run()

func retry()->void:
	if not active() or failed.is_empty(): return
	var pos:Vector3=RANK if game.city.step==1 else Vector3(96,0,-48)
	if not game.riding:
		game.park_at(pos)
		game.riding=true
		game.player.position=game.street.scooter.position
	else: game.player.position=pos+Vector3.UP*.04
	game.stop_motion()
	game.player.rotation.y=0 if game.city.step==1 else -PI/2
	game.yaw=game.player.rotation.y
	if game.on_basanti(): game.street.scooter.transform=game.player.transform
	else: game.motors.cars[game.motors.selected].body.transform=game.player.transform
	start_cars()
	game.resume_run()

func status()->String:
	if game.city.step==1 and gap_clock>0: return "LOSING CHOTU   %.1f s"%maxf(0,5.-gap_clock)
	if boxed>.2: return "MOTU IS BLOCKING YOU   %.1f s"%maxf(0,4.5-boxed)
	return "CHOTU   %dm   /   MOTU   %dm"%[roundi(chotu.position.distance_to(game.player.position)),roundi(motu.position.distance_to(game.player.position))] if game.city.step==1 else "RECEIPT 17   /   MOTU   %dm"%roundi(motu.position.distance_to(game.player.position))

func snapshot()->Dictionary:
	if not active() or game.city.step not in [1,2]: return {}
	return {"auto":chotu.transform,"sedan":motu.transform,"waypoint":waypoint,"stopped":stopped,"boxed":boxed,"gap":gap_clock,"failed":failed}

func restore(data:Dictionary)->void:
	if not active() or game.city.step not in [1,2]:
		sync()
		return
	start_cars()
	chotu.transform=data.get("auto",chotu.transform)
	motu.transform=data.get("sedan",motu.transform)
	waypoint=clampi(int(data.get("waypoint",0)),0,ROUTE.size())
	stopped=bool(data.get("stopped",false)) or waypoint==ROUTE.size()
	boxed=float(data.get("boxed",0))
	gap_clock=float(data.get("gap",0))
	failed=str(data.get("failed",""))
	cast_scene()
