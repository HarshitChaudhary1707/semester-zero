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
	if cfg.load(PREFS)==OK: muted=cfg.get_value("audio","muted",false)
	AudioServer.set_bus_mute(0,muted)

func toggle()->void:
	muted=not muted
	AudioServer.set_bus_mute(0,muted)
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","muted",muted)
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
	music.volume_db=level-5 if voice.playing else level

func _process(dt:float)->void:
	if music.playing:
		music.volume_db=move_toward(music.volume_db,music_level-5 if voice.playing else music_level,dt*20)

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
