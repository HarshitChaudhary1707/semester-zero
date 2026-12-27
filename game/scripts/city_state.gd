extends RefCounted

const MAX_HEAT:=5
const CARBON_COPY:=3
const FEST:=4
const FILM:=5
const SHOWDOWN:=6
var rex_verdict:=""

func chase_active()->bool: return active==CARBON_COPY and step>0

var jobs:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/city_jobs.json"))
var active:=-1
var step:=0
var done:Array=[]
var health:=100.0
var heat:=0
var search:=0.0
var remaining:=0.0
var sample:=0.0
var recording:=false
var crew_after:=false

func next_job()->int:
	for index in jobs.size():
		if index not in done: return index
	return -1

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
	return {"active":active,"step":step,"done":done.duplicate(),"rex_verdict":rex_verdict,"health":health,"heat":heat,"search":search,"remaining":remaining,"crew":crew_after}

func restore(data:Dictionary)->void:
	cancel()
	done=[]
	for index in data.get("done",[]):
		var id:=int(index)
		if id>=0 and id<jobs.size() and id not in done: done.append(id)
	rex_verdict=str(data.get("rex_verdict",""))
	if SHOWDOWN not in done or rex_verdict not in ["onair","refund"]: rex_verdict=""
	active=int(data.get("active",-1))
	if active>=0 and active<jobs.size() and active not in done:
		step=clampi(int(data.get("step",0)),0,jobs[active].stops.size()-1)
	else: active=-1
	health=clampf(float(data.get("health",100)),1,100)
	heat=clampi(int(data.get("heat",0)),0,MAX_HEAT)
	search=maxf(0,float(data.get("search",0)))
	remaining=maxf(0,float(data.get("remaining",65))) if active==2 else 0
	crew_after=active==1 and step>0 and bool(data.get("crew",true))
