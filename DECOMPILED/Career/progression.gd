extends RefCounted

const BAND := ["axel","lucias","brutus","aiden","doug","jesse","malcolm","xavier","stryker","kyle","laurelei","artie"]
const XP := [0,250,750,1500,2500,4000,6000,8500,11500,15000]
const REWARDS := ["Debut","Biography","Outfit","Weapon choice","Passive","Contract","Signature guitar","Skin","Trial","Legendary trait"]
const ROUTES := [["level12","level10","level9","level8"],["level3","world","level2","level4"],["level6","level5","level7","level11"]]
const ACTS := [0,1500,5000,12000]

static func key(character:String) -> String:
    return character.get_file().get_basename().trim_suffix("_sprite").to_lower()

static func points(row:Dictionary) -> int:
    return int(row.minutes*10+row.kills+row.minibosses*50+row.evolutions*100+row.unions*200+row.wins*300)

static func mastery(d:Dictionary, who:String) -> Dictionary:
    var xp := 0
    for id in d.performers:
        if key(id)==key(who):
            xp += points(d.performers[id])
    var level := XP.bsearch(xp,false)
    return {"xp":xp,"level":level,"next":XP[level] if level<10 else 0,"base":XP[level-1]}

static func goals(d:Dictionary) -> Dictionary:
    var evo := 0
    for id in d.discoveries:
        if id<19:
            evo += 1
    return {
        "doug":["Lifetime kills",d.totals.kills,1000],
        "jesse":["Highest level in one gig",d.get("peak",0),30],
        "malcolm":["Win Viking Metal",int("level11" in d.clears),1],
        "xavier":["Different evolutions",evo,3],
        "stryker":["Mini-bosses defeated",d.totals.minibosses,5],
        "kyle":["Different genres won",d.clears.size(),3],
        "laurelei":["Weapon unions",d.totals.unions,1],
        "artie":["Bare Bones win • future mode",int(d.get("bare_win",false)),1]
    }

static func venues(d:Dictionary) -> Dictionary:
    var out := {}
    for route in ROUTES:
        for act in 4:
            var previous:String = route[act-1] if act else ""
            var ready:bool = d.fame>=ACTS[act] and (not act or previous in d.get("tour",d.clears))
            out[route[act]] = {"ready":ready,"previous":previous,"fame":ACTS[act],"live":act==0 or route[act]=="world"}
    return out

static func evaluate(d:Dictionary):
    # Foundation recorded clears before Free Play existed.
    d.mastery_xp = {}
    for id in d.performers:
        var member = key(id)
        d.mastery_xp[member] = d.mastery_xp.get(member,0)+points(d.performers[id])
    if not d.has("tour"):
        d.tour = d.clears.duplicate()
    if not d.has("unlocks"):
        d.unlocks = []
    var ids := ["axel","lucias","brutus","aiden"]
    var rules := goals(d)
    for id in rules:
        if rules[id][1]>=rules[id][2]:
            ids.append(id)
    if d.fame>=500:
        ids.append("contract.first_blood")
    var stages := venues(d)
    for stage in stages:
        if stages[stage].ready:
            ids.append("tour."+stage)
    for id in d.performers:
        var level:int = mastery(d,id).level
        for n in range(2,level+1):
            ids.append("mastery.%s.%d"%[key(id),n])
    for id in ids:
        if id not in d.unlocks:
            d.unlocks.append(id)

static func next_goal(d:Dictionary) -> String:
    if d.fame<500:
        return "First Blood contract   •   %d / 500 Fame"%d.fame
    if d.get("contract","")=="active":
        return "First Blood   •   Defeat a mini-boss for +150 Fame"
    if not d.has("contract"):
        return "First Blood   •   Accept your first contract"
    if "level3" not in d.tour or d.fame<1500:
        return "Death Metal   •   %s   •   %d / 1,500 Fame"%["Thrash won" if "level3" in d.tour else "Win Thrash on Tour",mini(d.fame,1500)]
    if "world" not in d.tour:
        return "Death Metal open   •   Win the second gig"
    var rules := goals(d)
    for id in rules:
        if id not in d.unlocks and id!="artie":
            var g = rules[id]
            return "%s   •   %s   %d / %d"%[id.capitalize(),g[0],g[1],g[2]]
    return "Tour   •   %d / 4 live venues cleared"%d.tour.size()
