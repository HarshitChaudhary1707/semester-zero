extends CanvasLayer

const PAPER := Color("#faedcf")
const GOLD := Color("#f6bb48")
const MINT := Color("#8bd1b2")
const DARK := Color("#241923")
const MUTE := Color("#c4b8b4")
const PORTRAITS = preload("res://art/portraits.jpg")
const STAND_PORTRAITS=preload("res://art/motor_stand_cast.png")
const STAND_CAST:=["Rex","Chotu","Motu"]
const FACES := {"Mira Sen":Vector2i(0,0),"Kabir Sethi":Vector2i(1,0),"Prof. Iyer":Vector2i(0,1),"Pappu Bhaiya":Vector2i(1,1)}
const DISPLAY = preload("res://art/type/Display.ttf")
const MONO = preload("res://art/type/Mono.ttf")
var root := Control.new()
var panel: PanelContainer
var column: VBoxContainer
var landscape := true
var size := Vector2(1280,720)
const Map=preload("res://scripts/city_map.gd")
var health_bar:ColorRect
var vitals:Label
var area_text:Label
var notice:Label
var game: Node
var ride_text: Label
var rear_button: Button
var looking_back:=false
var horn_button: Button
var jump_button:Button
var brake_button: Button
var braking := false
var timer_text: Label
var target_text: Label
var tip_text: Label
var action_btn: Button
var joy: Control
var knob: Panel
var touch := false
var speakers:Array[Label]=[]

func _ready() -> void:
	game = get_parent()
	game.radio.turn_started.connect(highlight_voice)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or (OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0")))

func clean(stop_voice:=true) -> void:
	speakers.clear()
	if stop_voice: game.radio.stop_lines()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in root.get_children():
		root.remove_child(n)
		n.queue_free()
	braking=false
	jump_button=null
	brake_button=null
	horn_button=null
	rear_button=null
	looking_back=false
	joy=null
	action_btn=null
	timer_text=null
	size=get_viewport().get_visible_rect().size
	landscape=size.x>=size.y
	game.release_touches()

func style(bg:Color, edge:=Color.TRANSPARENT, radius:=3, margin:=0) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1 if edge.a>0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left=margin
	s.content_margin_right=margin
	s.content_margin_top=margin
	s.content_margin_bottom=margin
	return s

func label(parent:Control, value:String, px:int, color:=PAPER, font:Font=MONO) -> Label:
	var n:=Label.new()
	n.text=value
	n.add_theme_font_override("font",font)
	n.add_theme_font_size_override("font_size",px)
	n.add_theme_color_override("font_color",color)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n

func place(n:Control,x:float,y:float,w:=0.0,h:=0.0) -> void:
	n.position=Vector2(x,y)
	if w>0 or h>0: n.size=Vector2(w,h)

func bar(parent:Control,pos:Vector2,dims:Vector2,color:Color)->ColorRect:
	var r:=ColorRect.new()
	r.color=color
	r.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	r.position=pos
	r.size=dims
	return r

func button(parent:Control, txt:String, fn:Callable, primary:=false) -> Button:
	var b:=Button.new()
	b.text=txt
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",MONO)
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",style(GOLD if primary else Color("#29202b"),Color("#53434b") if not primary else GOLD,3,12))
	b.add_theme_stylebox_override("hover",style(Color("#ffcf70") if primary else Color("#44343c"),GOLD,3,12))
	b.add_theme_stylebox_override("pressed",style(Color("#d5a03e") if primary else Color("#53404a"),GOLD,3,12))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,DARK if primary else PAPER)
	parent.add_child(b)
	b.pressed.connect(fn)
	return b

func sound_switch(pos:Vector2)->void:
	var toggle:=button(root,"",func(): pass)
	var refresh:=func(): toggle.text="SOUND OFF" if game.radio.muted else "SOUND ON"
	refresh.call()
	toggle.pressed.connect(func(): game.radio.toggle(); refresh.call())
	place(toggle,pos.x,pos.y,145,44)

func title(saved:bool)->void:
	clean()
	var art:=TextureRect.new()
	art.texture=preload("res://art/campus.jpg")
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if not landscape:
		art.size=Vector2(size.x,size.y*0.6)
		art.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		art.size.y=size.y*0.56
		bar(root,Vector2(0,size.y*0.55),Vector2(size.x,size.y*0.45),Color("#231222"))
	var left:=size.x*0.056
	var tag_y:=size.y*0.055
	var stamp:=label(root,"SZ",26,DARK,DISPLAY)
	var mark:=bar(root,Vector2(left,tag_y),Vector2(42,34),GOLD)
	root.move_child(mark,stamp.get_index())
	place(stamp,left+8,tag_y-1)
	place(label(root,"NOVA NAGAR",18),left+56,tag_y+5)
	var issue:=label(root,"DAY 01   /   90",16,PAPER)
	place(issue,size.x-left-issue.get_minimum_size().x,tag_y+6)
	var base:=size.y*0.247 if landscape else size.y*0.49
	var scale_factor:=minf(size.x/1280.0,size.y/720.0) if landscape else minf(size.x/650.0,1.25)
	scale_factor=clampf(scale_factor,0.84,1.36)
	var fs:=int(122*scale_factor)
	place(label(root,"ACT 01    /    FRESH DEBT",17,GOLD),left,base-34*scale_factor)
	var a:=label(root,"SEMESTER",fs,PAPER,DISPLAY)
	place(a,left-4,base-24*scale_factor)
	var b:=label(root,"ZERO",int(fs*1.18),GOLD,DISPLAY)
	place(b,left-4,base+62*scale_factor)
	var y:=base+232*scale_factor
	place(label(root,"32% attendance. ₹2,00,000 in debt.",20,PAPER),left,y)
	place(label(root,"Mira Sen’s first shift starts after class.",18,MUTE),left,y+31)
	var start:=button(root,"RESUME DAY  →" if saved else "START SEMESTER  →",game.start_game,true)
	place(start,left,y+88,250,55)
	place(button(root,"EXPLORE CITY",game.enter_city),left+264,y+88,177,55)
	place(button(root,"CONTROLS",game.controls),left,y+150,145,43)
	place(button(root,"PLAY INTRO",game.broadcast.start_intro.bind(true)),left+156,y+150,145,43)
	sound_switch(Vector2(left+312,y+150))
	var fy:=size.y-55
	bar(root,Vector2(left,fy-12),Vector2(minf(402,size.x-left*2),1),Color("#796573"))
	if fy>y+216: place(label(root,"NOVA NAGAR   /   FIELD TAPES",14,MUTE),left,fy)

func dialog(kicker:String, heading:String, body:String, actions:Array, subtitle:="", exchange:Array=[])->void:
	clean()
	var dim:=bar(root,Vector2.ZERO,size,Color(0.09,0.05,0.11,0.71))
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var center:=CenterContainer.new()
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new()
	panel.custom_minimum_size.x=minf(690 if not exchange.is_empty() else 570,size.x-48)
	panel.add_theme_stylebox_override("panel",style(DARK,Color("#947e6e"),4,28))
	center.add_child(panel)
	column=VBoxContainer.new()
	column.add_theme_constant_override("separation",13)
	panel.add_child(column)
	label(column,kicker,15,GOLD)
	label(column,heading,49,PAPER,DISPLAY)
	for turn in exchange:
		speech_card(str(turn[0]),str(turn[1]))
	if not body.is_empty():
		var p:=label(column,body,20)
		p.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not subtitle.is_empty():
		var sub:=label(column,subtitle,16,MINT)
		sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for idx in range(actions.size()):
		var act:Array=actions[idx]
		button(column,act[0],act[1],idx==0)
	sound_switch(Vector2(size.x-164,12))
	if game.mode=="showdown_card" or (game.mode=="job_offer" and game.selected_job==game.city.SHOWDOWN):
		var replay:=button(root,"REPLAY LINES",game.radio.speak.bind(exchange))
		place(replay,size.x-321,12,149,44)
	game.radio.speak(exchange)

func frame_interview()->void:
	if landscape:
		var center:=panel.get_parent() as CenterContainer
		center.anchor_right=.52
		panel.custom_minimum_size.x=minf(592,size.x*.48)
		(root.get_child(0) as ColorRect).color=Color(.08,.045,.1,.32)
	column.add_theme_constant_override("separation",9)

func highlight_voice(index:int)->void:
	for i in speakers.size():
		var nameplate:=speakers[i]
		var speaker:String=nameplate.get_meta("speaker")
		nameplate.text=speaker.to_upper()+("  /  ON MIC" if i==index else "")
		nameplate.add_theme_color_override("font_color",PAPER if i==index else (MINT if speaker=="Mira Sen" else GOLD))

func speech_card(speaker:String, words:String)->void:
	var is_mira:=speaker=="Mira Sen"
	var wrapper:=PanelContainer.new()
	wrapper.add_theme_stylebox_override("panel",style(Color("#263338") if is_mira else Color("#322a30"),Color("#536469") if is_mira else Color("#57464a"),5,10))
	column.add_child(wrapper)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	wrapper.add_child(row)
	if FACES.has(speaker) or speaker in STAND_CAST:
		var face:=AtlasTexture.new()
		if FACES.has(speaker):
			face.atlas=PORTRAITS
			var cell:=PORTRAITS.get_size()/2
			face.region=Rect2(Vector2(FACES[speaker])*cell,cell)
		else:
			face.atlas=STAND_PORTRAITS
			var side:=STAND_PORTRAITS.get_height()
			face.region=Rect2(STAND_CAST.find(speaker)*side,0,side,side)
		var portrait:=TextureRect.new()
		portrait.texture=face
		portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.custom_minimum_size=Vector2(66,66)
		portrait.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
		portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(portrait)
	else:
		var station:=label(row,"FM" if speaker=="Campus Radio" else speaker.left(2).to_upper(),31,GOLD,DISPLAY)
		station.custom_minimum_size=Vector2(66,66)
		station.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var text_box:=VBoxContainer.new()
	text_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation",3)
	row.add_child(text_box)
	var nameplate:=label(text_box,speaker.to_upper(),14,MINT if is_mira else GOLD)
	nameplate.set_meta("speaker",speaker)
	speakers.append(nameplate)
	var line:=label(text_box,words,20,PAPER,ThemeDB.fallback_font)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func hud()->void:
	clean()
	var box_width:=minf(380,size.x-260)
	bar(root,Vector2(24,22),Vector2(box_width,112),Color("#241923ec"))
	bar(root,Vector2(24,22),Vector2(4,112),GOLD)
	area_text=label(root,"DAY 01   /   CAMPUS",14,GOLD)
	place(area_text,43,34)
	var title_text: String="PEHLI SALARY" if game.delivery.active() else ("PROXY LAG GAYI" if not game.finished else "CAMPUS FREE ROAM")
	if game.city_mode: title_text=str(game.city.jobs[game.city.active].title).to_upper() if game.city.active>=0 else "CITY FREE ROAM"
	place(label(root,title_text,32,PAPER,DISPLAY),41,51)
	target_text=label(root,"",15,MINT)
	place(target_text,43,99)
	if (not game.finished and not game.city_mode) or game.city.active==2: bar(root,Vector2(size.x-242,23),Vector2(80,47),Color("#241923ec"))
	ride_text=label(root,"",19,PAPER)
	ride_text.add_theme_constant_override("outline_size",6)
	ride_text.add_theme_color_override("font_outline_color",DARK)
	place(ride_text,28,190)
	bar(root,Vector2(24,138),Vector2(252,44),Color("#241923ed"))
	vitals=label(root,"",15,PAPER)
	place(vitals,35,143)
	bar(root,Vector2(35,169),Vector2(225,5),Color("#766571"))
	health_bar=bar(root,Vector2(35,169),Vector2(225,5),Color("#83d4a5"))
	health_bar.set_meta("width",225.0)
	notice=label(root,"",18,GOLD)
	notice.add_theme_constant_override("outline_size",5)
	notice.add_theme_color_override("font_outline_color",DARK)
	place(notice,28,223)
	var map:=Map.new()
	map.game=game
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(map)
	place(map,size.x-207,84,182,113)
	var open_map:=Button.new()
	open_map.flat=true
	open_map.tooltip_text="Open mission map"
	open_map.accessibility_name="Open mission map"
	open_map.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	root.add_child(open_map)
	place(open_map,size.x-207,84,182,113)
	open_map.pressed.connect(game.route_map)
	timer_text=label(root,"",26,GOLD,DISPLAY)
	place(timer_text,size.x-226,30)
	place(button(root,"PHONE  [P]" if not touch else "PHONE",game.phone),size.x-155,23,130,47)
	tip_text=label(root,"",17,PAPER)
	tip_text.add_theme_constant_override("outline_size",6)
	tip_text.add_theme_color_override("font_outline_color",DARK)
	tip_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tip_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	place(tip_text,186,size.y-116,size.x-404,73)
	action_btn=button(root,"INTERACT",game.interact,true)
	place(action_btn,size.x-200,size.y-93,174,62)
	if touch:
		jump_button=button(root,"JUMP",game.request_jump)
		place(jump_button,size.x-275,size.y-230,95,48)
		rear_button=button(root,"LOOK BACK",func(): pass)
		place(rear_button,size.x-168,size.y-230,142,48)
		rear_button.visible=game.riding
		rear_button.button_down.connect(func(): looking_back=true)
		rear_button.button_up.connect(func(): looking_back=false)
		horn_button=button(root,"HORN",game.horn)
		place(horn_button,size.x-275,size.y-166,95,55)
		horn_button.visible=game.riding
		brake_button=button(root,"BRAKE",func(): pass)
		place(brake_button,size.x-168,size.y-166,142,55)
		brake_button.button_down.connect(func():
			if game.riding: braking=true
			else: game.dash())
		brake_button.button_up.connect(func(): braking=false)
		joy=Panel.new()
		joy.add_theme_stylebox_override("panel",style(Color("#241923a8"),Color("#fbebcbad"),100))
		root.add_child(joy)
		joy.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(joy,28,size.y-160,132,132)
		knob=Panel.new()
		knob.add_theme_stylebox_override("panel",style(Color("#f9ebcdb0"),Color.TRANSPARENT,100))
		joy.add_child(knob)
		knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(knob,43,43,46,46)
	else:
		place(label(root,"WASD  MOVE     SHIFT  RUN     SPACE  DASH / BRAKE     E  INTERACT     H  HORN     C  LOOK BACK     M  MAP",14,PAPER),25,size.y-40)
