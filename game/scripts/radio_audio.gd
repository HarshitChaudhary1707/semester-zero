extends Node

signal turn_started(index:int)

const PREFS:="user://radio_audio.cfg"
var voice:=AudioStreamPlayer.new()
var music:=AudioStreamPlayer.new()
var cue:=AudioStreamPlayer.new()
var lines:Array[AudioStream]=[]
var turn_indices:Array[int]=[]
var pause_between:=Timer.new()
var muted:=false
var level:=100
var sensitivity:=100
var show_map:=true
var rotate_map:=true
var speech:=100
var music_gain:=100
var music_level:=-13.0

func _ready()->void:
	for player in [voice,music,cue]:
		add_child(player)
		player.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	voice.volume_db=-1
	cue.volume_db=-6
	add_child(pause_between)
	pause_between.one_shot=true
	pause_between.wait_time=.22
	pause_between.timeout.connect(next_line)
	voice.finished.connect(line_ended)
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)==OK:
		muted=cfg.get_value("audio","muted",false)
		level=cfg.get_value("audio","level",100)
		sensitivity=cfg.get_value("view","speed",100)
		show_map=cfg.get_value("view","map",true)
		rotate_map=cfg.get_value("view","rotate",true)
		speech=cfg.get_value("audio","speech",100)
		music_gain=cfg.get_value("audio","music_gain",100)
	apply_mix()

func apply_mix()->void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxi(1,level)*.01))
	AudioServer.set_bus_mute(0,muted or level==0)
	voice.volume_db=-1+linear_to_db(maxf(.00001,speech*.01))
	music.volume_db=mix_target()

func mix_target()->float:
	return music_level+linear_to_db(maxf(.00001,music_gain*.01))-(5 if voice.playing and speech>0 else 0)

func toggle()->void:
	muted=not muted
	store_preferences()

func store_preferences()->void:
	apply_mix()
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","muted",muted)
	cfg.set_value("audio","level",level)
	cfg.set_value("view","speed",sensitivity)
	cfg.set_value("view","map",show_map)
	cfg.set_value("view","rotate",rotate_map)
	cfg.set_value("audio","speech",speech)
	cfg.set_value("audio","music_gain",music_gain)
	cfg.save(PREFS)

func stop_lines()->void:
	voice.stop()
	pause_between.stop()
	lines.clear()
	turn_indices.clear()
	turn_started.emit(-1)

func speak(exchange:Array)->void:
	stop_lines()
	for i in exchange.size():
		var turn:Array=exchange[i]
		var key: String=(str(turn[0])+"|"+str(turn[1])).md5_text().left(14)
		var path:="res://audio/voice/"+key+".mp3"
		if ResourceLoader.exists(path):
			lines.append(load(path))
			turn_indices.append(i)
	next_line()

func next_line()->void:
	if lines.is_empty(): return
	voice.stream=lines.pop_front()
	voice.play()
	turn_started.emit(turn_indices.pop_front())

func line_ended()->void:
	turn_started.emit(-1)
	if not lines.is_empty(): pause_between.start()

func score(level:float,restart:=false)->void:
	if not music.playing or restart:
		var track:AudioStreamMP3=preload("res://audio/river_mix.mp3")
		track.loop=true
		music.stream=track
		music.play()
	music_level=level
	music.volume_db=mix_target()

func _process(dt:float)->void:
	if music.playing:
		music.volume_db=move_toward(music.volume_db,mix_target(),dt*20)

func sting(track:AudioStream)->void:
	cue.stream=track
	cue.play()

func motif(notes:Array)->void:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	var samples:=PackedByteArray()
	var frames:=int(notes.size()*.32*wav.mix_rate)
	samples.resize(frames*2)
	for i in frames:
		var t:=float(i)/wav.mix_rate
		var note:=mini(int(t/.32),notes.size()-1)
		var local:=fmod(t,.32)
		var hz:=440.*pow(2.,(float(notes[note])-69.)/12.)
		var env:=minf(1,local*120)*exp(-local*10)
		samples.encode_s16(i*2,int(15500*env*(sin(TAU*hz*local)+.24*sin(2*TAU*hz*local))))
	wav.data=samples
	sting(wav)
