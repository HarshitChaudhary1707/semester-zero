extends Node3D

const MOVES:=["A   LEFT","S   FREEZE","D   RIGHT"]
const STEPS:=[0,2,1,0,2,2,0,1]
const REELS:=[preload("res://art/stories/02.jpg"),preload("res://art/stories/07.jpg"),preload("res://art/stories/08.jpg")]
const CUES:=[.29,.71,.44]
var g:Node
var ui
var floor_set:=Node3D.new()
var cinema:=Node3D.new()
var crowd:Array[Node3D]=[]
var prints:Array[Sprite3D]=[]
var lamps:Array[OmniLight3D]=[]
var clock:=0.
var index:=0
var hits:=0
var misses:=0
var last_move:=-1
var last_beat:=-1
var dancer:Node3D
var copy:Label
var score:Label
var note:Label
var marker:ColorRect
var zone:ColorRect
var meter_width:float
var pads:Array[Button]=[]
var dance:=false
var parked:Array[Node3D]=[]
var old_transform:Transform3D
var old_camera:Transform3D
var closing:=Label3D.new()
var ending:=""
var rolling:=0.
var last_shot:=-1

func setup(game:Node)->void:
	g=game
	ui=g.ui
	add_child(floor_set)
	add_child(cinema)
	floor_set.position=Vector3(96,.03,-72)
	cinema.position=Vector3(190,.04,-84)
	for root in [floor_set,cinema]:
		for side in [-1,1]:
			var x:float=side*4.4
			g.street.part(root,"box",Vector3(x,2.55,-3),Vector3(.16,5.1,.16),"25263e")
			for j in 3:
				g.street.part(root,"box",Vector3(x,.64+1.23*j,-2.7),Vector3(1,1.19,.8),"202032")
				g.street.part(root,"tube",Vector3(x,.64+1.23*j,-2.28),Vector3(.81,.09,.81),"555068",Vector3(PI/2,0,0))
			var light:=OmniLight3D.new()
			light.position=Vector3(x*.63,2.5,1)
			light.light_color=Color("ff4488" if side<0 else "36dbe7")
			light.omni_range=6
			root.add_child(light)
			lamps.append(light)
		g.street.part(root,"box",Vector3(0,5,-3),Vector3(9,.6,.25),"272138")
		g.showdown.sign_on(root,"VIOLET    /    GULLY STEP" if root==floor_set else "RIVERSIDE    /    HOUSEFULL",Vector3(0,4.99,-2.84))
		for j in 6:
			var actor:Node3D=g.street.person(["ec6e89","3a8484","d8a64a","845492"][j%4],"3e3851","student")
			actor.reparent(root,false)
			actor.position=Vector3((j-2.5)*1.18,0,-2 if root==floor_set else 1.6+float(j%2)*.65)
			actor.rotation.y=PI if root==floor_set else 0.
			crowd.append(actor)
	g.street.part(floor_set,"box",Vector3(0,2.38,-3),Vector3(8.5,4.8,.12),"271935")
	for i in 19:
		var length:=.55+1.65*absf(sin(i*1.32))
		g.street.part(floor_set,"box",Vector3((i-9)*.39,1.8+length/2,-2.9),Vector3(.21,length,.05),"e96498" if i%3 else "50ccd0")
	for i in 8:
		for j in 4:
			g.street.part(floor_set,"box",Vector3(i-3.5,0,j-1.5),Vector3(.96,.06,.96),["fc768e","433654","49b8c0","473453"][(i+j)%4])
	g.street.part(cinema,"box",Vector3(0,2.58,-3),Vector3(7.66,4.37,.16),"180f1d")
	for i in 2:
		var film:=Sprite3D.new()
		film.position=Vector3(0,2.57,-2.88+i*.02)
		film.pixel_size=.0145
		film.texture=preload("res://art/stories/07.jpg")
		film.render_priority=i
		cinema.add_child(film)
		prints.append(film)
	cinema.add_child(closing)
	closing.font=ui.DISPLAY
	closing.font_size=80
	closing.outline_size=14
	closing.pixel_size=.006
	closing.position=Vector3(0,2.6,-2.68)
	closing.modulate=Color("fff1c2")
	closing.hide()
	g.street.part(cinema,"box",Vector3(2.9,.67,0),Vector3(.84,1.34,.82),"634335")
	g.street.part(cinema,"box",Vector3(2.9,1.63,0),Vector3(.65,.58,.81),"383143")
	for z in [-.28,.28]: g.street.part(cinema,"tube",Vector3(2.9,2.08,z),Vector3(.54,.16,.54),"a8895c",Vector3(0,0,PI/2))
	sync()

func sync()->void:
	floor_set.visible=g.city.active==14
	cinema.visible=g.city.active==17

func attempts()->int:
	return 3+g.city.done.filter(func(id): return id>=12 and id<17).size()

func begin()->void:
	dance=g.city.active==14
	g.mode="premiere_show"
	old_transform=g.player.transform
	old_camera=g.camera.transform
	g.stop_motion()
	g.marker.hide()
	for car in g.motors.cars.values(): hide_nearby(car.body)
	for route in g.life.traffic: hide_nearby(route.body)
	hide_nearby(g.street.scooter)
	g.street.sun.light_energy=.15
	g.street.env.ambient_light_energy=.38
	g.street.sky_mat.sky_horizon_color=Color("715576")
	g.street.sky_mat.sky_top_color=Color("23183c")
	g.street.env.fog_light_color=Color("62466b")
	clock=0
	index=0
	hits=0
	misses=0
	last_move=-1
	last_beat=-1
	dancer=g.avatar
	g.player.position=floor_set.position+Vector3.UP*.04 if dance else cinema.position+Vector3(2.08,0,.18)
	g.player.rotation.y=PI if dance else 0.
	g.camera.position=floor_set.position+Vector3(0,1.45,4.7) if dance else cinema.position+Vector3(0,3.35,5.45)
	g.camera.look_at(floor_set.position+Vector3(0,.68,0) if dance else cinema.position+Vector3(0,1.94,-3))
	g.radio.score(-9,true)
	draw_panel()
	update(0)

func draw_panel()->void:
	ui.clean()
	var w:float=ui.size.x
	var h:float=ui.size.y
	ui.bar(ui.root,Vector2.ZERO,Vector2(w,76),Color("171128ee"))
	ui.place(ui.label(ui.root,"GULLY STEP" if dance else "HOUSEFULL",38,ui.PAPER,ui.DISPLAY),30,12)
	score=ui.label(ui.root,"",18,ui.MINT)
	ui.place(score,238,26)
	ui.place(ui.button(ui.root,"BACK",leave),w-126,13,103,48)
	ui.bar(ui.root,Vector2(0,h-193),Vector2(w,193),Color("151125f9"))
	meter_width=minf(720,w-60)
	var x:float=(w-meter_width)*.5
	copy=ui.label(ui.root,"",20,ui.PAPER)
	ui.place(copy,x,h-178)
	note=ui.label(ui.root,"",18,ui.GOLD)
	ui.place(note,x,h-144)
	ui.bar(ui.root,Vector2(x,h-104),Vector2(meter_width,10),Color("57465b"))
	zone=ui.bar(ui.root,Vector2(x,h-109),Vector2(1,20),Color("53b59c"))
	marker=ui.bar(ui.root,Vector2(x,h-114),Vector2(5,30),Color("fff7da"))
	pads.clear()
	if dance:
		for i in 3:
			var pad:Button=ui.button(ui.root,MOVES[i],press.bind(i))
			ui.place(pad,x+i*meter_width/3,h-70,meter_width/3-6,52)
			pads.append(pad)
	else: ui.place(ui.button(ui.root,"E    /    LOCK FOCUS",press.bind(3),true),x,h-70,meter_width,52)
	note.text="Hit six of eight moves inside the green zone." if dance else "Line up the two images. Lock inside the green band."

func reset_pose()->void:
	dancer.rotation.z=0
	dancer.get_node("Torso").rotation.y=0
	dancer.position=Vector3.ZERO
	for arm in ["LeftArm","RightArm"]:
		dancer.get_node("Torso/"+arm).rotation=Vector3.ZERO
	for actor in crowd:
		actor.get_node("Torso/LeftArm").rotation.x=0
		actor.position.y=0
	for film in prints: film.position.x=0

func hide_nearby(car:Node3D)->void:
	if car.visible and car.position.distance_to(g.player.position)<10:
		parked.append(car)
		car.hide()

func leave()->void:
	for car in parked: car.show()
	parked.clear()
	g.street.evening=false
	g.street.city_light(true)
	g.radio.music.stop()
	reset_pose()
	g.player.transform=old_transform
	g.camera.transform=old_camera
	g.resume_run()

func key(k:Key)->void:
	if k in [KEY_ESCAPE,KEY_P]: leave()
	elif dance:
		if k in [KEY_A,KEY_LEFT]: press(0)
		elif k in [KEY_S,KEY_DOWN]: press(1)
		elif k in [KEY_D,KEY_RIGHT]: press(2)
	elif k in [KEY_SPACE,KEY_E]: press(3)

func phase()->float:
	return fmod(clock,1.2)/1.2 if dance else .5-.5*cos(clock*(2.15+index*.48))

func press(i:int)->void:
	if g.mode!="premiere_show": return
	if dance:
		if last_move==index: return
		last_move=index
		var good:bool=i==STEPS[index] and absf(phase()-.7)<=.24
		if good: hits+=1
		note.text="Nice!  /  "+MOVES[i] if good else ("Watch the letter." if i!=STEPS[index] else "Wait for green.")
		dancer.rotation.z=(1-i)*.24
		for side in 2: dancer.get_node("Torso/"+["LeftArm","RightArm"][side]).rotation.x=2.6 if i==1 or i==side*2 else .48
		g.chime(820 if good else 155)
	elif absf(phase()-CUES[index])<=.105:
		index+=1
		g.chime(770)
		if index==3:
			leave()
			g.advance_job()
			choice()
			return
		clock=0
		note.text="Sharp. Next reel."
	else:
		misses+=1
		note.text="Double image. Try again."
		g.chime(140)
		if misses>=attempts():
			leave()
			get_parent().fail("The film slipped out of the gate. Lock each frame in green. Every crew mission adds a spare take.")

func choice()->void:
	g.mode="premiere_choice"
	var body:="Rex slides his ad across the desk. ‘Ek minute. Badle mein back row ke saare ticket mere.’ Raju’s dad waits in the aisle, still holding the projector case."
	if g.city.trailer>=0: body="Your trailer ends on “%s” "%g.film.SCRIPT.data.poster[g.city.trailer][1]+body
	g.ui.dialog("RIVERSIDE   /   FIRST SCREENING","THE FIRST MINUTE",body,[["CREDIT THE CREW",finish.bind("crew")],["RUN REX’S AD  /  REFUND THE BACK ROW",finish.bind("rex")],["BACK TO THE BOOTH",g.resume_run]])

func finish(which:String)->void:
	if g.mode!="premiere_choice": return
	ending=which
	rolling=0
	last_shot=-1
	begin()
	g.mode="premiere_credits"
	closing.show()
	credits_view()
	roll(0)

func credits_view()->void:
	ui.clean(last_shot<0)
	ui.bar(ui.root,Vector2.ZERO,Vector2(ui.size.x,58),Color("100c19"))
	ui.bar(ui.root,Vector2(0,ui.size.y-86),Vector2(ui.size.x,86),Color("100c19"))
	ui.place(ui.label(ui.root,"RIVERSIDE     /     OPENING NIGHT",17,ui.GOLD),26,17)
	ui.place(ui.button(ui.root,"SKIP",settle),ui.size.x-135,ui.size.y-65,108,44)
	note=ui.label(ui.root,"",18,ui.PAPER)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.place(note,26,ui.size.y-64,ui.size.x-182,62)

func roll(dt:float)->void:
	rolling+=dt
	# Allow the full sponsor reply to finish before the audience reaction.
	var sponsor:=ending=="rex"
	var cuts:=[0.,2.95,6.6,8.95] if sponsor else [0.,2.95,5.75,8.4]
	if rolling>=cuts[3]:
		settle()
		return
	var frame:=0 if rolling<cuts[1] else (1 if rolling<cuts[2] else 2)
	var shots:=[8,5,7] if sponsor else [5,6,7]
	prints[0].texture=load("res://art/stories/%02d.jpg"%shots[frame])
	prints[0].position.x=0
	prints[1].hide()
	var ad:=["REX FINANCE","BACK ROW   /   PAID IN FULL","MIRA SEN"]
	var credits:=["PROJECTION   /   RAJU’S PAPA","SOUND   /   TANI RAO","MIRA SEN"]
	closing.text=ad[frame] if sponsor else credits[frame]
	closing.modulate.a=clampf(minf(rolling-cuts[frame],cuts[frame+1]-rolling)*4,0,1)
	if frame<2:
		var cue:Array=g.VOICE_CUES.data[ending][frame]
		note.text=cue[0]+"   /   "+cue[1]
		if frame!=last_shot: g.radio.speak([cue])
	else:
		note.text="The back row holds up their refunded tickets." if sponsor else "Raju’s father stands up. The drivers whistle from the back row."
	last_shot=frame
	g.camera.position=cinema.position+Vector3(-.75+rolling*.18,3.5,6.6-rolling*.16)
	g.camera.look_at(cinema.position+Vector3(0,1.95,-3))
	for j in range(6,12):
		crowd[j].get_node("Torso/LeftArm").rotation.x=2+sin(rolling*7+j)*.7
		crowd[j].position.y=absf(sin(rolling*4+j))*.16

func settle()->void:
	if g.mode!="premiere_credits": return
	closing.hide()
	prints[1].show()
	leave()
	g.city.opener=ending
	get_parent().complete()

func update(dt:float)->void:
	if g.mode!="premiere_show": return
	clock+=dt
	var beat:=floori(clock/.6)
	if beat!=last_beat:
		last_beat=beat
		if dance: g.chime(430 if beat%2==0 else 570)
	for light in lamps: light.light_energy=2.4+sin(clock*TAU/.6)
	for j in crowd.size():
		var actor:=crowd[j]
		actor.position.y=absf(sin(clock*PI/.6+j*.4))*.13
		actor.get_node("Torso/LeftArm").rotation.x=1.8+.7*sin(clock*5+j)
	if dance:
		if clock>=9.6:
			leave()
			if hits>=6: get_parent().complete()
			else: get_parent().fail("%d / 8 moves. Hit six to open the show. Press the matching key once as the marker crosses green."%hits)
			return
		var step:=floori(clock/1.2)
		if step!=index:
			if last_move!=index: note.text="Missed that one. Watch the next cue."
			index=step
			dancer.rotation.z=0
		dancer.get_node("LeftLeg").rotation.x=.44*sin(clock*PI/.6)
		dancer.get_node("RightLeg").rotation.x=-.44*sin(clock*PI/.6)
		dancer.get_node("Torso").rotation.y=.28*sin(clock*PI/.6)
		dancer.position.y=absf(sin(clock*PI/.6))*.18
		dancer.position.x=.27*sin(clock*PI/.6)
		copy.text="NOW   "+MOVES[STEPS[index]]+("      NEXT   "+MOVES[STEPS[index+1]] if index<7 else "      LAST MOVE")
		score.text="%d / 8   •   %d HITS"%[index+1,hits]
		for i in 3: pads[i].modulate=Color.WHITE if i==STEPS[index] else Color("998898")
	else:
		var shot:Texture2D=REELS[index]
		for j in 2:
			prints[j].texture=shot
			prints[j].position.x=(phase()-CUES[index])*(j*2-1)*1.05
		prints[1].modulate.a=.48
		score.text="REEL %d / 3   •   %d TAKES"%[index+1,attempts()-misses]
		copy.text=["01    OLD MARKET","02    MIRA’S CLOSE-UP","03    REX AT THE STAND"][index]
	var center:float=.7 if dance else CUES[index]
	var spread:=.24 if dance else .105
	var x:float=(ui.size.x-meter_width)*.5
	zone.position.x=x+(center-spread)*meter_width
	zone.size.x=spread*2*meter_width
	marker.position.x=x+phase()*meter_width
	marker.color=Color("ffff8a") if absf(phase()-center)<=spread else Color.WHITE
