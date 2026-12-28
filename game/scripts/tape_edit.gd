extends Control

const NAMES:=["FERRY HORNS","ATTENDANT","REX"]
const LINES:=["Two short blasts. Last ferry, 9:10 pm.","“Gate band kar diya.”","“Counter khula rakh. Refund kal dekhenge.”"]
const COLORS:=[Color("#7edcc1"),Color("#ef92b2"),Color("#ffb568")]
var game:Node
var keep:=[true,true,true]
var buttons:Array[Button]=[]
var caption:Label
var cursor:=-1.0
var playing_clip:=-1
var duration:=2.4
var width:float
var origin:Vector2

func setup(g:Node)->void:
	game=g
	var ui=g.ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	width=minf(ui.size.x-64,920)
	origin=(ui.size-Vector2(width,472))*.5
	var label_at:=func(value,px,y,color,font):
		var l:Label=ui.label(self,value,px,color,font)
		ui.place(l,origin.x,origin.y+y,width,0)
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		return l
	label_at.call("VIOLET ARCADE    /    SIDE B    /    09:10 PM",15,0,ui.MINT,ui.MONO)
	label_at.call("CUT THE TAPE",52,22,ui.PAPER,ui.DISPLAY)
	label_at.call("Tani  /  Keep the time and Rex’s order. Nobody can hear the clerk’s mother.",18,90,ui.PAPER,ui.MONO)
	for i in 3:
		var b:Button=ui.button(self,"",toggle_clip.bind(i))
		b.add_theme_font_size_override("font_size",15)
		ui.place(b,origin.x+i*width/3,origin.y+276,width/3-4,48)
		buttons.append(b)
	caption=label_at.call("",18,342,ui.GOLD,ui.MONO)
	for i in 3:
		var b:Button=ui.button(self,["BACK","PREVIEW","SAVE CUT  [E]"][i],[leave,preview,submit][i],i==2)
		ui.place(b,origin.x+i*width/3,origin.y+415,width/3-4,52)
	refresh()
	preview()

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#071217f5"))
	for i in 3:
		var p:=origin+Vector2(i*width/3,151)
		var w:=width/3-4
		var c:Color=COLORS[i] if keep[i] else Color("#6e7479")
		draw_rect(Rect2(p,Vector2(w,115)),Color(c,.12))
		draw_string(game.ui.MONO,p+Vector2(12,23),"%02d   %s"%[i+1,NAMES[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,15,c)
		for j in 64:
			var a:=float(j)/64
			var h:=absf(sin(a*TAU*(1 if i==0 else 3+i)))*(21+10*sin(j*13.14+i))
			var x:=p+Vector2(9+a*(w-16),68)
			draw_line(x-Vector2(0,h+1),x+Vector2(0,h+1),c,2)
		if not keep[i]: draw_line(p+Vector2(6,108),p+Vector2(w-6,33),Color("#ef92b2"),2)
		if cursor>=0 and int(cursor)==i:
			var head:=p+Vector2(fmod(cursor,1.)*w,0)
			draw_line(head,head+Vector2(0,115),Color.WHITE,3)

func refresh()->void:
	for i in 3: buttons[i].text="%d   %s"%[i+1,"CUT" if keep[i] else "RESTORE"]
	queue_redraw()

func stop()->void:
	cursor=-1
	playing_clip=-1
	game.audio_player.stop()
	game.radio.stop_lines()
	queue_redraw()

func toggle_clip(i:int)->void:
	stop()
	keep[i]=not keep[i]
	refresh()
	caption.text=("Restored  /  " if keep[i] else "Removed  /  ")+LINES[i]

func preview()->void:
	stop()
	cursor=0
	_process(0)

func _process(dt:float)->void:
	if cursor<0: return
	cursor+=dt/duration
	while cursor<3 and not keep[int(cursor)]: cursor=floorf(cursor)+1
	if cursor>=3:
		stop()
		caption.text="Select a clip to cut or restore it. Preview to check your edit."
	elif playing_clip!=int(cursor):
		playing_clip=int(cursor)
		cursor=float(playing_clip)
		duration=2.4
		caption.text=LINES[playing_clip]
		if playing_clip==0: game.play_field_sound(3)
		else:
			game.audio_player.stop()
			game.radio.speak([game.VOICE_CUES.data.tape[playing_clip-1]])
			if game.radio.voice.playing: duration=game.radio.voice.stream.get_length()+.14
	queue_redraw()

func leave()->void:
	stop()
	game.resume_run()

func submit()->void:
	if game.mode!="tape_edit": return
	stop()
	if keep[1]: caption.text="Tani  /  They’ll recognise her voice. Take her out."
	elif not keep[0]: caption.text="Tani  /  Without those horns we can’t prove the time."
	elif not keep[2]: caption.text="Tani  /  We need Rex giving the order. Put him back."
	else:
		leave()
		game.advance_job()

func key(code:Key)->void:
	match code:
		KEY_1,KEY_2,KEY_3: toggle_clip(code-KEY_1)
		KEY_SPACE: preview()
		KEY_E: submit()
		KEY_ESCAPE,KEY_P: leave()
