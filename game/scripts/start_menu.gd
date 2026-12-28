extends RefCounted

const ThemeColors=preload("res://scripts/pause_menu.gd")
const MINT=ThemeColors.MINT
const GOLD=ThemeColors.GOLD
const INK=ThemeColors.INK
const WHITE=ThemeColors.WHITE

# Read the save without mounting a vehicle, moving actors or starting mission clocks.
static func progress(g:Node)->Dictionary:
	var cfg:=ConfigFile.new()
	var saved:bool=cfg.load(g.save_path)==OK and cfg.has_section_key("day","pos")
	var city=g.CityState.new()
	var delivery=g.Delivery.new()
	var finished:=false
	var checkpoint:="HOSTEL B"
	if saved:
		city.restore(cfg.get_value("day","city",{}))
		delivery.restore(cfg.get_value("day","delivery",{}))
		finished=cfg.get_value("day","finished",false)
		checkpoint=g.Districts.name_at(cfg.get_value("day","pos"))
		if cfg.get_value("day","city_mode",false):
			if city.active>=0: checkpoint=city.jobs[city.active].title
		elif delivery.active(): checkpoint=delivery.details.title
		elif not finished: checkpoint=g.mission.title
	return {"saved":saved,"checkpoint":checkpoint.to_upper(),"count":city.done.size()+int(finished)+int(delivery.earnings()>0),
		"total":city.jobs.size()+2,"cash":g.money.format_cash(int(g.mission.cash)+city.earned()+delivery.earnings())}

static func open(g:Node)->void:
	var ui=g.ui
	var save:=progress(g)
	var size:Vector2=ui.size
	var wide:bool=ui.landscape
	ui.bar(ui.root,Vector2.ZERO,size,INK)
	var art:=TextureRect.new()
	art.texture=preload("res://art/campus.jpg")
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(art)
	var width:=maxf(size.x,size.y*1.77) if wide else size.x*1.64
	var height:=size.y if wide else minf(size.y*.58,width*.61)
	ui.place(art,size.x-width,0,width,height)
	var fade:=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.fill_to=Vector2.RIGHT if wide else Vector2.DOWN
	fade.gradient.offsets=PackedFloat32Array([0,.30,.43,.64,1] if wide else [0,.40,.66,.94,1])
	fade.gradient.colors=PackedColorArray([INK,Color(INK,.97),Color(INK,.75),Color(INK,0),Color(INK,0)] if wide else [Color(INK,0),Color(INK,.04),Color(INK,.55),INK,INK])
	var shade:=TextureRect.new()
	shade.texture=fade
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.root.add_child(shade)
	ui.place(shade,0,0,size.x,height)
	var panel:=Control.new()
	ui.root.add_child(panel)
	var scale_factor:=minf(size.y/720.,size.x/1080.) if wide else minf((size.x-84)/452.,size.y/984.)
	panel.scale=Vector2.ONE*scale_factor
	panel.position=Vector2(size.x*.06,(size.y-602*scale_factor)*.5) if wide else Vector2((size.x-452*scale_factor)*.5,size.y-647*scale_factor)
	if not wide: ui.bar(panel,Vector2(-9,-6),Vector2(337,36),Color(INK,.92))
	var bars:=[7,15,25,12,21,8,16,6]
	for i in bars.size():
		ui.bar(panel,Vector2(5*i,12-bars[i]*.5),Vector2(3,bars[i]),MINT)
	ui.place(ui.label(panel,"91.6 FM    /    NOVA NAGAR",16,MINT),54,1)
	ui.place(ui.label(panel,"SEMESTER",121,WHITE,ui.DISPLAY),-4,27)
	ui.place(ui.label(panel,"ZERO",138,GOLD,ui.DISPLAY),-5,111)
	ui.place(ui.label(panel,"%02d / %02d  MISSIONS"%[save.count,save.total],17,WHITE),0,288)
	var cash:Label=ui.label(panel,save.cash,20,MINT)
	cash.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.place(cash,240,284,212,29)
	var stride:float=456./save.total
	for i in save.total:
		ui.bar(panel,Vector2(i*stride,322),Vector2(stride-4,5),MINT if i<save.count else Color("38525b"))
	var primary:Button=ui.button(panel,"CONTINUE" if save.saved else "START STORY",g.start_game,true)
	primary.alignment=HORIZONTAL_ALIGNMENT_LEFT
	primary.add_theme_stylebox_override("normal",ui.style(GOLD,Color.TRANSPARENT,3,18))
	primary.add_theme_stylebox_override("hover",ui.style(Color("ffd492"),Color.TRANSPARENT,3,18))
	ui.place(primary,0,362,452,70)
	var checkpoint:Label=ui.label(primary,save.checkpoint+"   →",15,INK)
	checkpoint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	checkpoint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	checkpoint.clip_text=true
	ui.place(checkpoint,154,0,278,70)
	var actions:=[["EXPLORE CITY",g.enter_city],["SETTINGS",g.settings],["REPLAY INTRO" if save.saved else "PLAY INTRO",g.broadcast.start_intro.bind(true)]]
	var buttons:=[primary]
	for i in actions.size():
		var b:Button=ui.button(panel,actions[i][0],actions[i][1])
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_stylebox_override("normal",ui.style(Color("142b36eb"),Color.TRANSPARENT,2,18))
		b.add_theme_stylebox_override("hover",ui.style(Color("244350"),MINT,2,18))
		b.add_theme_color_override("font_hover_color",MINT)
		ui.place(b,0,442+i*56,452,50)
		buttons.append(b)
	for i in buttons.size():
		var b:Button=buttons[i]
		b.focus_neighbor_top=b.get_path_to(buttons[i-1])
		b.focus_neighbor_bottom=b.get_path_to(buttons[(i+1)%buttons.size()])
		b.add_theme_stylebox_override("focus",ui.style(Color.TRANSPARENT,MINT,3))
	if not ui.touch: primary.grab_focus()
