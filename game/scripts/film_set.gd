extends Node3D

const SCRIPT=preload("res://data/on_air.json")
const HOLD:=.75
var game:Node
var pool:=MeshInstance3D.new()
var lamp:=SpotLight3D.new()
var lamp_head:=Node3D.new()
var tint:=StandardMaterial3D.new()
var time:=0.
var holding:=false
var held:=0.
var line_choice:=0

func setup(owner_game:Node)->void:
	game=owner_game
	hide()
	var disk:=CylinderMesh.new()
	disk.top_radius=2.
	disk.bottom_radius=2.
	disk.height=.018
	disk.radial_segments=40
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	pool.mesh=disk
	pool.material_override=tint
	add_child(pool)
	add_child(lamp_head)
	lamp_head.position=Vector3(197,4.7,-69)
	game.street.part(lamp_head,"tube",Vector3.ZERO,Vector3(.7,.8,.7),"353942",Vector3(PI/2,0,0))
	lamp_head.add_child(lamp)
	lamp.spot_range=22
	lamp.spot_angle=16
	lamp.light_energy=4
	for x in [184.,197.]:
		game.street.part(self,"tube",Vector3(x,2.3,-69),Vector3(.13,4.6,.13),"454853")
	game.street.part(self,"box",Vector3(190.5,4.7,-69),Vector3(13.4,.16,.16),"5e6066")
	game.street.part(self,"box",Vector3(190.5,4.2,-69),Vector3(5.8,.85,.16),"4d373c")
	var sign:=Label3D.new()
	sign.text="RAGHAV  /  UNIT 02"
	sign.font=preload("res://art/type/Display.ttf")
	sign.pixel_size=.009
	sign.position=Vector3(190.5,4.2,-68.89)
	add_child(sign)
	for x in [184.,197.]:
		for z in [-60.,-75.,-88.]:
			game.street.part(self,"box",Vector3(x,.36,z),Vector3(.76,.72,.74),"81563a")
			game.street.part(self,"tube",Vector3(x,1.2,z),Vector3(.07,1.68,.07),"50545a")
			game.street.part(self,"box",Vector3(x,2.02,z),Vector3(.62,.40,.32),"3f4148")
	var director:Node3D=game.street.person("b45072","414258","raghav")
	director.reparent(self,false)
	director.position=Vector3(192,0,-89.4)
	director.rotation.y=PI
	game.street.part(self,"box",Vector3(191.7,1.19,-89.1),Vector3(.43,.28,.04),"d2c4ac")

func sync_set()->void:
	visible=game.city_mode and game.city.active==game.city.FILM
	if not visible: holding=false
	pool.visible=visible and game.city.step<2
	lamp.visible=pool.visible

func target()->Vector3:
	var base:Vector3=game.city.target()
	if game.city.step>=2: return base
	var rate:=.60 if game.city.step==0 else .81
	return base+Vector3(2.85*sin(time*rate),0,.60*cos(time*rate))

func action()->String:
	if game.riding: return ""
	if game.city.step==2: return "SAY YOUR LINE" if game.near(target(),3.3) else ""
	return "STRIKE POSE" if not holding and game.near(target(),2.) else ""

func pose()->void:
	if action()!="STRIKE POSE": return
	holding=true
	held=0
	game.say("Hold still in the light.")
	game.chime(520)

func tick(dt:float)->void:
	if not visible: return
	time+=dt
	sync_set()
	if game.city.step>=2: return
	var spot:=target()
	pool.position=spot+Vector3.UP*.045
	lamp_head.look_at(spot)
	var color:=Color("#ffcb56") if game.city.step==0 else Color("#ff80a8")
	tint.albedo_color=Color(color,.52)
	lamp.light_color=color
	if not holding: return
	if game.horizontal.length()>1. or not game.near(spot,2.15):
		holding=false
		game.say(SCRIPT.data.retake[1])
		game.radio.speak([SCRIPT.data.retake])
		return
	held+=dt
	game.avatar.get_node("Torso/RightArm").rotation.x=2.3
	game.avatar.get_node("Torso/LeftArm").rotation.x=.78
	if held>=HOLD:
		holding=false
		game.advance_job()
		game.radio.motif([79,84])
		sync_set()

func mic()->void:
	game.mode="film_mic"
	game.ui.dialog("RIVERSIDE   /   LAST SHOT","YOUR CLOSING LINE","",[["MY KEYS. MY CREW.",poster.bind(0)],["EIGHTY RUPEES.",poster.bind(1)],["BACK TO SET",game.resume_run]],"Choose Mira’s line for the trailer.",[SCRIPT.data.last_line])

func poster(choice:int)->void:
	if game.mode!="film_mic" or game.city.active!=game.city.FILM or game.city.step!=2: return
	line_choice=choice
	game.city.trailer=choice
	game.advance_job()
	game.mode="poster"
	poster_view()
	game.radio.sting(game.broadcast.IDENT)

func poster_view()->void:
	game.camera.position=game.player.position-game.player.transform.basis.z*3+Vector3.UP*1.8
	game.camera.look_at(game.player.position+Vector3.UP*1.2)
	game.ui.dialog("REEL RAGHAV PRESENTS","HERO ENTRY","",[["SEE YOUR FEE",finish]],"Starring Mira Sen   /   Shot on location at Riverside",[SCRIPT.data.poster[line_choice]])

func finish()->void:
	sync_set()
	game.event_dialog()
