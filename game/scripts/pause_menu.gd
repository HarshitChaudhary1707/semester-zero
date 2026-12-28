extends RefCounted

const GOLD:=Color("ffbe65")
const MINT:=Color("7be2cd")
const INK:=Color("0b1821")
const WHITE:=Color("fff3dc")

static func open(g:Node,options:bool)->void:
	var ui=g.ui
	ui.clean()
	var size:Vector2=ui.size
	var w:=minf(size.x-48,610)
	var x:=maxf(24,(size.x-w)*.12)
	var top:float=(size.y-624)*.5
	ui.bar(ui.root,Vector2.ZERO,size,Color("08162266")).mouse_filter=Control.MOUSE_FILTER_STOP
	ui.bar(ui.root,Vector2(x,top),Vector2(w,624),Color("0b1821f8"))
	ui.bar(ui.root,Vector2(x,top),Vector2(w,4),MINT)
	x+=32
	w-=64
	ui.place(ui.label(ui.root,"SEMESTER ZERO    /    "+("MAIN MENU" if options and g.settings_from_title else g.Districts.name_at(g.player.position)),16,MINT),x,top+27)
	ui.place(ui.label(ui.root,"SETTINGS" if options else "PAUSED",66,WHITE,ui.DISPLAY),x-2,top+47)
	var cash:Label=ui.label(ui.root,g.money.format_cash(g.wallet()),23,GOLD)
	cash.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.place(cash,x+w-180,top+78,180,38)
	if options and g.settings_from_title: cash.hide()
	if not options:
		var wallet:Button=ui.button(ui.root,"WALLET  "+g.money.format_cash(g.wallet()),g.money.open.bind(g))
		cash.hide()
		ui.place(wallet,x+w-218,top+65,218,48)
	ui.bar(ui.root,Vector2(x,top+132),Vector2(w,1),Color("3b5259"))
	var list:=VBoxContainer.new()
	ui.root.add_child(list)
	list.add_theme_constant_override("separation",8)
	ui.place(list,x,top+155,w,0)
	if options:
		for setting in [["Master volume","level",0,100],["Dialogue volume","speech",0,100],["Music volume","music_gain",0,100],["Camera speed","sensitivity",50,150]]:
			var row:=HBoxContainer.new()
			list.add_child(row)
			row.custom_minimum_size.y=48
			ui.label(row,setting[0],18,WHITE).custom_minimum_size.x=200
			var slider:=HSlider.new()
			slider.min_value=setting[2]
			slider.max_value=setting[3]
			slider.step=5
			var rail:StyleBoxFlat=ui.style(Color("344a51"),Color.TRANSPARENT,3)
			rail.content_margin_top=3
			rail.content_margin_bottom=3
			slider.add_theme_stylebox_override("slider",rail)
			var fill:StyleBoxFlat=rail.duplicate()
			fill.bg_color=MINT
			slider.add_theme_stylebox_override("grabber_area",fill)
			slider.add_theme_stylebox_override("grabber_area_highlight",fill)
			slider.value=g.radio.get(setting[1])
			slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			slider.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			slider.accessibility_name=setting[0]
			row.add_child(slider)
			var readout:Label=ui.label(row,"%d%%"%slider.value,17,MINT)
			readout.custom_minimum_size.x=72
			readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			slider.value_changed.connect(adjust.bind(g.radio,setting[1],readout))
		var toggle:Button=ui.button(list,"",func(): pass)
		toggle.text="SOUND    "+("OFF" if g.radio.muted else "ON")
		toggle.pressed.connect(func():
			g.radio.toggle()
			toggle.text="SOUND    "+("OFF" if g.radio.muted else "ON"))
		var radar:Button=ui.button(list,"",func(): pass)
		radar.text=radar_title(g.radio)
		radar.pressed.connect(func():
			if not g.radio.show_map:
				g.radio.show_map=true
				g.radio.rotate_map=true
			elif g.radio.rotate_map: g.radio.rotate_map=false
			else: g.radio.show_map=false
			g.radio.store_preferences()
			radar.text=radar_title(g.radio))
		ui.button(list,"CONTROLS",g.controls)
		ui.button(list,"BACK",g.settings_back,true)
	else:
		var actions:Array=[["RESUME",g.resume_run],["MAP & MISSIONS",g.route_map],["SETTINGS",g.settings]]
		if g.city_mode:
			if g.city.active>=0: actions.append(["CURRENT MISSION",g.city_board])
			if g.city.active<0: actions.append(["RETURN TO CAMPUS",g.return_to_story])
		else:
			actions.append(["EXPLORE CITY",g.enter_city])
			if g.finished and g.delivery.available(): actions.append(["PEHLI SALARY",g.salary_offer])
			elif g.finished and not g.delivery.active(): actions.append(["PAYMENT RECEIPT",g.payment_receipt])
			if g.finished and not g.delivery.active(): actions.append(["EXTRAS",g.extras])
		for item in actions:
			var b:Button=ui.button(list,item[0],item[1],list.get_child_count()==0)
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y=49
		list.get_child(0).grab_focus()
		ui.bar(ui.root,Vector2(x,top+480),Vector2(w,2),Color("3b5259"))
		ui.bar(ui.root,Vector2(x,top+480),Vector2(w*g.city.done.size()/g.city.jobs.size(),2),MINT)
		var info:String=g.city.aftermath() if g.city_mode else "Attendance %d%%    /    Debt ₹2,00,000"%g.attendance
		if g.has_target(): info=g.destination_name()+"   •   %d m"%roundi(g.player.position.distance_to(g.objective()))
		var footer:Label=ui.label(ui.root,info,16,WHITE)
		footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		ui.place(footer,x,top+530,w,74)
		ui.place(ui.label(ui.root,"%02d / %02d   CITY MISSIONS COMPLETE"%[g.city.done.size(),g.city.jobs.size()],15,MINT),x,top+498)

static func adjust(value:float,radio:Node,key:String,readout:Label)->void:
	radio.set(key,int(value))
	readout.text="%d%%"%value
	radio.store_preferences()

static func radar_title(r:Node)->String:
	return "RADAR    "+(("ROTATING" if r.rotate_map else "NORTH UP") if r.show_map else "OFF")
