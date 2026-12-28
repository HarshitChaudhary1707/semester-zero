extends RefCounted

enum Stage { AVAILABLE, PICKUP, TRANSIT, PAID }
const KITCHEN := Vector3(-6.35,0,-77)
const RADIO := Vector3(-6.35,0,-4.5)
var details:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pehli_salary.json"))
var stage := Stage.AVAILABLE
var condition := 100.0
var received := 0
var paid_after:=0

func available() -> bool: return stage == Stage.AVAILABLE
func carrying() -> bool: return stage == Stage.TRANSIT
func active() -> bool: return stage == Stage.PICKUP or carrying()
func earnings() -> int: return received

func accept(after_roll:bool) -> bool:
	if not after_roll or not available(): return false
	stage = Stage.PICKUP
	return true

func collect(on_scooter:bool) -> bool:
	if stage != Stage.PICKUP or not on_scooter: return false
	stage = Stage.TRANSIT
	return true

func jostle(loss:float) -> void:
	if carrying(): condition = clampf(condition-maxf(0,loss),0,100)

func complete(on_scooter:bool) -> bool:
	if not carrying() or not on_scooter: return false
	received = int(details.fare)
	if condition >= float(details.tip_condition): received += int(details.tip)
	stage = Stage.PAID
	return true

func snapshot() -> Dictionary:
	return {"paid_after":paid_after,"stage":stage,"condition":condition,"received":received}

func restore(data:Dictionary) -> void:
	stage = clampi(int(data.get("stage",Stage.AVAILABLE)),Stage.AVAILABLE,Stage.PAID) as Stage
	condition = clampf(float(data.get("condition",100)),0,100)
	paid_after=maxi(0,int(data.get("paid_after",0)))
	received = int(data.get("received",0)) if stage == Stage.PAID else 0
