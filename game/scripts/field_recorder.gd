extends Control

# Ferry FM uses a moving playhead. At the lake, two traces must coincide.
const PERIOD:=2.4
const WINDOW:=.32
var game:Node
var ferry:=false
var elapsed:=0.
var offset_ticks:=-3
var gain_steps:=2
var origin:Vector2
var width:float
var status:Label
var hint:Label
var feedback:=""
var feedback_left:=0.

func setup(g:Node)->void:
	game=g
	ferry=g.mode=="ferry_cue"
	if ferry: game.play_field_sound(3,true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout()

func _exit_tree()->void:
	if ferry and is_instance_valid(game.audio_player): game.audio_player.stop()

func layout()->void:
	for n in get_children():
		remove_child(n)
		n.queue_free()
	var ui=game.ui
	var viewport_size:=get_viewport().get_visible_rect().size
	width=minf(viewport_size.x-68,820)
	origin=(viewport_size-Vector2(width,488))*.5
	ui.place(ui.label(self,"91.6 FM    /    "+("RIVERSIDE" if ferry else "JHEEL TAL"),17,ui.MINT),origin.x,origin.y)
	ui.place(ui.label(self,"LAST FERRY LIVE" if ferry else "JHEEL KA SIGNAL",56,ui.PAPER,ui.DISPLAY),origin.x-2,origin.y+23)
	status=ui.label(self,"",18,ui.GOLD)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.place(status,origin.x+width-255,origin.y,255,28)
	hint=ui.label(self,"",17,ui.PAPER)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.place(hint,origin.x,origin.y+101,width,62)
	if not ferry:
		for i in 4:
			var b:Button=ui.button(self,["A  EARLIER","D  LATER","S  GAIN -","W  GAIN +"][i],key.bind([KEY_A,KEY_D,KEY_S,KEY_W][i]))
			ui.place(b,origin.x+i*(width+8)/4,origin.y+357,(width-24)/4,50)
	var back:Button=ui.button(self,"BACK",game.resume_run)
	ui.place(back,origin.x,origin.y+425,157,58)
	var send:Button=ui.button(self,"GO LIVE   [E]" if ferry else "RECOVER LOG   [E]",submit,true)
	ui.place(send,origin.x+169,origin.y+425,width-169,58)
	refresh()

func refresh()->void:
	if ferry:
		status.text="%02d s LEFT"%ceili(game.city.remaining)
		hint.text="Press E in the green gap between ferry horns to put Mira on air."
	else:
		status.text="TIME %+d   GAIN %+d"%[offset_ticks,gain_steps]
		hint.text="Match the gold recording to the green reference. Shift time with A/D and adjust gain with W/S."
	if feedback_left>0: hint.text=feedback
	queue_redraw()

func tick(dt:float)->void:
	if not ferry and feedback_left<=0: return
	feedback_left=maxf(0,feedback_left-dt)
	if ferry:
		game.city.remaining-=dt
		if game.city.remaining<=0:
			game.city.cancel()
			game.city_event("ferry")
			return
		if elapsed+dt>=PERIOD: game.play_field_sound(3,true)
		elapsed=fmod(elapsed+dt,PERIOD)
	refresh()

func key(code:Key)->void:
	if code in [KEY_ESCAPE,KEY_P]: game.resume_run()
	elif code in [KEY_E,KEY_ENTER,KEY_SPACE]: submit()
	elif not ferry:
		match code:
			KEY_A,KEY_LEFT: offset_ticks=maxi(-6,offset_ticks-1)
			KEY_D,KEY_RIGHT: offset_ticks=mini(6,offset_ticks+1)
			KEY_S,KEY_DOWN: gain_steps=maxi(-3,gain_steps-1)
			KEY_W,KEY_UP: gain_steps=mini(3,gain_steps+1)
		feedback_left=0
		refresh()

func submit()->void:
	if game.mode not in ["ferry_cue","lake_sync"]: return
	if ferry and absf(elapsed-PERIOD*.5)>WINDOW:
		feedback="The horn drowned you out. Wait for the green gap."
	elif not ferry and (offset_ticks!=0 or gain_steps!=0):
		feedback="Line up the peaks first." if offset_ticks!=0 else "Timing locked. Match the height of the peaks."
	else:
		game.resume_run()
		game.advance_job()
		return
	feedback_left=1.3
	game.chime(190)
	refresh()

func trace(t:float)->float:
	return (sin(13*t)+.52*sin(29*t)+.25*cos(47*t))*28

func _draw()->void:
	var ui=game.ui
	draw_rect(Rect2(Vector2.ZERO,size),Color("06121beb"))
	var mid:=origin+Vector2(0,252)
	draw_rect(Rect2(mid-Vector2(0,88),Vector2(width,176)),Color("122d38"))
	for i in 21:
		var at:=mid+Vector2(width*i/20.,0)
		draw_line(at-Vector2(0,88),at+Vector2(0,88),Color("26404b"))
	if ferry:
		var zone:=width*WINDOW/PERIOD
		draw_rect(Rect2(mid+Vector2(width*.5-zone,-88),Vector2(zone*2,176)),Color("247966"))
		for i in 121:
			var x:=float(i)/120
			var h:=3+absf(sin(i*5.2))*68*smoothstep(.125,.29,absf(x-.5))
			draw_line(mid+Vector2(x*width,-h),mid+Vector2(x*width,h),ui.MINT if h<5 else ui.GOLD,3)
		var head:=mid+Vector2(width*elapsed/PERIOD,0)
		draw_line(head-Vector2(0,91),head+Vector2(0,91),Color.WHITE,5)
	else:
		for layer in 2:
			var points:=PackedVector2Array()
			for i in 241:
				var x:=i/240.
				points.append(mid+Vector2(width*x,trace(x-layer*offset_ticks*.027)*(1+layer*gain_steps*.18)))
			draw_polyline(points,ui.MINT if layer==0 else ui.GOLD,6 if layer==0 else 2,true)
