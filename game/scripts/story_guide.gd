extends RefCounted

# Directory IDs stay stable for map pins, old saves and street contacts.
const CHAPTERS:=[
	["FIRST SHIFT",[0,1,2],"efb95f"],
	["THE SHOW MUST GO ON",[3,4,6,7],"f68eb1"],
	["REX'S BOOKS",[5,8,9],"ff9768"],
	["THE LAST CROSSING",[10,11,12,13],"71d6c4"],
	["PICTURE ABHI BAAKI HAI",[14,15,16,17,18,19],"ff87bf"]
]
const SYMBOLS=preload("res://art/story_symbols.svg")
static var icons:Dictionary={}

static func symbol(id:int)->AtlasTexture:
	if not icons.has(id):
		var icon:=AtlasTexture.new()
		icon.atlas=SYMBOLS
		icon.region=Rect2(id%5*96,floori(id/5.)*96,96,96)
		icon.filter_clip=true
		icons[id]=icon
	return icons[id]

static func color_for(id:int)->Color:
	for chapter in CHAPTERS:
		if id in chapter[1]: return Color(chapter[2])
	return Color.WHITE

const HOOKS:=[
	"Kabir needs his lunch delivered. Iyer is about to close the register. Can Mira make both stops?",
	"Pappu trusts Mira with a hot handi and his last delivery. Get it to the radio booth in one piece.",
	"Kabir needs a hook for Tani’s show. Record a spice bell and an arcade chime before the traffic drowns them out.",
	"Loop Crew taped over Tani’s single. Get the reel to Ferry FM and decide who gets the mic.",
	"Pappu has bought Mira 65 seconds of airtime. Ride through both gates and slip a live sign-off between the ferry horns.",
	"Raju’s own cab has been reported stolen. Get two stamps on his ledger before the patrol catches you.",
	"Rex bought the frequency for a loan ad. Find Tani’s signal, then take the decks or lead the crowd.",
	"Raghav’s lead walked out. Hit two moving spotlights, hold your pose and choose the line Rex will hear.",
	"Rex wants to settle Mira’s debt. Chase Chotu, get Motu talking and decide what Rex owes the drivers.",
	"A family paid twice for a ferry that never sailed. Take them home by auto or stop for the girl’s inhaler.",
	"Tani has Rex on tape. Cut out the witness’s voice without losing the evidence, then return the original.",
	"Rex insists the water was safe. Swim out, sync the recorder’s two signals and check the alarm against the ticket times.",
	"Devgarh’s gauge is frozen. Jump onto the relay deck, then swim out and make the call on the last ferry.",
	"Pawar’s brother is trapped in an ambulance. Race the backup jeep or face the whole crew at the depot."
]

static func describe(g:Node,i:int)->String:
	if i>=14:
		if i==19 and g.city.opener!="": return g.city.premiere_result()
		if i-2 in g.city.done: return g.city.jobs[i-2].finish
		if i==19:
			var crew:int=g.city.done.filter(func(id): return id>=12 and id<17).size()
			if crew>0: return "%d of 5 crew favours secured. Each gives you an extra take. Focus three reels and choose who opens the show."%crew
		return g.city.jobs[i-2].hook
	if i==8 and g.city.rex_verdict!="":
		return "Rex signed the refund list. Chotu kept the carbon copy." if g.city.rex_verdict=="refund" else "Rex admitted the double charges live on Ferry FM. The drivers heard every word."
	if i==13 and g.city.report_choice!="": return g.city.aftermath()
	if i==7 and g.city.trailer>=0:
		return "Raghav kept your last take. “%s”"%g.film.SCRIPT.data.poster[g.city.trailer][1]
	if i==9 and g.city.rex_verdict=="refund":
		return "Raju found three more names missing from Rex’s refund list. Pick up the family at Violet and hear their side."
	if i==9 and g.city.rex_verdict=="onair":
		return "A father heard Rex confess on air. He’s waiting with two tickets, a sick child and no way home."
	if i==10 and g.city.tape_release=="film": return "Raghav played your cut before the film. The audience knew Rex’s voice. The clerk took the original home."
	if i==10 and g.city.tape_release=="radio": return "Tani put Rex’s order on air. Six drivers called in before the song ended. The clerk’s mother stayed anonymous."
	if i==10 and 7 in g.city.done:
		return "The family’s tickets match the date on Tani’s cassette. Protect the clerk’s mother and keep Rex on the tape."
	if i==11 and 8 in g.city.done:
		return "The tape proves the gate was shut. Swim out to Jheel Tal to find out whether Rex kept selling tickets anyway."
	if i==6 and 1 in g.city.done:
		return "You saved Tani’s single. Now Rex has bought her airtime. Tune in and put the crowd on the mic."
	if i==8 and g.city.trailer>=0:
		return "Rex saw your trailer. “%s” Now he wants a meeting at the stand. Bring the recorder."%g.film.SCRIPT.data.poster[g.city.trailer][1]
	return HOOKS[i]

static func decorate(g:Node,items:Array)->void:
	for chapter in CHAPTERS:
		for i in chapter[1]:
			var entry:Dictionary=items[i]
			entry.arc=chapter[0]
			entry.tint=Color(chapter[2])
			entry.icon=symbol(i)
			entry.contact=["Prof. Iyer","Pappu Bhaiya"][i] if i<2 else g.city.jobs[i-2].speaker
			entry.still=load("res://art/stories/%02d.jpg"%i)
			entry.hook=describe(g,i)
