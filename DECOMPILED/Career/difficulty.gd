extends RefCounted
const NAMES := ["Underground","Headliner","Hellfest"]
const MEDALS := ["Bronze","Silver","Gold","Platinum"]
const TINT := [Color("f1a564"),Color("b4e6ff"),Color("ffda52"),Color("f6dcff")]
const BONUS := [0,25,50]
const MOVES := ["Riot lanes","Split pit","Press lines","Clockwork","Downstroke","Grave bloom","Frost cross","Eclipse","Spotlight","Thunderhead","Briar ring","Shield wall","Organ pipes"]

static func key(stage:String,mode:int) -> String:
    return str(mode)+"/"+stage

static func won(d:Dictionary,stage:String,mode:int) -> bool:
    if mode==0:
        return stage in d.get("tour",[])
    return d.get("charts",{}).get(key(stage,mode),{}).get("wins",0)>0

static func allowed(d:Dictionary,stage:String,mode:int,underground:bool) -> bool:
    if d.get("slot")=="Sandbox" and OS.is_debug_build():
        return mode in [0,1,2]
    if mode==0:
        return underground
    return mode in [1,2] and won(d,stage,mode-1)

static func artists(d:Dictionary,stage:String) -> int:
    return d.get("records",{}).get(stage,{}).get("artists",[]).size()

static func medal(d:Dictionary,stage:String) -> int:
    if won(d,stage,2):
        return 3 if artists(d,stage)>=12 else 2
    if won(d,stage,1):
        return 1
    return 0 if won(d,stage,0) else -1

static func migrate(d:Dictionary):
    if d.has("charts"):
        return
    d.charts = {}
    for stage in d.records:
        d.charts[key(stage,0)] = d.records[stage].duplicate(true)

# Apply the percentage to the running total so a series of small awards
# receives the same integer amount as one large award.
static func credit(run:Dictionary,base:int,flat:=0) -> int:
    var mode := int(run.get("tier",0))
    run.base_fame = int(run.get("base_fame",0))+base
    var extra := floori(run.base_fame*BONUS[mode]/100.0)
    var amount := base+flat+extra-int(run.get("difficulty_bonus",0))
    run.difficulty_bonus = extra
    run.earned = int(run.earned)+amount
    return amount
