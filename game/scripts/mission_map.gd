class_name MissionMapScreen
extends PanelContainer

const Guide=preload("res://scripts/story_guide.gd")
const CityMap=preload("res://scripts/city_map.gd")
const PAPER:=Color("#faedcf")
const GOLD:=Color("#f6bb48")
const MINT:=Color("#8bd1b2")
const SOFT:=Color("#c6b7bc")
const INK:=Color("#0b1821")
var game:Node
var entries:Array
var rows:Array[Button]=[]
var selected:=-1
var map:=CityMap.new()
var still:TextureRect
var arc_label:Label
var scroll:ScrollContainer
var title_label:Label
var location_label:Label
var next_label:Label
var route_button:Button
var accept_button:Button

static func open(owner_game:Node)->void:
	var ui=owner_game.ui
	ui.clean()
	var dim:ColorRect=ui.bar(ui.root,Vector2.ZERO,ui.size,Color("#140f19d9"))
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var sheet:=MissionMapScreen.new()
	sheet.name="MissionMap"
	sheet.game=owner_game
	if owner_game.map_places:
		for place in owner_game.PLACES:
			sheet.entries.append({"title":place[0],"location":place[2],"start":place[1],"next":place[4],"status":"Tracked" if owner_game.waypoint==owner_game.city.jobs.size()+sheet.entries.size() else "Visit"})
	else:
		sheet.entries=owner_game.mission_directory()
		Guide.decorate(owner_game,sheet.entries)
	ui.root.add_child(sheet)
	var bounds:Vector2=ui.size
	var extent:=Vector2(minf(1350,bounds.x-44),minf(940,bounds.y-34))
	ui.place(sheet,(bounds.x-extent.x)/2.,(bounds.y-extent.y)/2.,extent.x,extent.y)
	sheet.build()

func build()->void:
	var ui=game.ui
	add_theme_stylebox_override("panel",ui.style(INK,Color("#426365"),4,20))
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
	ui.label(heading_text,"PLACES" if game.map_places else "MIRA’S STORY",40,PAPER,ui.DISPLAY)
	var tab:Button=ui.button(heading,"STORY" if game.map_places else "PLACES",switch_tab)
	tab.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	if game.waypoint>=0:
		var clear:Button=ui.button(heading,"CLEAR",game.track_destination.bind(game.waypoint))
		clear.size_flags_vertical=Control.SIZE_SHRINK_CENTER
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
	var preview:=HBoxContainer.new()
	preview.add_theme_constant_override("separation",18)
	chart.add_child(preview)
	if not game.map_places:
		still=TextureRect.new()
		still.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		still.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		still.custom_minimum_size=Vector2(215 if wide else 158,144)
		preview.add_child(still)
	var details:=VBoxContainer.new()
	details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",3)
	preview.add_child(details)
	arc_label=ui.label(details,"",14,MINT)
	title_label=ui.label(details,"",32,PAPER,ui.DISPLAY)
	location_label=ui.label(details,"",14,GOLD)
	location_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	next_label=ui.label(details,"",17,PAPER,ThemeDB.fallback_font)
	next_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var actions:=HBoxContainer.new()
	chart.add_child(actions)
	route_button=ui.button(actions,"SET ROUTE",track,true)
	accept_button=ui.button(actions,"HEAR THE STORY",offer)
	var list:=VBoxContainer.new()
	if wide: list.custom_minimum_size.x=clampf(ui.size.x*.31,325,410)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	content.add_child(list)
	if game.map_places: ui.label(list,"PLACES   /   %d"%entries.size(),16,SOFT)
	else: ui.label(list,"STORYLINES     %02d / %02d COMPLETE"%[entries.filter(func(item): return item.status=="Completed").size(),entries.size()],15,SOFT)
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	list.add_child(scroll)
	var grid:=GridContainer.new()
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.columns=1 if wide or not game.map_places else 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6)
	scroll.add_child(grid)
	rows.resize(entries.size())
	if game.map_places:
		for i in entries.size(): add_row(grid,i)
	else:
		for chapter in Guide.CHAPTERS:
			var header:Label=ui.label(grid,chapter[0],15,Color(chapter[2]))
			header.custom_minimum_size.y=28
			header.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			for i in chapter[1]: add_row(grid,i)
	var index:int=game.map_selection
	if index<0 or index>=entries.size():
		index=0
		if game.city_mode and not game.map_places:
			for candidate in [14,16,15,17,18,19,6,7,8,2,3,4,5,9,10,11,12,13]:
				if entries[candidate].status=="Available":
					index=candidate
					break
		for i in entries.size():
			if entries[i].status in ["Active","Tracked"]:
				index=i
				break
	select_mission(index)
	# The first grid layout is deferred until the viewport has sized the scroll area.
	get_tree().process_frame.connect(reveal_selected,CONNECT_ONE_SHOT)

func reveal_selected()->void:
	if not is_inside_tree() or selected<0: return
	scroll.ensure_control_visible(rows[selected])

func add_row(grid:GridContainer,index:int)->void:
	var ui=game.ui
	var item:Dictionary=entries[index]
	var row:=Button.new()
	row.name="Mission%d"%(index+1)
	row.custom_minimum_size=Vector2(0,46 if game.map_places else 68)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.accessibility_name="%s. %s"%[item.title,item.status]
	row.tooltip_text=str(item.location)
	row.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	row.add_theme_stylebox_override("hover",ui.style(Color("#493643"),GOLD,3))
	grid.add_child(row)
	rows[index]=row
	row.pressed.connect(select_mission.bind(index))
	var strip:=HBoxContainer.new()
	row.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.offset_left=9
	strip.offset_right=-9
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation",7)
	if not game.map_places:
		var photo:=TextureRect.new()
		photo.texture=item.still
		photo.custom_minimum_size=Vector2(88,52)
		photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
		strip.add_child(photo)
	var text:=VBoxContainer.new()
	text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation",0)
	strip.add_child(text)
	var caption:Label=ui.label(text,str(item.title).to_upper(),22,PAPER,ui.DISPLAY)
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if not game.map_places:
		ui.label(text,item.contact+("  /  "+item.status if item.status!="Available" else ""),13,SOFT)
	if game.map_places:
		var pin:Label=ui.label(strip,"%02d"%(index+1),16,MINT)
		pin.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	else:
		var badge:=TextureRect.new()
		badge.texture=item.icon
		badge.modulate=map.pin_color(item)
		badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		badge.custom_minimum_size=Vector2(24,24)
		badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		strip.add_child(badge)

func select_mission(index:int)->void:
	if index<0 or index>=entries.size(): return
	selected=index
	game.map_selection=index
	var item:Dictionary=entries[index]
	map.selected=index
	map.queue_redraw()
	title_label.text=str(item.title).to_upper()
	if game.map_places:
		arc_label.text="DESTINATION   /   %02d"%(index+1)
		location_label.text=str(item.location)+"   /   "+str(item.status)
		next_label.text=str(item.next)
	else:
		still.texture=item.still
		arc_label.text=item.arc+"   /   "+item.contact.to_upper()
		arc_label.add_theme_color_override("font_color",item.tint)
		location_label.text=item.location+("    ₹%d"%game.city.jobs[index-2].pay if index>=2 else "")
		next_label.text=item.next if item.status in ["Active","Locked"] else item.hook
		if item.status=="Locked" and index>=2: next_label.text=item.hook
		accept_button.text="MEET "+game.short_contact(index-2) if index>=2 else "MEET "+item.contact.to_upper()
	scroll.ensure_control_visible.call_deferred(rows[index])
	var story:bool=not game.map_places and index<2
	route_button.visible=game.city.active<0 and item.status not in ["Completed","Locked"]
	route_button.text=("RETURN TO CAMPUS" if game.city_mode else "RESUME STORY") if story else ("CLEAR ROUTE" if item.status=="Tracked" else "SET ROUTE")
	accept_button.visible=route_button.visible and not game.map_places and not story
	if game.city.active>=0 and game.map_places: next_label.text="Finish or leave your current mission to visit."
	for i in rows.size():
		var bg:=Color("#30444a") if i==index else Color("#15272f")
		var edge:=GOLD if i==index else Color("#365057")
		var normal:StyleBoxFlat=game.ui.style(bg,edge,3)
		rows[i].add_theme_stylebox_override("normal",normal)
		rows[i].add_theme_stylebox_override("pressed",normal)

func switch_tab()->void:
	game.map_places=not game.map_places
	game.map_selection=-1
	game.route_map()

func track()->void:
	if game.map_places:
		game.track_destination(game.city.jobs.size()+selected)
	elif selected>=2:
		game.track_destination(selected-2)
	elif game.city_mode:
		game.return_to_story()
	elif selected==1 and game.delivery.available():
		game.salary_offer()
	else: game.resume_run()

func offer()->void:
	if not game.city_mode: game.enter_city(true)
	game.job_offer(selected-2)
