extends Node
# Local, periodic engine harmonics. All playback goes through the game's master mix.
var engine:=AudioStreamPlayer.new()
var rubber:=AudioStreamPlayer.new()
var strike:=AudioStreamPlayer.new()
var voices:Dictionary={}
var model:=""
var gear:=0
var game:Node

func setup(g:Node)->void:
	game=g
	for channel in [engine,rubber,strike]:
		add_child(channel)
		channel.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	for kind in ["SEDAN","AUTO","BASANTI"]: voices[kind]=make_clip(kind)
	rubber.stream=make_clip("tyre")
	strike.stream=make_clip("hit")

func make_clip(kind:String)->AudioStreamWAV:
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=16000
	var n:=4800 if kind=="hit" else 16000
	var samples:=PackedByteArray()
	samples.resize(2*n)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1707
	var filtered:=0.
	var frequency:float={"SEDAN":48.,"AUTO":39.,"BASANTI":63.}.get(kind,0.)
	for i in n:
		var t:=float(i)/clip.mix_rate
		var v:=0.
		var noise:=rng.randf_range(-1.,1.)
		filtered=lerpf(filtered,noise,.16)
		var phase:=TAU*frequency*t+.07*sin(TAU*3*t)
		match kind:
			"SEDAN": v=.38*sin(phase)+.28*sin(phase*2)+.13*sin(phase*3.0)+.075*sin(phase*5)
			"AUTO": v=(.53*sin(phase*2)+.2*sin(phase*4)+.10*sin(phase*7))*(.73+.26*sin(phase))
			"BASANTI": v=.34*sin(phase)+.28*sin(phase*2)+.15*sin(phase*3)+.066*sin(phase*6)
			"tyre": v=.25*noise+.2*sin(TAU*843*t+3*sin(TAU*9*t))+.28*filtered
			"hit": v=(filtered*1.65+.52*sin(TAU*(114.-174.*t)*t))*exp(-t*18.)+noise*.35*exp(-t*39.)
		samples.encode_s16(i*2,roundi(clampf(v,-1,1)*29500))
	clip.data=samples
	if kind!="hit":
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=n
	return clip

func impact(amount:float)->void:
	strike.volume_db=lerpf(-19,-5,clampf(amount/13.,0,1))
	strike.play()

func _process(dt:float)->void:
	if game.mode!="run" or not game.riding:
		if engine.playing: engine.stop()
		if rubber.playing: rubber.stop()
		return
	var kind:String="BASANTI" if game.motors.selected=="" else game.motors.cars[game.motors.selected].spec.name
	if model!=kind or not engine.playing:
		model=kind
		engine.stream=voices[kind]
		engine.pitch_scale=.86
		engine.volume_db=-36
		engine.play()
		gear=0
	var speed:=absf(float(game.speed))
	var rpm:=speed*.136
	if kind=="SEDAN":
		if gear<2 and speed>6.5+gear*5: gear+=1
		if gear>0 and speed<4.8+(gear-1)*5: gear-=1
		rpm=speed*.188/(1.+gear*.55)
	var blend:=1.-exp(-dt*8.)
	engine.pitch_scale=lerpf(engine.pitch_scale,.84+rpm,blend)
	engine.volume_db=lerpf(engine.volume_db,-29.+minf(9.,speed*.74),blend)
	var slip:=absf(game.horizontal.dot(game.player.transform.basis.x))
	var scrub:=maxf(smoothstep(.63,1.38,slip),smoothstep(7.,14.,speed) if game.driver_brake else 0.)
	if scrub>.06:
		if not rubber.playing: rubber.play()
		rubber.pitch_scale=.8+.025*speed
		rubber.volume_db=-36.+scrub*17.
	elif rubber.playing: rubber.stop()
