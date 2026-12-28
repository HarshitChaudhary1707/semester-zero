extends RefCounted

const MAX_HEAT:=5
const CARBON_COPY:=3
const FEST:=4
const FILM:=5
const SHOWDOWN:=6
var night:Dictionary={}
var opener:=""

func premiere_result()->String:
	if opener=="crew": return "Raju’s father sees his name on the big screen for the first time. The drivers keep clapping through the first scene."
	return "Rex gets his minute. Mira puts the sponsor fee on the screen too. By the credits, every seat in the back row has been refunded."

var rex_verdict:=""
var trailer:=-1
var tape_release:=""
var report_choice:=""
var diversion:=""
var gate_index:=0
var helped_family:=false
const GATES:=[Vector3(398,0,-19),Vector3(511,24,-21),Vector3(595,0,-19)]

func route_point()->Vector3:
	if diversion=="clinic": return Vector3(48,0,-19)
	if diversion=="pass": return GATES[gate_index]
	return target()

func route_label()->String:
	if diversion=="clinic": return "STOP AT SEVA CLINIC"
	if diversion=="pass": return "KAAL PASS   %d / 3"%(gate_index+1)
	return objective_name()


func aftermath()->String:
	if report_choice=="broadcast": return "Ferry FM aired the invoices. Riders are bringing their receipts to the stand. The operator’s name stayed private."
	if report_choice=="union": return "Eleven workers signed the claim together. The union has secured a hearing. The invoices stay sealed until then."
	return ""

func chase_active()->bool: return active==CARBON_COPY and step>0

var jobs:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/city_jobs.json"))
var active:=-1
var step:=0
var done:Array=[]
var guard_health:Array=[]
var health:=100.0
var heat:=0
var search:=0.0
var remaining:=0.0
var sample:=0.0
var recording:=false
var crew_after:=false

func start(index:int)->bool:
	if active>=0 or index<0 or index>=jobs.size() or index in done: return false
	active=index
	step=0
	remaining=65.0 if index==2 else 0.0
	return true

func target()->Vector3:
	var stop:Array=jobs[active].stops[step]
	return Vector3(float(stop[1]),float(stop[3]) if stop.size()>3 else 0.0,float(stop[2]))

func objective_name()->String: return str(jobs[active].stops[step][0])

func advance()->bool:
	if active<0: return false
	guard_health.clear()
	step+=1
	recording=false
	sample=0
	if step<jobs[active].stops.size():
		if active==1: crew_after=true
		return false
	done.append(active)
	cancel()
	return true

func cancel()->void:
	night={}
	diversion=""
	gate_index=0
	helped_family=false
	guard_health.clear()
	active=-1
	step=0
	recording=false
	sample=0
	crew_after=false
	remaining=0

func earned()->int:
	var total:=0
	for index in done: total+=int(jobs[index].pay)
	return total

func report()->void:
	heat=mini(MAX_HEAT,heat+1)
	search=6.0+heat*2.0

func update_heat(dt:float,tracked:bool)->void:
	if heat==0: return
	if tracked: search=6.0+heat*2.0
	else:
		search=maxf(0,search-dt)
		if search<=0: heat=0

func snapshot()->Dictionary:
	return {"night":night.duplicate(true),"opener":opener,"tape_release":tape_release,"trailer":trailer,"diversion":diversion,"gate":gate_index,"helped":helped_family,"report_choice":report_choice,"guard_health":guard_health.duplicate(),"active":active,"step":step,"done":done.duplicate(),"rex_verdict":rex_verdict,"health":health,"heat":heat,"search":search,"remaining":remaining,"crew":crew_after}

func restore(data:Dictionary)->void:
	cancel()
	done=[]
	for index in data.get("done",[]):
		var id:=int(index)
		if id>=0 and id<jobs.size() and id not in done: done.append(id)
	opener=str(data.get("opener",""))
	if 17 not in done or opener not in ["crew","rex"]: opener=""
	tape_release=str(data.get("tape_release",""))
	if 8 not in done or tape_release not in ["radio","film"]: tape_release=""
	trailer=clampi(int(data.get("trailer",-1)),-1,1) if FILM in done else -1
	report_choice=str(data.get("report_choice",""))
	if 11 not in done or report_choice not in ["union","broadcast"]: report_choice=""
	rex_verdict=str(data.get("rex_verdict",""))
	if SHOWDOWN not in done or rex_verdict not in ["onair","refund"]: rex_verdict=""
	active=int(data.get("active",-1))
	if active>=0 and active<jobs.size() and active not in done:
		step=clampi(int(data.get("step",0)),0,jobs[active].stops.size()-1)
		if jobs[active].get("armed",false):
			for hp in data.get("guard_health",[]): guard_health.append(clampi(int(hp),0,100))
	else: active=-1
	if active>=12 and data.get("night") is Dictionary: night=data.night.duplicate(true)
	if active==7 and step==2:
		helped_family=bool(data.get("helped",false))
		if data.get("diversion","")=="clinic": diversion="clinic"
	if active==11 and step==1 and data.get("diversion","")=="pass":
		diversion="pass"
		gate_index=clampi(int(data.get("gate",0)),0,2)
	health=clampf(float(data.get("health",100)),1,100)
	heat=clampi(int(data.get("heat",0)),0,MAX_HEAT)
	search=maxf(0,float(data.get("search",0)))
	remaining=maxf(0,float(data.get("remaining",65))) if active==2 or diversion=="pass" else 0
	crew_after=active==1 and step>0 and bool(data.get("crew",true))
