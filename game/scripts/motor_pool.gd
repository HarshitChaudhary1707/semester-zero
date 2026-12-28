extends RefCounted

const AUTO:={"name":"AUTO","size":Vector3(1.67,1.6,2.65),"wheelbase":1.73,"limit":12.8,"accel":4.2,"brake":10.0,"turn":.62,"grip":8.4,"response":1.95}
const CAR:={"name":"SEDAN","size":Vector3(1.84,1.36,3.75),"wheelbase":2.32,"limit":18.0,"accel":5.8,"brake":9.0,"turn":.54,"grip":10.8,"response":1.68}
const RANK_AUTO:=Vector3(51.4,0,-54)
const RANK_CAR:=Vector3(44.4,0,-54)
var cars:Dictionary={}
var selected:=""
var game:Node
var crew:Array[Node3D]=[]

func register(id:String,body:AnimatableBody3D,kind:String,parked:bool)->void:
	body.set_meta("parked",parked)
	cars[id]={"body":body,"spec":AUTO if kind=="auto" else CAR,"dirty":false}

func setup(owner_game:Node)->void:
	game=owner_game
	for i in game.street.cars.size():
		register("campus_auto_%d"%i,game.street.cars[i],"auto",false)
	register("market_car",game.life.traffic[0].body,"car",false)
	register("neon_car",game.life.traffic[2].body,"car",false)
	var auto:AnimatableBody3D=game.street.make_auto()
	auto.position=RANK_AUTO
	auto.get_node("Driver").hide()
	register("rank_auto",auto,"auto",true)
	var car:AnimatableBody3D=game.life.make_car("698ba1",false)
	car.position=RANK_CAR
	register("rank_car",car,"car",true)
	game.street.sign_rank()
	var rex:Node3D=game.street.person("6d2539","302e37","rex")
	rex.position=Vector3(53.7,.06,-52)
	rex.scale=Vector3(1.24,1.06,1.15)
	rex.rotation.y=PI*.65
	var cuff:Node3D=rex.get_node("Torso/RightArm/Forearm")
	game.street.part(cuff,"ball",Vector3(.015,-.25,-.064),Vector3(.105,.12,.10),"b59239")
	game.street.part(cuff,"tube",Vector3(0,-.19,0),Vector3(.099,.031,.109),"d7b758")
	for side in [-1,1]:
		game.street.part(rex,"box",Vector3(side*.082,1.31,-.126),Vector3(.055,.254,.023),"451e2b",Vector3(0,0,-side*.38))
	var head:Node3D=rex.get_node("Head")
	game.street.part(head,"ball",Vector3(0,-.062,-.005),Vector3(.177,.088,.18),"3e2c2e")
	game.street.part(head,"ball",Vector3(0,-.044,-.092),Vector3(.087,.026,.021),"a86d51")
	game.street.part(rex,"box",Vector3(-.16,1.35,-.118),Vector3(.067,.026,.025),"e8c37c")
	crew.append(rex)
	for i in 2:
		var goon:Node3D=game.street.person("927050" if i==0 else "614253","384049","chotu" if i==0 else "motu")
		goon.position=Vector3(54.2+i*1.2,.06,-54.7-i*.4)
		goon.rotation.y=PI*.61
		goon.scale=Vector3(.85,.94,.85) if i==0 else Vector3(1.34,1.12,1.15)
		var hand:Node3D=goon.get_node("Torso/LeftArm/Forearm")
		var face:Node3D=goon.get_node("Head")
		if i==0:
			game.street.part(face,"ball",Vector3(0,.14,.005),Vector3(.253,.134,.246),"b8894b")
			game.street.part(face,"ball",Vector3(.014,.103,-.116),Vector3(.226,.026,.149),"805b3a",Vector3(-.08,.14,-.06))
			game.street.part(hand,"box",Vector3(0,-.25,-.065),Vector3(.18,.24,.042),"9c3938")
			game.street.part(hand,"box",Vector3(0,-.249,-.068),Vector3(.164,.23,.044),"dacaaa")
			game.street.part(hand,"box",Vector3(0,-.249,-.094),Vector3(.181,.24,.012),"9c3938")
			game.street.part(hand,"box",Vector3(0,-.19,-.102),Vector3(.112,.033,.008),"ebd394")
		else:
			for side in [-1,1]:
				game.street.part(face,"ball",Vector3(side*.031,-.034,-.101),Vector3(.068,.023,.031),"38272b",Vector3(0,0,-side*.16))
			game.street.part(goon,"box",Vector3(-.12,1.32,-.115),Vector3(.102,.117,.023),"ccbc98")
			game.street.part(goon,"box",Vector3(-.12,1.29,-.13),Vector3(.117,.060,.017),"594254")
		crew.append(goon)
	show_crew(false)

func show_crew(enabled:bool)->void:
	for person in crew: person.visible=enabled

func available_id()->String:
	var closest:=""
	var reach:=3.35
	for id in cars:
		var body:AnimatableBody3D=cars[id].body
		var gap:float=game.player.position.distance_to(body.position)
		if gap<reach:
			closest=id
			reach=gap
	return closest

func board(id:String)->void:
	if id.is_empty() or game.riding: return
	var unit:Dictionary=cars[id]
	var body:AnimatableBody3D=unit.body
	selected=id
	unit.dirty=true
	body.set_meta("parked",true)
	body.collision_layer=0
	body.collision_mask=0
	game.stop_motion()
	game.riding=true
	game.player.position=body.position
	game.player.rotation.y=body.rotation.y
	game.yaw=body.rotation.y
	sync_driver()
	game.camera_update(1)
	game.say("%s · Hold Space or BRAKE to stop. Use the action button to park."%unit.spec.name)
	game.save_run()

func sync_driver()->void:
	var box:BoxShape3D=game.rider_hull.shape
	box.size=Vector3(.72,.62,2.12) if selected.is_empty() else cars[selected].spec.size
	game.rider_hull.position.y=.51 if selected.is_empty() else box.size.y*.5+.12
	game.rider_hull.disabled=not game.riding
	game.avatar.visible=selected.is_empty() or cars[selected].spec.name=="AUTO"
	if not selected.is_empty() and cars[selected].body.has_node("Driver"):
		cars[selected].body.get_node("Driver").hide()

func detach()->void:
	if selected.is_empty(): return
	var body:AnimatableBody3D=cars[selected].body
	body.collision_layer=1
	body.collision_mask=1
	selected=""
	game.riding=false
	sync_driver()

func park()->void:
	if absf(game.speed)>1.6:
		game.say("Brake to park first.")
		return
	var unit:Dictionary=cars[selected]
	var body:AnimatableBody3D=unit.body
	var query:=PhysicsShapeQueryParameters3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=.40
	shape.height=1.78
	query.shape=shape
	query.collision_mask=7
	query.exclude=[game.player.get_rid(),body.get_rid()]
	for offset:Vector3 in [Vector3(unit.spec.size.x*.5+.65,0,0),Vector3(-unit.spec.size.x*.5-.65,0,0),Vector3(0,0,unit.spec.size.z*.5+.7)]:
		var dest:Vector3=body.position+offset.rotated(Vector3.UP,body.rotation.y)
		var doorway:=PhysicsRayQueryParameters3D.create(body.position+Vector3.UP*.95,dest+Vector3.UP*.95,3,[game.player.get_rid(),body.get_rid()])
		if not game.get_world_3d().direct_space_state.intersect_ray(doorway).is_empty(): continue
		query.transform=Transform3D(Basis(),dest+Vector3.UP*.95)
		if not game.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): continue
		game.player.position=dest+Vector3.UP*.05
		game.stop_motion()
		detach()
		game.save_run()
		return
	game.say("There’s no room to open the door here.")

func snapshot()->Dictionary:
	var parked:Dictionary={}
	for id in cars:
		if cars[id].dirty:
			var body:AnimatableBody3D=cars[id].body
			parked[id]=[body.position,body.rotation.y]
	return {"driver":selected,"parked":parked}

func restore(data:Dictionary)->void:
	# The existing riding flag also represents Basanti in older saves.
	var mounted:bool=game.riding
	detach()
	game.riding=mounted
	for id in data.get("parked",{}):
		if not cars.has(id): continue
		var record:Array=data.parked[id]
		var body:AnimatableBody3D=cars[id].body
		body.position=record[0]
		body.rotation.y=record[1]
		body.set_meta("parked",true)
		if body.has_node("Driver"): body.get_node("Driver").hide()
		cars[id].dirty=true
	var id:String=data.get("driver","")
	if game.riding and cars.has(id):
		selected=id
		var body:AnimatableBody3D=cars[id].body
		body.collision_layer=0
		body.collision_mask=0
	sync_driver()
