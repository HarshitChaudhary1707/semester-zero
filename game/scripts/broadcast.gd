extends Node

const STORY=preload("res://data/on_air.json")
const IDENT=preload("res://audio/station_ident.mp3")
const ENCORE=preload("res://audio/encore.mp3")
const BEAT:=.6
const WINDOW:=.16
var game:Node
var ui:Node
var radio:Node
var intro_index:=0
var elapsed:=0.
var shot_time:=0.
var keyed:=false
var replay:=false
var dial:=0
var beat_time:=0.
var last_hit:=-1
var hits:=0
var answer:Array[int]=[]
var stage:=Node3D.new()
var lamps:Array[MeshInstance3D]=[]
var heads:Array[Node3D]=[]
var caption:Label
var beats:Array[ColorRect]=[]
var feedback:Label
var last_beat:=-1
var dark:=false

func setup(owner_game:Node)->void:
	game=owner_game
	ui=game.ui
	radio=game.radio
	add_child(stage)
	for i in 12:
		var h:=1.1+float(i%3)*.08
		var x:=186.0-(i%3)*1.2
		var z:=-53.8+2.0*(i/2)+float(i%2)*.4
		var person:=Node3D.new()
		stage.add_child(person)
		person.position=Vector3(x,0,z)
		game.street.part(person,"tube",Vector3(0,.39,0),Vector3(.28,.78,.18),"3d404c")
		game.street.part(person,"ball",Vector3(0,h-.17,0),Vector3(.41,.62,.25),["9b5364","327777","92714c","66679c"][i%4])
		game.street.part(person,"ball",Vector3(0,h+.2,0),Vector3(.24,.29,.23),"a77355")
		game.street.part(person,"box",Vector3(.13,h+.25,.18),Vector3(.09,.53,.10),"ac7758",Vector3(-.25,0,0))
		game.street.part(person,"box",Vector3(.14,h+.54,.23),Vector3(.036,.17,.10),"35d6ce")
		heads.append(person)
	for i in 10:
		game.street.part(stage,"box",Vector3(187.3,4.7,-53.4+i*1.2),Vector3(.27,.34,.66),"35d6ce" if i%2 else "eb589f")
		lamps.append(stage.get_child(-1))
	stage.hide()

func sync_show()->void:
	var wanted:bool=game.city_mode and game.city.active==game.city.FEST
	if dark==wanted: return
	dark=wanted
	stage.visible=dark
	if dark:
		game.street.sun.light_energy=.24
		game.street.env.ambient_light_energy=.46
		game.street.sky_mat.sky_horizon_color=Color("94839b")
	else:
		game.street.evening=not game.city_mode
		game.street.city_light(game.city_mode)

func update_lights(t:float)->void:
	for i in lamps.size(): lamps[i].visible=(i+int(t/BEAT))%3!=0
	for i in heads.size(): heads[i].position.y=.05*maxf(0,sin(t*TAU/BEAT+i*.55))

func start_intro(is_replay:bool)->void:
	replay=is_replay
	intro_index=0
	keyed=false
	game.mode="intro"
	game.marker.hide()
	game.street.city_light(true)
	radio.score(-13,true)
	show_shot()

func show_shot()->void:
	elapsed=0
	var clip:Dictionary=STORY.data.intro[intro_index]
	intro_view()
	radio.speak([[clip.speaker,clip.line]])
	shot_time=maxf(4.4,radio.voice.stream.get_length()+.55) if radio.voice.playing else 6.5
	move_camera(0)

func vec(data:Array)->Vector3: return Vector3(data[0],data[1],data[2])

func move_camera(fraction:float)->void:
	var clip:Dictionary=STORY.data.intro[intro_index]
	game.camera.position=vec(clip.from).lerp(vec(clip.to),smoothstep(0,1,fraction))
	game.camera.look_at(vec(clip.look))

func intro_view()->void:
	var clip:Dictionary=STORY.data.intro[intro_index]
	ui.clean(false)
	var wide:float=ui.size.x
	var high:float=ui.size.y
	ui.bar(ui.root,Vector2.ZERO,Vector2(wide,76),Color("#211c28ec"))
	ui.place(ui.label(ui.root,"NOVA NAGAR     /     91.6 FM",19,ui.GOLD),30,24)
	ui.place(ui.button(ui.root,"SKIP INTRO",finish_intro),wide-182,15,154,46)
	var panel_height:=215.0
	ui.bar(ui.root,Vector2(0,high-panel_height),Vector2(wide,panel_height),Color("#211c28f2"))
	ui.place(ui.label(ui.root,clip.slug,15,ui.GOLD),32,high-197)
	ui.place(ui.label(ui.root,clip.place.to_upper(),47,ui.PAPER,ui.DISPLAY),30,high-175)
	var words:Label=ui.label(ui.root,str(clip.speaker)+"   /   "+str(clip.line),20,ui.PAPER,ThemeDB.fallback_font)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.place(words,32,high-103,wide-245,95)
	if intro_index==2:
		var button:Button=ui.button(ui.root,"ON AIR" if keyed else "KEY THE MIC",key_mic,true)
		button.disabled=keyed
		ui.place(button,wide-201,high-90,172,56)
	ui.sound_switch(Vector2(wide-347,15))

func key_mic()->void:
	if game.mode!="intro" or intro_index!=2 or keyed: return
	keyed=true
	radio.stop_lines()
	elapsed=0
	intro_view()
	radio.sting(IDENT)

func finish_intro()->void:
	if game.mode!="intro": return
	radio.music.stop()
	radio.cue.stop()
	game.street.city_light(false)
	game.camera_update(1)
	if replay: game.title()
	else: game.brief()

func tuner()->void:
	game.mode="tuner"
	dial=0
	render_tuner("Match the three notes, then lock the dial.",[STORY.data.tuner])
	radio.motif(STORY.data.stations[1].notes)

func render_tuner(hint:String,exchange:Array=[])->void:
	var station:Dictionary=STORY.data.stations[dial]
	ui.dialog("VIOLET ARCADE   /   BACKUP RECEIVER","FIND THE PIRATE SIGNAL","",[["◀   TUNE DOWN",turn_dial.bind(-1)],["TUNE UP   ▶",turn_dial.bind(1)],["LOCK  %s FM"%station.dial,lock],["LEAVE RECEIVER",game.resume_run]],hint,exchange)
	var screen:ColorRect=ui.bar(ui.column,Vector2.ZERO,Vector2.ZERO,Color("#163b3b"))
	screen.custom_minimum_size=Vector2(0,75)
	ui.column.move_child(screen,2)
	ui.place(ui.label(screen,str(station.dial)+" FM",34,ui.MINT,ui.DISPLAY),16,14)
	ui.place(ui.label(screen,station.pattern,19,ui.PAPER),187,24)

func turn_dial(direction:int)->void:
	if game.mode!="tuner": return
	dial=posmod(dial+direction,STORY.data.stations.size())
	var station:Dictionary=STORY.data.stations[dial]
	render_tuner("Tani’s ident   /   LOW · LOW · HIGH",[station.turn])
	radio.motif(station.notes)

func lock()->void:
	if game.mode!="tuner" or game.city.active!=game.city.FEST or game.city.step!=0: return
	if dial!=1:
		var station:Dictionary=STORY.data.stations[dial]
		render_tuner("Wrong station. Listen for two low notes and a high one.",[station.turn])
		radio.motif(station.notes)
		return
	game.advance_job()
	game.resume_run()
	game.say("91.6 locked. Take the master across the bridge to Ferry FM.")
	radio.speak([STORY.data.stations[1].turn])

func stage_offer()->void:
	game.mode="stage_offer"
	ui.dialog("FERRY FM   /   BATTERY POWER","THE STAGE IS YOURS","",[["PLAY THE DOWNBEATS",start_set],["LEAD THE CHANT",start_chant],["BACK TO THE CITY",game.resume_run]],"Live set ₹450", [STORY.data.stage])
	stage_camera()

func stage_camera()->void:
	game.camera.position=Vector3(180.3,3.2,-40.1)
	game.camera.look_at(Vector3(189,2.3,-48))

func stage_view(title:String)->void:
	ui.clean()
	ui.bar(ui.root,Vector2.ZERO,Vector2(ui.size.x,70),Color("#211c28df"))
	ui.place(ui.label(ui.root,"FERRY FM    /    "+title,22,ui.GOLD,ui.DISPLAY),30,19)
	ui.sound_switch(Vector2(ui.size.x-171,12))
	var high:float=ui.size.y
	ui.bar(ui.root,Vector2(0,high-224),Vector2(ui.size.x,224),Color("#201b29ef"))
	feedback=ui.label(ui.root,"",21,ui.MINT)
	ui.place(feedback,28,high-207,ui.size.x-56,32)
	if game.mode!="encore": ui.place(ui.button(ui.root,"BACK TO DECKS",leave_set),ui.size.x-211,high-74,182,48)

func leave_set()->void:
	radio.music.stop()
	radio.cue.stop()
	stage_offer()

func start_set()->void:
	game.mode="live_set"
	beat_time=0
	hits=0
	last_hit=-1
	last_beat=-1
	radio.score(-7,true)
	render_set()

func render_set()->void:
	stage_view("LIVE MIX")
	beats.clear()
	var width:float=minf(70,(ui.size.x-130)/8)
	for i in 8: beats.append(ui.bar(ui.root,Vector2(30+i*(width+6),ui.size.y-157),Vector2(width,15),Color("#675b62")))
	ui.place(ui.button(ui.root,"TAP BEAT   [E]",tap,true),28,ui.size.y-86,250,56)
	caption=ui.label(ui.root,"",15,ui.PAPER)
	ui.place(caption,30,ui.size.y-129)
	set_meter()

func set_meter()->void:
	var n:=floori(beat_time/BEAT)
	feedback.text=("COUNT IN   %d / 4"%mini(4,n+1)) if n<4 else ("ON AIR   %d / 4 hits"%hits)
	var slot:=maxi(0,n-4)
	for i in beats.size(): beats[i].color=ui.GOLD if n>=4 and i==slot else Color("#536365")
	caption.text="Wait for the count. Tap E or the pad as each block lights." if n<4 else "Four hits in eight beats. Listen for the drum."

func tap()->void:
	if game.mode!="live_set": return
	var beat:=roundi(beat_time/BEAT)
	if beat<4 or beat>11 or beat==last_hit: return
	if absf(beat_time-beat*BEAT)>WINDOW: return
	last_hit=beat
	hits+=1
	radio.motif([76])
	if hits>=4: win()
	else: set_meter()

func start_chant()->void:
	game.mode="chant"
	answer.clear()
	render_chant()
	radio.speak([STORY.data.crowd])
	radio.motif([57,57,72])

func render_chant()->void:
	stage_view("CROWD MIC")
	feedback.text="Call the ident back   /   LOW · LOW · HIGH"
	var line:Label=ui.label(ui.root,"CROWD   "+(" · ".join(answer.map(func(n:int):return "LOW" if n==57 else "HIGH"))),19,ui.PAPER)
	ui.place(line,30,ui.size.y-151)
	ui.place(ui.button(ui.root,"LOW   [1]",chant_note.bind(57),true),28,ui.size.y-86,155,56)
	ui.place(ui.button(ui.root,"HIGH   [2]",chant_note.bind(72)),195,ui.size.y-86,155,56)

func chant_note(note:int)->void:
	if game.mode!="chant": return
	answer.append(note)
	radio.motif([note])
	if answer.size()==3:
		if answer==[57,57,72]:
			win()
			return
		answer.clear()
		render_chant()
		feedback.text="The back row missed it. Call LOW · LOW · HIGH again."
	else: render_chant()

func win()->void:
	if not game.mode in ["live_set","chant"] or game.city.active!=game.city.FEST or game.city.step!=1: return
	game.advance_job()
	game.mode="encore"
	beat_time=0
	render_encore()
	radio.music.stop()
	radio.sting(ENCORE)
	radio.speak([STORY.data.encore])

func render_encore()->void:
	stage_view("ENCORE")
	feedback.text="THE RIVER IS SINGING"
	var line:Label=ui.label(ui.root,"Tani Rao   /   "+str(STORY.data.encore[1]),18,ui.PAPER,ThemeDB.fallback_font)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.place(line,28,ui.size.y-155,ui.size.x-60,78)
	ui.place(ui.button(ui.root,"VIEW ₹450 RECEIPT",collect,true),28,ui.size.y-76,239,52)

func collect()->void:
	if game.mode!="encore": return
	sync_show()
	game.event_dialog()

func update(dt:float)->void:
	if game.mode=="intro":
		elapsed+=dt
		game.street.districts.animate(elapsed)
		if keyed:
			if elapsed>=1.8: finish_intro()
		else:
			move_camera(clampf(elapsed/shot_time,0,1))
			if elapsed>=shot_time and intro_index<2:
				intro_index+=1
				show_shot()
	elif game.mode=="live_set":
		beat_time+=dt
		var n:=floori(beat_time/BEAT)
		if n!=last_beat:
			last_beat=n
			game.chime(760 if n%4==0 else 520)
		set_meter()
		update_lights(beat_time)
		if beat_time>11*BEAT+WINDOW:
			game.mode="offbeat"
			radio.music.stop()
			retry_view()
	elif game.mode=="encore":
		beat_time+=dt
		update_lights(beat_time)
	elif dark:
		update_lights(Time.get_ticks_msec()*.001)

func retry_view()->void:
	ui.dialog("FERRY FM   /   SECOND TAKE","THE FERRY STOLE YOUR BEAT","",[["TAKE ANOTHER COUNT",start_set],["LEAD THE CHANT",start_chant],["BACK TO DECKS",stage_offer]],"The receiver is still locked.",[STORY.data.retry])
