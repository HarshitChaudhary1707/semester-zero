class_name MissionMapScreen
extends PanelContainer

const CityMap=preload("res://scripts/city_map.gd")
const PAPER:=Color("#faedcf")
const GOLD:=Color("#f6bb48")
const MINT:=Color("#8bd1b2")
const SOFT:=Color("#c6b7bc")
const INK:=Color("#211a23")
var game:Node
var entries:Array
var rows:Array[Button]=[]
var selected:=-1
var map:=CityMap.new()
var title_label:Label
var location_label:Label
var next_label:Label

static func open(owner_game:Node)->void:
	var ui=owner_game.ui
	ui.clean()
	var dim:ColorRect=ui.bar(ui.root,Vector2.ZERO,ui.size,Color("#140f19d9"))
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var sheet:=MissionMapScreen.new()
	sheet.name="MissionMap"
	sheet.game=owner_game
	sheet.entries=owner_game.mission_directory()
	ui.root.add_child(sheet)
	var bounds:Vector2=ui.size
	var extent:=Vector2(minf(1350,bounds.x-44),minf(940,bounds.y-34))
	ui.place(sheet,(bounds.x-extent.x)/2.,(bounds.y-extent.y)/2.,extent.x,extent.y)
	sheet.build()

func build()->void:
	var ui=game.ui
	add_theme_stylebox_override("panel",ui.style(INK,Color("#856c6d"),4,20))
	var page:=VBoxContainer.new()
	page.add_theme_constant_override("separation",10)
	add_child(page)
	var heading:=HBoxContainer.new()
	page.add_child(heading)
	var heading_text:=VBoxContainer.new()
	heading_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading_text.add_theme_constant_override("separation",0)
	heading.add_child(heading_text)
	ui.label(heading_text,"NOVA NAGAR",14,GOLD)
	ui.label(heading_text,"MISSION MAP",40,PAPER,ui.DISPLAY)
	var back:Button=ui.button(heading,"BACK",game.close_map)
	back.custom_minimum_size=Vector2(104,44)
	back.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var wide:bool=ui.landscape
	var content:BoxContainer=HBoxContainer.new() if wide else VBoxContainer.new()
	content.add_theme_constant_override("separation",20 if wide else 10)
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	page.add_child(content)
	var chart:=VBoxContainer.new()
	chart.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chart.add_theme_constant_override("separation",6)
	content.add_child(chart)
	map.name="StreetMap"
	map.game=game
	map.full=true
	map.entries=entries
	map.clip_contents=true
	map.custom_minimum_size.y=220 if wide else clampf(ui.size.y*.30,235,320)
	map.size_flags_vertical=Control.SIZE_EXPAND_FILL
	map.mission_pressed.connect(select_mission)
	chart.add_child(map)
	var legend:Label=ui.label(chart,"Numbered pins · mission starts     Gold ring · next objective",14,SOFT)
	legend.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var details:=VBoxContainer.new()
	details.add_theme_constant_override("separation",2)
	chart.add_child(details)
	title_label=ui.label(details,"",27,GOLD,ui.DISPLAY)
	location_label=ui.label(details,"",15,MINT)
	location_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	next_label=ui.label(details,"",17,PAPER,ThemeDB.fallback_font)
	next_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var list:=VBoxContainer.new()
	if wide: list.custom_minimum_size.x=clampf(ui.size.x*.31,325,410)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	content.add_child(list)
	ui.label(list,"MISSIONS   /   %d"%entries.size(),16,SOFT)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	list.add_child(scroll)
	var grid:=GridContainer.new()
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.columns=1 if wide else 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6)
	scroll.add_child(grid)
	for i in entries.size(): add_row(grid,i)
	var index:int=game.map_selection
	if index<0 or index>=entries.size():
		index=0
		for i in entries.size():
			if entries[i].status in ["Active","Next"]:
				index=i
				break
	select_mission(index)

func add_row(grid:GridContainer,index:int)->void:
	var ui=game.ui
	var item:Dictionary=entries[index]
	var row:=Button.new()
	row.name="Mission%d"%(index+1)
	row.custom_minimum_size=Vector2(0,46)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.accessibility_name="%d. %s. %s"%[index+1,item.title,item.status]
	row.tooltip_text=str(item.location)
	row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("hover",ui.style(Color("#493643"),GOLD,3))
	grid.add_child(row)
	rows.append(row)
	row.pressed.connect(select_mission.bind(index))
	var strip:=HBoxContainer.new()
	row.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.offset_left=9
	strip.offset_right=-9
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation",7)
	ui.label(strip,"%02d"%(index+1),16,GOLD)
	var caption:Label=ui.label(strip,str(item.title),23,PAPER,ui.DISPLAY)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.label(strip,str(item.status),13,CityMap.status_color(item.status))

func select_mission(index:int)->void:
	if index<0 or index>=entries.size(): return
	selected=index
	game.map_selection=index
	var item:Dictionary=entries[index]
	map.selected=index
	map.queue_redraw()
	title_label.text="%02d   %s"%[index+1,str(item.title).to_upper()]
	location_label.text=str(item.location)+"   /   "+str(item.status)
	next_label.text=str(item.next)
	for i in rows.size():
		var bg:=Color("#513b36") if i==index else Color("#2e2630")
		var edge:=GOLD if i==index else Color("#58494f")
		var normal:StyleBoxFlat=game.ui.style(bg,edge,3)
		rows[i].add_theme_stylebox_override("normal",normal)
		rows[i].add_theme_stylebox_override("pressed",normal)
