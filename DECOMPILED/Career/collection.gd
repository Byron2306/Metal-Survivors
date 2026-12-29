extends RefCounted
const P = preload("res://Career/progression.gd")
const D = preload("res://Career/difficulty.gd")
const Catalog = preload("res://Ascension/catalog.gd")
const DB = preload("res://Utility/upgrade_db.gd")
const PAINT := ["House lights","Venom","Glacier","Bloodmoon","Amethyst","Liquid gold"]
const INK := ["ffcf66","b0f557","6edfff","ff5c70","cb8aff","ffac38"]
const PRICES := [0,4,8,12,16,24]
const JOBS := [
    ["Sound check","Survive 3 minutes",1],["Crowd killer","Kill 250 enemies",2],["Opening act","Defeat one mini-boss",2],
    ["Road crew","Survive 8 minutes",2],["Body count","Kill 600 enemies",3],["Double bill","Defeat two mini-bosses",3],
    ["Encore","Win any Tour gig",4],["Main stage","Survive 12 minutes",3],["Stampede","Kill 1,000 enemies",4]
]
const TRACKS := [
    ["res://Audio/Music/Letting+you+go.MP3", "res://Audio/Music/Good+Boys+Rock.MP3", "res://Audio/Music/Andy.MP3"],
    ["res://Audio/Music/Turn+it+up!+Original.MP3", "res://Audio/Music/Built+To+Obey.MP3", "res://Audio/Music/Tiny+Tyrant.MP3"],
    ["res://Audio/Music/Ich+Bin+Krieg.MP3", "res://Audio/Music/Absolute+Power.MP3", "res://Audio/Music/Energy+Over+Mind.MP3"],
    ["res://Audio/Music/Ride+This+Squall+-+Part+3.MP3", "res://Audio/Music/The+Illusion+Path.MP3", "res://Audio/Music/2.This+Nigth.MP3"],
    ["res://Audio/Music/Rage+Quit+at+Last+Call.MP3", "res://Audio/Music/_MACHINE+CODE_.MP3", "res://Audio/Music/Apostate.MP3"],
    ["res://Audio/Music/+Dissolution's+Victory+.MP3", "res://Audio/Music/Apex+Crown+Extraction.MP3", "res://Audio/Music/Blood+dripping+.MP3"],
    ["res://Audio/Music/Consumed+By+The+Iron-Cold+Flame.MP3", "res://Audio/Music/In+The+Nameless+Forest.MP3", "res://Audio/Music/Thorns+Upon+the+Cross.MP3"],
    ["res://Audio/Music/Void+Eternal.MP3", "res://Audio/Music/Puppets+Of+The+Dark.MP3", "res://Audio/Music/The+Nocturnal+Witness.MP3"],
    ["res://Audio/Music/Without+You.MP3", "res://Audio/Music/Sin+City+Vixen.MP3", "res://Audio/Music/She's+Sticky+Sweet.MP3"],
    ["res://Audio/Music/The+Spirit+Of+The+Forest+ft+K.P.+Diem++(Remastered).MP3", "res://Audio/Music/In+The+Name+Of+The+King+(Remix).MP3", "res://Audio/Music/Dragonborn.MP3"],
    ["res://Audio/Music/Celtic+Metal+March.MP3", "res://Audio/Music/𝗗𝗮𝗿𝗸+𝗚𝗼𝗱𝘀,+𝗙𝗶𝗲𝗿𝗰𝗲+𝗟𝗮𝗻𝗱𝘀.MP3", "res://Audio/Music/Vercingetorix+–+An+Glao+Ghàidhealach.MP3"],
    ["res://Audio/Music/Prepare+for+Battle.MP3", "res://Audio/Music/Sigrun+warrior+queen.mp3.MP3", "res://Audio/Music/Oh,+Vikings!.MP3"],
]

static func enemy_id(genre:int,n:int) -> String:
    return P.BOSSES[genre].trim_suffix("18")+str(n)

static func init(d:Dictionary):
    if d.has("collection"): return
    d.collection = {"seen":{},"stamps":{},"owned":[0],"paint":0,"jobs":[0,1,2],"cursor":3,"payout":0,"completed":0}
    var a = d.collection
    for i in 12:
        var stage = P.stops()[i]
        if stage in d.get("tour",[]):
            a.seen[enemy_id(i,18)] = {"gig":0}
        for k in 4:
            if (k<3 and D.won(d,stage,k)) or (k==3 and D.medal(d,stage)==3):
                a.stamps["medal.%d.%d"%[i,k]] = 2+k
        if P.road(d,stage).count>=2: a.stamps["pass."+stage] = 2
    for id in d.discoveries: discover(d,int(id))

static func discover(d:Dictionary,id:int):
    if id<0 or id>=Catalog.ROWS.size()+Catalog.UNIONS.size(): return
    var key := "recipe."+str(id)
    if not d.collection.stamps.has(key):
        d.collection.stamps[key] = 1 if id<19 else 3

static func balance(a:Dictionary) -> int:
    var total := int(a.payout)
    for value in a.stamps.values(): total += int(value)
    for i in a.owned: total -= PRICES[int(i)]
    return total

static func valid(a) -> bool:
    if not a is Dictionary: return false
    for field in ["seen","stamps"]:
        if not a.get(field) is Dictionary: return false
    for key in a.seen:
        if not a.seen[key] is Dictionary: return false
    for value in a.stamps.values():
        if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or value<1 or value>5 or int(value)!=value: return false
    for field in ["cursor","paint","payout","completed"]:
        var num = a.get(field)
        if typeof(num) not in [TYPE_INT,TYPE_FLOAT] or num<0 or int(num)!=num: return false
    for field in ["owned","jobs"]:
        if not a.get(field) is Array: return false
        var used := {}
        for num in a[field]:
            if typeof(num) not in [TYPE_INT,TYPE_FLOAT] or int(num)!=num or num<0 or num>=(PAINT.size() if field=="owned" else JOBS.size()) or used.has(int(num)): return false
            used[int(num)] = true
    return a.jobs.size()==3 and 0 in a.owned.map(as_int) and int(a.paint) in a.owned.map(as_int) and balance(a)>=0

static func as_int(v) -> int:
    return int(v)

static func replace_job(a:Dictionary,slot:int):
    var current:Array = a.jobs.map(as_int)
    while int(a.cursor)%JOBS.size() in current:
        a.cursor += 1
    a.jobs[slot] = int(a.cursor)%JOBS.size()
    a.cursor += 1

static func met(id:int,r:Dictionary) -> bool:
    match id:
        0: return r.minutes>=3
        1: return r.kills>=250
        2: return r.gates.size()>=1
        3: return r.minutes>=8
        4: return r.kills>=600
        5: return r.gates.size()>=2
        6: return r.outcome=="win"
        7: return r.minutes>=12
        8: return r.kills>=1000
    return false

static func finish(d:Dictionary,r:Dictionary):
    var a = d.collection
    if not r.get("free_play",false) and r.stage in P.stops():
        var i := P.stops().find(r.stage)
        if r.get("tier",0)==0 and P.road(d,r.stage).count>=2:
            r.road_new = not a.stamps.has("pass."+r.stage)
            a.stamps["pass."+r.stage] = 2
        if r.outcome=="win":
            var tier := int(r.get("tier",0))
            a.stamps["medal.%d.%d"%[i,tier]] = 2+tier
            if D.medal(d,r.stage)==3: a.stamps["medal.%d.3"%i] = 5
            var boss := enemy_id(i,18)
            if not a.seen.has(boss): a.seen[boss] = {"gig":r.id}
        if r.outcome!="interrupted" and r.has("shards_start"):
            r.jobs_done = []
            for slot in 3:
                var id := int(a.jobs[slot])
                if met(id,r):
                    r.jobs_done.append(id)
                    a.payout += JOBS[id][2]
                    a.completed += 1
                    replace_job(a,slot)
    r.shards = balance(a)-int(r.get("shards_start",balance(a)))

static func transaction(profile,kind:String,i:int) -> bool:
    if profile.locked or not profile.data.run.is_empty() or i<0: return false
    var a = profile.data.collection
    var before = a.duplicate(true)
    if kind=="replace" and i<3:
        replace_job(a,i)
    elif kind=="paint" and i<PRICES.size():
        if i not in a.owned.map(as_int):
            if balance(a)<PRICES[i]: return false
            a.owned.append(i)
        a.paint = i
    else: return false
    if profile.save(): return true
    profile.data.collection = before
    return false
