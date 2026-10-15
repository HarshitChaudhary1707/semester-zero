extends RefCounted

# Each ring describes height, half-width, half-depth and forward offset.
# Shared contours keep fabric and skin continuous as the joints move.
var street:Node
const SKIN := "985f43"
const HAIR := "261e21"
const INK := "252e36"

func joint(parent:Node3D, id:String, pos:Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = id
	parent.add_child(n)
	n.position = pos
	return n

func form(parent:Node3D, rings:Array, color:String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 16
	for row in range(rings.size()-1):
		for face in range(sides):
			for corner in [0,2,1,0,3,2]:
				var top:int = row+(1 if corner==1 or corner==2 else 0)
				var r:Vector4 = rings[top]
				var a:float = TAU*(face+(1 if corner>=2 else 0))/sides
				var prev:Vector4 = rings[maxi(0,top-1)]
				var following:Vector4 = rings[mini(rings.size()-1,top+1)]
				var slope:float = (prev.y-following.y)/maxf(0.01,following.x-prev.x)
				st.set_normal(Vector3(cos(a),slope,sin(a)*r.y/maxf(0.01,r.z)).normalized())
				st.add_vertex(Vector3(cos(a)*r.y,r.x,sin(a)*r.z+r.w))
	var item:=MeshInstance3D.new()
	item.mesh=st.commit()
	var m:StandardMaterial3D=street.shade(color)
	item.material_override=m
	parent.add_child(item)

func ell(parent:Node3D,pos:Vector3,dims:Vector3,c:String,rot:=Vector3.ZERO)->void:
	street.part(parent,"ball",pos,dims,c,rot)

func build(world:Node3D,shirt:String,pants:String,role:String)->Node3D:
	street=world
	var body:=joint(world,role,Vector3.ZERO)
	var mira:=role=="mira"
	var skin:=SKIN if mira else ("a97855" if role=="iyer" else "aa7251")
	var shoulder:=0.238 if mira else 0.268
	var torso:=joint(body,"Torso",Vector3(0,0.91,0))
	form(torso,[Vector4(-.08,.155,.112,.015),Vector4(.01,.188,.127,.005),Vector4(.18,.16,.112,0),Vector4(.34,.201,.13,-.005),Vector4(.49,shoulder,.124,.003),Vector4(.53,.137,.088,0),Vector4(.55,.072,.07,0)],shirt)
	if mira:
		ell(torso,Vector3(0,.3,-.107),Vector3(.158,.395,.065),"e8dac0")
		for side in [-1,1]:
			street.part(torso,"box",Vector3(side*.093,.385,-.116),Vector3(.035,.242,.022),"455569",Vector3(0,0,-side*.16))
			street.part(torso,"box",Vector3(side*.143,.335,-.107),Vector3(.064,.049,.018),"435368")
		# Denim yoke, hem and satchel hardware stay readable from the chase camera.
		for side in [-1,1]:
			street.part(torso,"box",Vector3(side*.093,.381,.122),Vector3(.178,.009,.012),"88877b",Vector3(0,0,side*.12))
			street.part(torso,"box",Vector3(side*.104,-.007,.109),Vector3(.122,.011,.016),"6d7272")
		for z in [-.127,.123]:
			street.part(torso,"box",Vector3(.005,.25,z),Vector3(.053,.61,.022),"a25e2e",Vector3(0,0,-.57))
		ell(torso,Vector3(-.155,.065,.115),Vector3(.29,.27,.16),"b26534",Vector3(0,0,-.19))
		street.part(torso,"box",Vector3(-.155,.09,.197),Vector3(.20,.077,.026),"854828",Vector3(0,0,-.19))
		street.part(torso,"box",Vector3(-.132,.061,.209),Vector3(.042,.044,.013),"bba066",Vector3(0,0,-.19))
		street.part(torso,"box",Vector3(-.23,.11,.182),Vector3(.041,.079,.027),"29343c",Vector3(0,0,-.15))
		ell(torso,Vector3(0,.51,-.071),Vector3(.23,.067,.18),INK)
		for side in [-1,1]: ell(torso,Vector3(side*.105,.49,-.092),Vector3(.066,.095,.072),INK)
	for side in [-1,1]:
		var leg:=joint(body,"LeftLeg" if side<0 else "RightLeg",Vector3(side*.091,.9,0))
		form(leg,[Vector4(-.405,.067,.068,-.019),Vector4(-.3,.077,.079,-.014),Vector4(-.13,.093,.097,.001),Vector4(0,.095,.105,.012)],pants)
		var knee:=joint(leg,"Shin",Vector3(0,-.39,-.017))
		form(knee,[Vector4(-.392,.055,.058,.015),Vector4(-.25,.062,.068,.02),Vector4(-.105,.076,.077,.015),Vector4(.018,.071,.072,0)],pants)
		ell(knee,Vector3(0,-.409,-.045),Vector3(.151,.124,.268),"514b45")
		ell(knee,Vector3(0,-.456,-.049),Vector3(.16,.058,.278),"c6bda7")
		var arm:=joint(torso,"LeftArm" if side<0 else "RightArm",Vector3(side*shoulder,.453,0))
		arm.rotation.z=side*.07
		form(arm,[Vector4(-.27,.055,.056,0),Vector4(-.2,.064,.065,0),Vector4(-.08,.077,.078,.004),Vector4(.02,.067,.078,0),Vector4(.042,.029,.043,0)],shirt)
		var elbow:=joint(arm,"Forearm",Vector3(0,-.254,0))
		form(elbow,[Vector4(-.212,.038,.042,-.01),Vector4(-.13,.049,.052,-.004),Vector4(-.025,.058,.061,0),Vector4(.012,.055,.056,0)],skin)
		ell(elbow,Vector3(0,-.253,-.015),Vector3(.087,.129,.078),skin)
		ell(elbow,Vector3(-side*.036,-.245,-.036),Vector3(.034,.072,.04),skin)
	street.part(body,"tube",Vector3(0,1.455,0),Vector3(.137,.13,.136),skin)
	var head:=joint(body,"Head",Vector3(0,1.59,-.008))
	form(head,[Vector4(-.103,.041,.056,-.026),Vector4(-.079,.083,.086,-.021),Vector4(-.033,.106,.101,-.008),Vector4(.024,.117,.116,0),Vector4(.093,.112,.114,.006),Vector4(.137,.098,.097,.012),Vector4(.17,.021,.028,.013)],skin)
	var hair:=HAIR if role!="iyer" else "b5afa6"
	ell(head,Vector3(0,.102,.025),Vector3(.246,.177,.227),hair)
	ell(head,Vector3(0,.042,.087),Vector3(.215,.19,.104),hair)
	for side in [-1,1]:
		ell(head,Vector3(side*.113,.011,.013),Vector3(.032,.071,.044),skin)
		ell(head,Vector3(side*.046,.026,-.105),Vector3(.039,.018,.017),"d9c3a6")
		ell(head,Vector3(side*.046,.027,-.114),Vector3(.017,.017,.009),"372923")
		ell(head,Vector3(side*.045,.051,-.106),Vector3(.06,.012,.015),hair,Vector3(0,0,side*.11))
	ell(head,Vector3(0,-.001,-.113),Vector3(.033,.052,.035),skin)
	ell(head,Vector3(0,-.057,-.104),Vector3(.053,.011,.013),"784b42")
	if mira:
		ell(head,Vector3(-.012,.055,.15),Vector3(.104,.10,.102),hair)
		ell(head,Vector3(-.015,-.039,.173),Vector3(.104,.208,.101),hair,Vector3(-.13,0,.1))
		ell(head,Vector3(-.016,.034,.157),Vector3(.104,.024,.099),"b36a39")
		for lock in range(5):
			var a:=lock*.47-.9
			ell(head,Vector3(sin(a)*.079,.099,-cos(a)*.063),Vector3(.066,.096,.096),HAIR,Vector3(.15,.1,-.38))
		var helmet:=joint(head,"Helmet",Vector3.ZERO)
		ell(helmet,Vector3(0,.1,.013),Vector3(.276,.214,.274),"8f4339")
		ell(helmet,Vector3(0,.085,-.105),Vector3(.239,.031,.13),"513739")
		for side in [-1,1]: ell(helmet,Vector3(side*.115,.04,.029),Vector3(.05,.115,.16),"874139")
		helmet.hide()
	elif role in ["kabir","iyer"]:
		for side in [-1,1]:
			street.part(head,"box",Vector3(side*.047,.035,-.118),Vector3(.078,.012,.015),INK)
			street.part(head,"box",Vector3(side*.08,.018,-.112),Vector3(.009,.035,.012),INK)
		if role=="kabir": street.part(torso,"tube",Vector3(.29,-.34,-.02),Vector3(.207,.181,.207),"929e9b")
	body.scale*=1.08 if role=="iyer" else (1.04 if role=="kabir" else 1.0)
	return body

static func pose(body:Node3D, stride:float, riding:bool, lean:float) -> void:
	var torso:=body.get_node("Torso") as Node3D
	torso.rotation.x=-.10 if riding else -.035
	torso.rotation.z=lean*.17
	for side in [-1,1]:
		var leg:Node3D=body.get_node("LeftLeg" if side<0 else "RightLeg")
		leg.rotation.x=1.35 if riding else side*stride
		leg.get_node("Shin").rotation.x=-1.2 if riding else -maxf(0,-side*stride)*.85
		var arm:Node3D=torso.get_node("LeftArm" if side<0 else "RightArm")
		arm.rotation.x=.83 if riding else -side*stride*.72
		arm.get_node("Forearm").rotation.x=.89 if riding else .20
	var helmet:=body.get_node_or_null("Head/Helmet")
	if helmet: helmet.visible=riding
