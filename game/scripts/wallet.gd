extends RefCounted

# The balance always comes from the saved mission records. Only the animation is transient.
const GREEN:=Color("79f9a2")
const GOLD:=Color("ffd06a")
const INK:=Color("071519")
const WHITE:=Color("fff6dd")
const DURATION:=3.45
var amount:=0
var shown:=0
var total:=0
var age:=0.
var title:=""
var origin:="run"
var cash:Label
var gain:Label
var banner:Control
var start_y:=0.
var gain_y:=0.
var sounded:=false

static func format_cash(value:int)->String:
	var digits:=str(value)
	var i:=digits.length()-3
	while i>0:
		digits=digits.insert(i,",")
		i-=2
	return "₹"+digits

func reset(balance:int)->void:
	total=balance
	shown=total
	amount=0
	age=0

func paid(g:Node,fee:int,mission:String)->void:
	total=g.wallet()
	amount=fee
	shown=total-fee
	title=mission
	age=0.
	sounded=false

func entries(g:Node)->Array:
	var list:Array=[]
	for index in g.city.done:
		var job:Dictionary=g.city.jobs[index]
		list.append([job.title,int(job.pay),job.speaker])
	var fare:int=g.delivery.earnings()
	if fare>0:
		var tip:int=fare-int(g.delivery.details.fare)
		var source:="Pappu Bhaiya"+("  ·  includes %s tip"%format_cash(tip) if tip>0 else "")
		list.insert(clampi(g.delivery.paid_after,0,list.size()),[g.delivery.details.title,fare,source])
	list.reverse()
	return list

func style_amount(l:Label)->void:
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_constant_override("outline_size",8)
	l.add_theme_color_override("font_outline_color",INK)
	l.add_theme_color_override("font_shadow_color",Color("020d11d9"))
	l.add_theme_constant_override("shadow_offset_y",4)
	l.add_theme_constant_override("shadow_offset_x",2)

func hud(g:Node)->void:
	var ui=g.ui
	if amount==0 or total!=g.wallet(): reset(g.wallet())
	var w:float=ui.size.x
	var y:=286. if g.radio.show_map else 79.
	var hit:=Button.new()
	hit.name="Cash"
	hit.flat=true
	hit.focus_mode=Control.FOCUS_NONE
	hit.accessibility_name="Open wallet, "+format_cash(total)
	hit.tooltip_text="Wallet  [B]"
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","pressed","hover"]: hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	ui.root.add_child(hit)
	ui.place(hit,w-233,y,206,57)
	hit.pressed.connect(open.bind(g))
	cash=ui.label(hit,format_cash(shown),44,GREEN,ui.DISPLAY)
	style_amount(cash)
	ui.place(cash,0,-2,204,57)
	if amount==0: return
	gain=ui.label(ui.root,"+"+format_cash(amount),32,GREEN,ui.DISPLAY)
	style_amount(gain)
	gain_y=y+51
	ui.place(gain,w-233,gain_y,204,46)
	banner=Control.new()
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	banner.name="MissionPassed"
	ui.root.add_child(banner)
	var wide:bool=w>=1100
	start_y=ui.size.y*(.12 if wide else .34)
	var center:float=w*.5+ (60 if wide else -78)
	ui.place(banner,center-215,start_y,430,124)
	var passed:Label=ui.label(banner,"MISSION PASSED",56,GOLD,ui.DISPLAY)
	style_amount(passed)
	passed.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.place(passed,0,0,430,74)
	var sub:Label=ui.label(banner,title.to_upper(),19,WHITE,ui.MONO)
	style_amount(sub)
	sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.place(sub,0,69,430,29)
	for side in [-1,1]:
		var offset:float=side*(sub.get_minimum_size().x*.5+33)
		ui.bar(banner,Vector2(215+offset-18,83),Vector2(36,3),GOLD)
	tick(0)

func tick(dt:float)->void:
	if amount<=0 or not is_instance_valid(banner) or not banner.is_inside_tree(): return
	age+=dt
	var fade:=1.-smoothstep(DURATION-.6,DURATION,age)
	var enter:=1.-pow(1.-clampf(age/.25,0,1),3.)
	shown=total-amount+roundi(amount*smoothstep(.17,1.3,age))
	cash.text=format_cash(shown)
	cash.add_theme_color_override("font_color",GREEN.lerp(WHITE,.8*exp(-pow((age-1.3)*7,2))))
	banner.position.y=start_y-19*(1.-enter)-12*(1.-fade)
	banner.modulate.a=fade*enter
	gain.position.y=gain_y+14*(1.-enter)-10*(1.-fade)
	gain.modulate.a=fade*enter
	if age>=DURATION:
		amount=0
		banner.hide()
		gain.hide()

func open(g:Node)->void:
	if g.mode!="wallet": origin=g.mode
	g.mode="wallet"
	var ui=g.ui
	ui.clean()
	var w:float=minf(660,ui.size.x-48)
	var h:float=minf(634,ui.size.y-48)
	var x:float=(ui.size.x-w)*.5
	var y:float=(ui.size.y-h)*.5
	ui.bar(ui.root,Vector2.ZERO,ui.size,Color("061317ad")).mouse_filter=Control.MOUSE_FILTER_STOP
	ui.bar(ui.root,Vector2(x,y),Vector2(w,h),Color("0b1821fa"))
	ui.bar(ui.root,Vector2(x,y),Vector2(w,4),GREEN)
	ui.place(ui.label(ui.root,"MIRA SEN    /    NOVA NAGAR",15,ui.MINT),x+30,y+24)
	ui.place(ui.label(ui.root,"WALLET",53,WHITE,ui.DISPLAY),x+28,y+46)
	ui.place(ui.button(ui.root,"BACK",back.bind(g)),x+w-148,y+30,118,48)
	var balance:int=g.wallet()
	var earned:int=balance-int(g.mission.cash)
	var width:float=(w-60)/2
	for i in 2:
		var left:float=x+30+i*width
		ui.bar(ui.root,Vector2(left,y+122),Vector2(width-2,94),Color("193336" if i==0 else "182931"))
		ui.place(ui.label(ui.root,["CASH","TOTAL EARNED"][i],15,ui.MINT),left+18,y+135)
		ui.place(ui.label(ui.root,format_cash(balance if i==0 else earned),40,GREEN if i==0 else WHITE,ui.DISPLAY),left+17,y+153)
	ui.place(ui.label(ui.root,"STARTING CASH   "+format_cash(int(g.mission.cash)),15,ui.MUTE),x+30,y+228)
	var payments:=entries(g)
	ui.place(ui.label(ui.root,"PAYMENTS   /   %02d"%payments.size(),16,GOLD),x+30,y+271)
	var scroll:=ScrollContainer.new()
	ui.root.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	ui.place(scroll,x+30,y+301,w-60,h-326)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if payments.is_empty(): ui.label(list,"Your first paid mission will appear here.",18,WHITE)
	for item in payments:
		var row:=PanelContainer.new()
		row.add_theme_stylebox_override("panel",ui.style(Color("172932"),Color.TRANSPARENT,2,12))
		list.add_child(row)
		var strip:=HBoxContainer.new()
		row.add_child(strip)
		var details:=VBoxContainer.new()
		details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		strip.add_child(details)
		ui.label(details,str(item[0]).to_upper(),24,WHITE,ui.DISPLAY)
		ui.label(details,item[2],14,ui.MUTE)
		var fee:Label=ui.label(strip,"+"+format_cash(item[1]),28,GREEN,ui.DISPLAY)
		fee.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func back(g:Node)->void:
	match origin:
		"payment": g.payment_receipt()
		"phone": g.phone()
		_: g.resume_run()
