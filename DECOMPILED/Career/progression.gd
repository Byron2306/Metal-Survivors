extends RefCounted
const D = preload("res://Career/difficulty.gd")

const BAND := ["axel","lucias","brutus","aiden","doug","jesse","malcolm","xavier","stryker","kyle","laurelei","artie","seraphina"]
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
        "artie":["Win a Bare Bones Tour gig",int(d.get("bare_win",false)),1]
    }

const TARGETS := [[60,5,3],[200,10,6],[450,15,9],[750,20,12]]

static func road(d:Dictionary,stage:String,live:Dictionary={}) -> Dictionary:
    var idx := stops().find(stage)
    var goals:Array = TARGETS[maxi(idx,0)%4]
    var b = d.get("charts",{}).get(D.key(stage,0),{})
    var earned := 0
    var best := []
    var words := []
    var j := 0
    for key_name in ["kills","peak","minutes"]:
        var value := maxi(b.get(key_name,0),live.get(key_name,0))
        best.append(value)
        earned += int(value>=goals[j])
        words.append("%s %d/%d"%[["Kills","Lv","Min"][j],mini(value,goals[j]),goals[j]])
        j+=1
    return {"count":earned,"line":"   •   ".join(words),"best":best}

static func venues(d:Dictionary) -> Dictionary:
    var out := {}
    for route in ROUTES:
        for act in 4:
            var previous:String = route[act-1] if act else ""
            var ready:bool = route[act] in d.get("tour",d.clears) or (d.fame>=ACTS[act] and (not act or previous in d.get("tour",d.clears)))
            if act>0 and not ready:
                ready = road(d,previous).count>=2
            out[route[act]] = {"ready":ready,"previous":previous,"fame":ACTS[act],"live":true,"act":act+1}
    out["hall"]={"ready":true,"previous":"","fame":0,"live":true,"act":1}
    return out

static func evaluate(d:Dictionary):
    # Foundation recorded clears before Free Play existed.
    if not d.has("kits"): d.kits = {}
    d.mastery_xp = {}
    for id in d.performers:
        var member = key(id)
        d.mastery_xp[member] = d.mastery_xp.get(member,0)+points(d.performers[id])
    if not d.has("tour"):
        d.tour = d.clears.duplicate()
    if not d.has("records"):
        d.records = {}
        # Older builds retained only the most recent individual performance.
        if not d.last.is_empty() and d.last.stage in stops() and not d.last.get("free_play",false):
            record(d,d.last)
    D.migrate(d)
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
    for stage in d.tour:
        if stages.has(stage):
            ids.append("bronze."+stage)
            ids.append("album."+stage)
            ids.append("trophy."+stage)
            ids.append("headliner."+stage)
            if D.won(d,stage,1):
                ids.append("silver."+stage)
                ids.append("hellfest."+stage)
            if D.won(d,stage,2):
                ids.append("gold."+stage)
                if D.artists(d,stage)>=12:
                    ids.append("platinum."+stage)
    if complete(d):
        ids.append("tour.complete")
    for id in d.performers:
        var level:int = mastery(d,id).level
        if level>=7 and key(id) in BAND:
            ids.append("signature."+key(id))
        for n in range(2,level+1):
            ids.append("mastery.%s.%d"%[key(id),n])
    for id in ids:
        if id not in d.unlocks:
            d.unlocks.append(id)

static func next_goal(d:Dictionary) -> String:
    if complete(d):
        return "Encore   /   The Last Chord" if d.has("endings") else "World Tour cleared   •   The End of All Music"
    if d.fame<500:
        return "First Blood contract   •   %d / 500 Fame"%d.fame
    if d.get("contract","")=="active":
        return "First Blood   •   Defeat a mini-boss for +150 Fame"
    if not d.has("contract"):
        return "First Blood   •   Accept your first contract"
    var stage := suggest(d)
    var gate = venues(d)[stage]
    if gate.ready:
        return "Play "+GENRES[stops().find(stage)]+"   /   "+CITIES[stops().find(stage)]
    return "%s   •   Earn %d more Fame"%[GENRES[stops().find(stage)],gate.fame-d.fame]

const GENRES := ["Punk Rock","Nu Metal","Industrial Metal","Prog Metal","Thrash Metal","Death Metal","Black Metal","Doom Metal","Glam Metal","Power Metal","Folk Metal","Viking Metal","Symphonic"]
const CITIES := ["New York","Mexico City","Johannesburg","Tokyo","San Francisco","Tampa","Oslo","Cairo","Sydney","São Paulo","Mumbai","Reykjavík","Vienna"]
const ALBUMS := ["Riot Protocol","Split Mask","Iron Cathedral","Eye of Time","Toxic Voltage","Roses for the Dead","Winter Chapel","Sunless Empire","Neon Predator","Skybreaker","Heartwood","Stormbound","No Salvation"]
const BOSSES := ["punk18","nu18","indus18","prog18","enemy18","death18","black18","doom18","glam18","power18","folk18","viking18","cast18"]

static func stops() -> Array:
    return ROUTES[0]+ROUTES[1]+ROUTES[2]+["hall"]

static func complete(d:Dictionary) -> bool:
    if "tour.complete" in d.get("unlocks",[]) and d.get("tour",[]).size()>=12:return true
    for stage in stops():
        if stage not in d.get("tour",[]):
            return false
    return true

static func following(stage:String) -> String:
    var i := stops().find(stage)
    return stops()[i+1] if i>=0 and i<12 and i%4!=3 else ""

static func suggest(d:Dictionary) -> String:
    var gates := venues(d)
    var done = d.get("tour",[])
    var after := following(d.last.get("stage",""))
    if after!="" and after not in done and gates[after].ready:
        return after
    var fallback := ""
    for act in 4:
        for line in [1,0,2]:
            var stage:String = ROUTES[line][act]
            if stage in done:
                continue
            if gates[stage].ready:
                return stage
            if fallback=="" and gates[stage].previous in done:
                fallback = stage
    if fallback=="" and "hall" not in done:return "hall"
    return fallback if fallback!="" else "level3"

static func record(d:Dictionary,r:Dictionary):
    D.migrate(d)
    update_best(d.records,r.stage,r)
    update_best(d.charts,D.key(r.stage,int(r.get("tier",0))),r)

static func update_best(table:Dictionary,slot:String,r:Dictionary):
    var b = table.get(slot,{"gigs":0,"wins":0,"kills":0,"minutes":0,"evolutions":0,"minis":0,"artists":[]})
    b.peak = maxi(b.get("peak",0),r.get("peak",0))
    b.gigs += 1
    b.kills = maxi(b.kills,r.kills)
    b.minutes = maxi(b.minutes,r.minutes)
    b.evolutions = maxi(b.evolutions,r.evolutions)
    b.minis = maxi(b.minis,r.gates.size())
    if r.outcome=="win":
        b.wins += 1
        var id := key(r.character)
        if id in BAND and id not in b.artists:
            b.artists.append(id)
    table[slot] = b
