extends Node3D
# The last six contracts share the riverside screening, but have no unlock order.
const RACE:=12
const TAIL:=13
const DANCE:=14
const LAKE:=15
const LAMP:=16
const FILM:=17
const FLOATS:=[Vector3(334,-.45,-72),Vector3(352,-.45,-86),Vector3(358,-.45,-68)]
const RUN:=[Vector3(46,0,-72),Vector3(46,0,-90),Vector3(94,0,-90),Vector3(94,0,-46),Vector3(142,0,-46),Vector3(142,0,-21),Vector3(96,0,-21)]
const DROP:=[Vector3(142,0,-76),Vector3(142,0,-50),Vector3(98,0,-50),Vector3(98,0,-21),Vector3(48,0,-21)]
var g:Node
var c
var auto:Node3D
var sedan:Node3D
var arch:=Node3D.new()
var floats:Array[Node3D]=[]
var box:=Node3D.new()
var stage:=preload("res://scripts/premiere_stage.gd").new()
var race_length:=0.
var reason:=""
var previous_speed:=0.

func setup(owner_game:Node)->void:
	g=owner_game
	c=g.city
	for i in range(1,RUN.size()): race_length+=RUN[i].distance_to(RUN[i-1])
	auto=g.street.make_auto()
	sedan=g.life.make_car("c32d46",false)
	for car in [auto,sedan]:
		car.collision_layer=0
		car.collision_mask=0
		car.reparent(self,false)
		car.remove_from_group("traffic")
		car.hide()
		g.street.part(car,"box",Vector3(0,1.19,1.34 if car==auto else 1.91),Vector3(1.5,.17,.045),"ffc051")
	g.showdown.sign_on(auto,"CHOTU  /  07",Vector3(0,2.48,1.18))
	g.showdown.sign_on(sedan,"RX  4500",Vector3(0,1.2,1.94))
	add_child(arch)
	for side in [-1,1]:
		g.street.part(arch,"box",Vector3(side*4.45,2,0),Vector3(.19,4,.19),"283143")
		for j in 5:
			g.street.part(arch,"box",Vector3(side*4.45,.45+j*.77,0),Vector3(.23,.44,.23),"ff7996")
	g.street.part(arch,"box",Vector3(0,4.1,0),Vector3(9.1,.65,.24),"282342")
	for j in 18:
		g.street.part(arch,"box",Vector3(-4.25+j*.5,4.44,0),Vector3(.49,.16,.27),"fac453" if j%2 else "f478ac")
	g.showdown.sign_on(arch,"NAGAR    /    SPRINT",Vector3(0,4.08,.14))
	for p in FLOATS:
		var buoy:=Node3D.new()
		add_child(buoy)
		floats.append(buoy)
		buoy.position=p
		g.street.part(buoy,"tube",Vector3.ZERO,Vector3(1.6,.44,1.6),"ff7733")
		g.street.part(buoy,"tube",Vector3.UP*.32,Vector3(.96,.19,.96),"fff0b9")
		g.street.part(buoy,"tube",Vector3.UP*1.1,Vector3(.05,1.8,.05),"393649")
		g.street.part(buoy,"box",Vector3(.38,1.7,0),Vector3(.76,.46,.06),"ff534b")
	add_child(box)
	g.street.part(box,"box",Vector3.ZERO,Vector3(.86,.45,.52),"83563b")
	for x in [-.29,.29]: g.street.part(box,"box",Vector3(x,0,0),Vector3(.06,.48,.56),"ffd382")
	g.showdown.sign_on(box,"FRAGILE",Vector3(0,0,.27))
	add_child(stage)
	stage.setup(g)
	sync()

func active()->bool: return g.city_mode and c.active>=RACE

func sync()->void:
	visible=active()
	if not visible: return
	stage.sync()
	auto.visible=c.active==RACE
	sedan.visible=c.active==TAIL
	arch.visible=c.active==RACE
	box.visible=c.active==LAMP
	for i in floats.size(): floats[i].visible=c.active==LAKE and not collected(i)
	if c.active==RACE:
		move_car(auto,RUN,c.night.get("time",0.)*5.8)
		arch.position=c.target()
		arch.rotation.y=[0.,0.,-PI/2,PI,-PI/2,PI,PI/2][c.step]
	if c.active==TAIL: move_car(sedan,DROP,c.night.get("time",0.)*5.)
	if c.active==LAMP: position_box()

func collected(i:int)->bool: return (int(c.night.get("mask",0)) & (1<<i))!=0

func target()->Vector3:
	if c.step==1:
		if c.active==TAIL: return sedan.position
		if c.active==LAKE:
			var best:=Vector3.INF
			for i in FLOATS.size():
				if not collected(i) and g.player.position.distance_to(FLOATS[i])<g.player.position.distance_to(best): best=FLOATS[i]
			if best!=Vector3.INF: return best
	return c.target()

func label()->String:
	if c.step==0:
		if c.active in [RACE,TAIL,LAMP] and not g.riding: return "BRING A VEHICLE"
		if c.active in [DANCE,LAKE,FILM] and g.riding: return "PARK AT THE MARKER"
	if c.active==LAKE and c.step==1: return "SWIM TO ORANGE FLAGS"
	if c.active==TAIL and c.step==1: return "STAY 9–32 M BACK"
	if c.active==LAMP and c.step>0 and not g.riding: return "BOARD A VEHICLE"
	return c.objective_name()

func action()->String:
	if not active() or not g.near(c.target(),4): return ""
	if c.step==0:
		if g.riding!=(c.active in [RACE,TAIL,LAMP]): return ""
		return c.objective_name()
	if c.active==LAKE and c.step==2 and not g.riding: return "HAND OVER CANS"
	if c.active==TAIL and c.step==2: return "CHECK THE BOOT"
	if c.active==LAMP and c.step==4 and g.riding: return "UNLOAD"
	if c.active==FILM and not g.riding: return "PICK THE CUT"
	return ""

func interact()->void:
	if action()=="": return
	if g.riding and absf(g.speed)>2:
		g.say("Brake at the marker first.")
		return
	if c.active in [FILM,DANCE]:
		if c.step==0: stage.begin()
		else: stage.choice()
		return
	if c.step==0:
		c.night={"time":0.,"risk":0.,"mask":0,"condition":100.}
		previous_speed=0
		if c.active==RACE:
			g.player.position=Vector3(49.5,.04,-72)
			g.player.rotation.y=0
			g.yaw=0
			g.camera_update(1)
		elif c.active==TAIL:
			g.player.rotation.y=PI
			g.yaw=PI
			g.camera_update(1)
		g.advance_job()
		sync()
		g.say({RACE:"Go! Beat Chotu through six arches.",TAIL:"Stay 9–32 m behind the red car. Give him space.",LAKE:"Three flags, any order. Get back to shore in 53 seconds.",LAMP:"Keep it under 36 km/h. Watch the lamp meter."}[c.active])
	else: complete()

func complete()->void:
	hide()
	g.advance_job()

func move_car(car:Node3D,path:Array,distance:float)->bool:
	for i in range(1,path.size()):
		var a:Vector3=path[i-1]
		var b:Vector3=path[i]
		var length:=a.distance_to(b)
		if distance<length:
			car.position=a.lerp(b,distance/length)
			car.rotation.y=atan2(a.x-b.x,a.z-b.z)
			if i+1<path.size() and length-distance<3:
				var turn:Vector3=b-path[i+1]
				car.rotation.y=lerp_angle(car.rotation.y,atan2(turn.x,turn.z),1.-(length-distance)/3.)
			return false
		distance-=length
	car.position=path[-1]
	return true

func position_box()->void:
	box.rotation.y=g.player.rotation.y
	box.position=g.player.position+Vector3(0,1.03,.85).rotated(Vector3.UP,box.rotation.y)
	if not g.motors.selected.is_empty(): box.position.y=g.player.position.y+2.25
	if c.step==0 or not g.riding: box.position=c.target()+Vector3(2,.28,0)

func tick(dt:float)->void:
	if not active(): return
	if c.active==LAKE:
		for f in floats: f.position.y=-.41+.09*sin(g.street.time*3+f.position.x)
	if c.active==LAMP: position_box()
	if c.step==0 or c.active in [DANCE,FILM]: return
	var data:Dictionary=c.night
	data.time=float(data.time)+dt
	match c.active:
		RACE:
			if move_car(auto,RUN,data.time*5.8):
				fail("Chotu got to Violet first. Brake before the corners and cut inside his line.")
			elif g.riding and g.near(c.target(),5.6):
				if c.step==6: complete()
				else:
					g.advance_job()
					sync()
		TAIL:
			if c.step!=1: return
			var arrived:=move_car(sedan,DROP,data.time*5.)
			var gap:float=g.player.position.distance_to(sedan.position)
			var exposed:=gap<9 or gap>32
			data.risk=clampf(data.risk+dt*(1. if exposed else -1.6),0,4)
			if data.risk>=4: fail("Rex spotted you in the mirror. Leave at least nine metres." if gap<9 else "You lost the sedan. Keep the red car within 32 metres.")
			elif arrived and gap<=32:
				g.advance_job()
				g.say("He’s gone inside. Check the boot beside Seva Clinic.")
		LAKE:
			if data.time>53:
				fail("Water got through the seals. Swim a triangle and leave the nearest can for last.")
				return
			if c.step==1 and not g.riding and g.Region.swimming(g.player.position):
				for i in FLOATS.size():
					if not collected(i) and g.near(FLOATS[i],2.6):
						data.mask=int(data.mask)|(1<<i)
						floats[i].hide()
						g.chime(720)
						if data.mask==7:
							g.advance_job()
							g.say("All three! Get back to the ramp and hand them over.")
						else: g.save_run()
		LAMP:
			var speed:float=absf(g.speed)
			if g.riding:
				data.condition-=maxf(0,speed-10)*dt*3.2
				if previous_speed-speed>2.5: data.condition-=(previous_speed-speed)*4
				if data.condition<=0:
					fail("The bulb cracked. Ease off the throttle before the turn and stay below 36 km/h.")
					return
				if c.step<4 and g.near(c.target(),5.2): g.advance_job()
			previous_speed=speed if g.riding else 0.

func status()->String:
	if c.step==0: return ""
	var d:Dictionary=c.night
	match c.active:
		RACE: return "GATE %d / 6    •    %.1f s LEFT"%[c.step,maxf(0,race_length/5.8-d.time)]
		TAIL:
			if c.step==1:
				var gap:float=g.player.position.distance_to(sedan.position)
				return "%s  %dm   /   RISK %d%%"%["BACK OFF" if gap<9 else ("CLOSE IN" if gap>32 else "IN RANGE"),roundi(gap),int(d.risk*25)]
		LAKE: return "%d / 3 CANS    •    %ds"%[floats.filter(func(f): return not f.visible).size(),ceili(53-d.time)]
		LAMP: return "BULB %d%%   /   36 km/h MAX"%ceili(d.condition)
	return ""

func fail(why:String)->void:
	reason=why
	c.step=0
	c.night={}
	sync()
	g.stop_motion()
	g.save_run()
	retry_view()

func retry_view()->void:
	g.mode="premiere_retry"
	g.ui.dialog("RIVERSIDE   /   TAKE TWO",c.jobs[c.active].title.to_upper(),reason,[["RETRY AT START",retry],["BACK TO STREET",g.resume_run],["LEAVE MISSION",g.withdraw_job]])

func retry()->void:
	g.park_at(c.target())
	if c.active in [RACE,TAIL,LAMP]:
		g.riding=true
		g.player.position=g.street.scooter.position
		if c.active==RACE: g.player.position.x=49.5
		if c.active==TAIL: g.player.rotation.y=PI
		if c.active==LAMP: g.player.rotation.y=PI
		g.yaw=g.player.rotation.y
		g.camera_update(1)
	g.resume_run()
	g.say("Press E or tap the action to start.")
