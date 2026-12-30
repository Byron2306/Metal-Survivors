extends RefCounted
const Vault = preload("res://Guitars/vault.gd")
const Archive = preload("res://Career/collection.gd")
const Crew = preload("res://Career/band.gd")
# Career v1. Slots own their wallet, purchases and guitars as one transaction.
const Progress = preload("res://Career/progression.gd")
const D = preload("res://Career/difficulty.gd")
const VERSION := 1
const RANKS := ["Garage Nobody","Local Noise","Opening Act","Underground Sensation","Rising Star","Headliner","Metal Icon","Living Legend","Metal God","Immortal"]
const GATES := [0,500,1500,3000,5000,8000,12000,18000,26000,40000]
const START := ["Hellrunner","Cold Snap","Thunderbolt"]
const STAGES := {"level2":"Black Metal","world":"Death Metal","level3":"Thrash Metal","level5":"Power Metal","level4":"Doom Metal","level6":"Glam Metal","level7":"Folk Metal","level8":"Prog Metal","level9":"Industrial Metal","level10":"Nu Metal","level11":"Viking Metal","level12":"Punk Rock","hall":"Symphonic Metal"}
const SLOTS := ["Imported","Fresh","Sandbox"]
var root := "user://"
var slot := ""
var data := {}
var limits := {}
var message := ""
var locked := false
var revision := 0
var last_path := ""
var transient := false
const Encore=preload("res://Career/encore.gd")
var host=null
var mode:=""
var live_seconds:=0.0
var plus:=false

func plus_exists():
    return FileAccess.file_exists(plus_path(0)) or FileAccess.file_exists(plus_path(1))

func plus_path(i):
    return file("career_v1/"+slot.to_lower()+"-plus."+str(i)+".json")

func campaign(create:bool):
    if locked or host!=null or transient or not data.run.is_empty(): return null
    var other=get_script().new()
    other.plus=not plus
    if other.plus:
        var exists=plus_exists()
        if create==exists or (not exists and not Encore.unlocked(self)): return null
    elif not FileAccess.file_exists(other_path(0)) and not FileAccess.file_exists(other_path(1)):
        return null
    if not other.load_slot(slot,limits,root,data if other.plus and create else {}): return null
    return other

func other_path(i):
    return file("career_v1/"+slot.to_lower()+"."+str(i)+".json")


func blank() -> Dictionary:
    return {"version":VERSION,"slot":slot,"gold":0,"meta_upgrades":{},"guitars":START.duplicate(),"fame":0,"clears":[],"serial":0,"totals":{"runs":0,"wins":0,"minutes":0,"kills":0,"minibosses":0,"evolutions":0,"unions":0},"discoveries":[],"performers":{},"run":{},"last":{}}

func file(name:String) -> String:
    return root.path_join(name)

func path(index:int) -> String:
    return plus_path(index) if plus else other_path(index)

func has_legacy() -> bool:
    return FileAccess.file_exists(file("meta_progression.save")) or FileAccess.file_exists(file("guitar_vault.cfg")) or FileAccess.file_exists(file("career_v1/imported.0.json")) or FileAccess.file_exists(file("career_v1/imported.1.json"))

func rank() -> int:
    return GATES.bsearch(int(data.fame),false)

func status() -> String:
    var i := rank()
    var next := " / %d" % GATES[i] if i < GATES.size() else ""
    return "%s   •   %s   •   %d%s Fame" % [(slot+" +" if plus else slot),RANKS[i-1],data.fame,next]

func natural(v) -> bool:
    return (v is int or v is float) and v >= 0 and v < 9007199254740992 and floor(v)==v

func wallet_ok(d) -> bool:
    if not d is Dictionary or not natural(d.get("gold")) or not d.get("meta_upgrades") is Dictionary:
        return false
    for k in d.meta_upgrades:
        if not limits.has(k) or not natural(d.meta_upgrades[k]) or d.meta_upgrades[k] > limits[k].max_level:
            return false
    return true

func valid(d) -> bool:
    if not d is Dictionary or (d.has("encore") and not Encore.valid(d.encore)): return false
    if d.get("plus",false)!=plus: return false
    if not d.get("endings",{}) is Dictionary: return false
    for ending in d.get("endings",{}):
        if ending not in ["standard","secret"] or not natural(d.endings[ending]): return false
    if not d.get("fragments",[]) is Array: return false
    var seen_stages := {}
    for stage in d.get("fragments",[]):
        if stage=="hall" or not STAGES.has(stage) or seen_stages.has(stage): return false
        seen_stages[stage] = true
    if d.has("collection") and not Archive.valid(d.collection): return false
    if not wallet_ok(d) or d.get("version")!=VERSION or d.get("slot")!=slot:
        return false
    if not natural(d.get("fame")) or not natural(d.get("serial")) or not d.get("guitars") is Array or not d.get("clears") is Array:
        return false
    if not d.get("totals") is Dictionary or not d.get("performers") is Dictionary or not d.get("discoveries") is Array:
        return false
    for row in [d.totals]+d.performers.values():
        if not row is Dictionary:
            return false
        for k in blank().totals:
            if not natural(row.get(k)):
                return false
    if not natural(d.get("peak",0)) or d.get("contract","") not in ["","active","paid"]:
        return false
    if not d.get("kits",{}) is Dictionary or not d.get("preview",{}) is Dictionary or not d.get("bare_win",false) is bool:
        return false
    for id in d.get("kits",{}):
        var cfg = d.kits[id]
        if id not in Progress.BAND or not cfg is Dictionary or not natural(cfg.get("look",0)) or cfg.get("look",0)>3 or not cfg.get("alt",false) is bool or not natural(cfg.get("job",0)) or int(cfg.get("job",0)) not in [0,6,9]:
            return false
    for id in d.get("preview",{}):
        if id not in Progress.BAND or not natural(d.preview[id]) or d.preview[id]<1 or d.preview[id]>10:
            return false
    for field in ["tour","unlocks"]:
        if not d.get(field,[]) is Array:
            return false
        for id in d.get(field,[]):
            if not id is String:
                return false
    if not d.get("records",{}) is Dictionary:
        return false
    if not d.get("charts",{}) is Dictionary:
        return false
    for stage in d.get("records",{}):
        if not STAGES.has(stage):
            return false
    for slot_id in d.get("charts",{}):
        if slot_id.left(2) not in ["0/","1/","2/"] or not STAGES.has(slot_id.substr(2)):
            return false
    for best in d.get("records",{}).values()+d.get("charts",{}).values():
        if not best is Dictionary or not best.get("artists") is Array:
            return false
        for stat in ["gigs","wins","kills","minutes","evolutions","minis"]:
            if not natural(best.get(stat)):
                return false
        if not natural(best.get("peak",0)): return false
        for artist in best.artists:
            if artist not in Progress.BAND:
                return false
    for id in d.discoveries:
        if not natural(id):
            return false
    for key in START:
        if key not in d.guitars:
            return false
    for item in d.guitars + d.clears:
        if not item is String:
            return false
    for field in ["run","last"]:
        var r = d.get(field)
        if not r is Dictionary:
            return false
        if not r.is_empty():
            if not natural(r.get("tier",0)) or r.get("tier",0)>2 or not natural(r.get("difficulty_bonus",0)) or not natural(r.get("base_fame",0)):
                return false
            if not natural(r.get("peak",0)): return false
            for k in ["id","minutes","kills","earned","evolutions","unions","boss_bonus","first_bonus"]:
                if not natural(r.get(k)):
                    return false
            if not r.get("gates") is Array or not r.get("stage") is String or not r.get("character") is String or not r.get("outcome") is String:
                return false
    return true

func read_copy(p:String) -> Dictionary:
    var f := FileAccess.open(p,FileAccess.READ)
    if not f:
        return {}
    var json := JSON.new()
    if json.parse(f.get_as_text()) != OK or not json.data is Dictionary:
        return {}
    var envelope:Dictionary = json.data
    if envelope.get("version",0) != VERSION:
        if envelope.has("version"):
            locked = true
            message = "Different save version. Writes blocked."
        return {}
    var body = envelope.get("body")
    if not body is String or body.sha256_text() != envelope.get("checksum"):
        return {}
    if json.parse(body)!=OK or not valid(json.data) or not natural(json.data.get("revision")):
        return {}
    return json.data

func fail(reason:String) -> bool:
    message = reason
    locked = true
    push_warning(reason)
    return false

func write_text(p:String, content:String) -> bool:
    var f := FileAccess.open(p,FileAccess.WRITE)
    if not f:
        return false
    f.store_string(content)
    f.flush()
    var ok := f.get_error()==OK
    f.close()
    return ok and FileAccess.get_file_as_string(p)==content

func migrate() -> bool:
    var originals := {}
    for name in ["meta_progression.save","guitar_vault.cfg"]:
        var original := file(name)
        if not FileAccess.file_exists(original):
            continue
        var backup := file("career_v1/original-"+name)
        var bytes := FileAccess.get_file_as_bytes(original)
        if bytes.is_empty():
            return false
        if not FileAccess.file_exists(backup):
            if DirAccess.copy_absolute(original,backup)!=OK:
                return false
        if FileAccess.get_file_as_bytes(backup)!=bytes:
            return false
        originals[name] = backup
    for name in originals:
        var backup:String = originals[name]
        if name.ends_with(".save"):
            var doc := JSON.new()
            if doc.parse(FileAccess.get_file_as_string(backup))!=OK or not wallet_ok(doc.data):
                return false
            data.gold = int(doc.data.gold)
            data.meta_upgrades = doc.data.meta_upgrades.duplicate(true)
        else:
            var cfg := ConfigFile.new()
            if cfg.load(backup)!=OK or not cfg.has_section("guitars"):
                return false
            for item in cfg.get_section_keys("guitars"):
                var v = cfg.get_value("guitars",item)
                if not v is bool:
                    return false
                if v and item not in data.guitars:
                    data.guitars.append(item)
    return true

func load_slot(which:String, upgrades:Dictionary, folder:="user://", seed:Dictionary={}) -> bool:
    if which not in SLOTS:
        return false
    root = folder
    limits = upgrades
    slot = which
    data = blank()
    locked = false
    transient = false
    message = ""
    revision = 0
    last_path = ""
    if DirAccess.make_dir_recursive_absolute(file("career_v1"))!=OK:
        return fail("Career storage unavailable")
    var present := 0
    var usable := 0
    for i in 2:
        var p := path(i)
        if FileAccess.file_exists(p):
            present += 1
            var copy := read_copy(p)
            if copy.is_empty():
                continue
            usable += 1
            if copy.revision > revision:
                revision = int(copy.revision)
                data = copy
                last_path = p
    if locked:
        return false
    if present > 0 and revision == 0:
        return fail("Career copies damaged. Originals preserved.")
    if revision == 0:
        if plus:
            if seed.is_empty(): return fail("New Game Plus needs a completed career")
            data.plus=true
            for field in ["gold","meta_upgrades","guitars","performers","kits","fragments","discoveries"]:
                if seed.has(field):
                    var value=seed[field]
                    data[field]=value.duplicate(true) if typeof(value) in [TYPE_ARRAY,TYPE_DICTIONARY] else value
            data.unlocks=[]
            for artist in Progress.BAND:
                if artist in seed.unlocks: data.unlocks.append(artist)
        elif slot == "Imported" and not migrate():
            data = blank()
            return fail("Legacy import blocked. Check original saves.")
        if not plus and slot == "Sandbox" and not seed.is_empty():
            data = seed.duplicate(true)
            data.erase("plus")
            data.slot = slot
            data.run = {}
        if not save():
            return false
        return save()
    if usable < 2:
        message = "Recovered from a verified copy"
    if not data.run.is_empty():
        finish("interrupted")
    elif not data.has("unlocks") or not data.has("records") or not data.has("charts") or not data.has("kits") or not data.has("collection") or not data.has("fragments"):
        save()
    return not locked

func save() -> bool:
    if locked:
        return false
    Progress.evaluate(data)
    Archive.init(data)
    Vault.reconcile(data)
    if transient or host!=null:
        return true
    if not valid(data):
        return fail("Invalid career. Writes blocked.")
    var dest := path(1) if last_path==path(0) else path(0)
    data.revision = revision+1
    var body := JSON.stringify(data)
    var text := JSON.stringify({"version":VERSION,"body":body,"checksum":body.sha256_text()})
    var tmp := dest+".tmp"
    if not write_text(tmp,text) or read_copy(tmp).is_empty() or DirAccess.rename_absolute(tmp,dest)!=OK:
        return fail("Career save failed. Previous copy retained.")
    revision += 1
    last_path = dest
    return true

func accept_contract() -> bool:
    if locked or data.fame<500 or data.has("contract") or not data.run.is_empty():
        return false
    data.contract = "active"
    return save()

func reached(level:int):
    if not data.run.is_empty():
        data.run.peak = maxi(level,data.run.get("peak",1))
    if not data.run.is_empty() and level>data.get("peak",0):
        data.peak = level
        if level==30:
            save()

func begin(stage:String,character:String,free_play:=false,tier:=0,bare:=false):
    if host!=null:
        if not data.run.is_empty(): return false
        if mode=="setlist":
            var a=Encore.state(host.data)
            if stage!=a.queue[int(a.cursor)] or tier!=int(a.tier): return false
        elif stage!="finale": return false
    if stage=="finale" and (free_play or bare or not finale_open()): return false
    if tier!=0 and (free_play or not STAGES.has(stage) or not D.allowed(data,stage,tier,false)):
        return false
    if not data.run.is_empty():
        finish("interrupted")
    Progress.evaluate(data)
    data.serial = int(data.serial)+1
    data.run = {"tier":tier,"base_fame":0,"difficulty_bonus":0,"free_play":free_play,"before":data.unlocks.duplicate(),"gold_start":data.gold,"id":data.serial,"stage":stage,"character":character,"minutes":0,"kills":0,"earned":0,"gates":[],"evolutions":0,"unions":0,"boss_bonus":0,"first_bonus":0,"outcome":"active"}
    Archive.init(data)
    data.run.shards_start = Archive.balance(data.collection)
    data.run.peak = 1
    data.run.bare = bare and not free_play
    var id := Progress.key(character)
    if not free_play and Crew.open(data,id):
        var cfg := Crew.kit(data,id)
        if cfg.job in [6,9] and cfg.level>=cfg.job:
            data.run.band_job = int(cfg.job)
    return save()

func award(amount:int,flat:=0):
    if data.run.is_empty() or amount<=0:
        return
    data.fame = int(data.fame)+D.credit(data.run,amount,flat)
    save()

func tick(seconds:int):
    var r:Dictionary = data.run
    if r.is_empty():
        return
    var minutes := clampi(floori(seconds/60.0),0,20)
    var delta := minutes-int(r.minutes)
    if delta>0:
        r.minutes = minutes
        award(delta*10)

func slain():
    if data.run.is_empty():
        return
    data.run.kills = int(data.run.kills)+1
    if data.run.kills%100==0:
        award(10)

func miniboss(gate:int):
    if data.run.is_empty() or gate not in [300,600,900,1080] or gate in data.run.gates:
        return
    data.run.gates.append(gate)
    if data.get("contract","")=="active":
        data.contract = "paid"
        data.run.contract_bonus = 150
        award(75,150)
    else:
        award(75)

func ascended(id:int):
    if data.run.is_empty():
        return
    if id not in data.discoveries:
        data.discoveries.append(id)
    Archive.discover(data,id)
    if id>=19:
        data.run.unions += 1
        award(100)
    else:
        data.run.evolutions += 1
        award(50)

func finale_open(secret:=false) -> bool:
    if locked: return false
    if slot=="Sandbox" and OS.is_debug_build(): return true
    return Progress.complete(data) and (not secret or data.get("fragments",[]).size()==12)

func finish(outcome:String,ending:="") -> bool:
    var r:Dictionary = data.run
    if r.is_empty() or outcome not in ["win","loss","quit","interrupted"]:
        return false
    if host!=null: return Encore.settle(self,outcome)
    if outcome=="win":
        var bonus := (20-int(r.minutes))*10+300
        if r.stage=="finale":
            if ending not in ["standard","secret"] or not finale_open(ending=="secret"): return false
            if not data.has("endings"): data.endings={}
            r.ending = ending
            data.endings[ending] = int(data.endings.get(ending,0))+1
            bonus = 300
        else:
            r.minutes = 20
        r.boss_bonus = 300
        if STAGES.has(r.stage) and not r.get("free_play",false) and not D.won(data,r.stage,int(r.get("tier",0))):
            r.certificate = D.MEDALS[int(r.get("tier",0))]
        if STAGES.has(r.stage) and not r.get("free_play",false) and int(r.get("tier",0))==0 and r.stage not in data.tour:
            data.tour.append(r.stage)
            r.bronze = true
        if STAGES.has(r.stage) and r.stage not in data.clears:
            data.clears.append(r.stage)
            r.first_bonus = 500
        data.fame = int(data.fame)+D.credit(r,bonus,int(r.first_bonus))
    if not data.performers.has(r.character):
        data.performers[r.character] = blank().totals
    for row in [data.totals,data.performers[r.character]]:
        row.runs += 1
        row.wins += int(outcome=="win")
        row.minibosses += r.gates.size()
        for k in ["minutes","kills","evolutions","unions"]:
            row[k] += r[k]
    r.outcome = outcome
    Crew.settle(data,r)
    if not data.has("records"):
        Progress.evaluate(data)
    if STAGES.has(r.stage) and not r.get("free_play",false):
        var previous_medal := D.medal(data,r.stage)
        Progress.record(data,r)
        if previous_medal<3 and D.medal(data,r.stage)==3:
            r.platinum = true
    Archive.init(data)
    Archive.finish(data,r)
    r.xp = Progress.points({"minutes":r.minutes,"kills":r.kills,"minibosses":r.gates.size(),"evolutions":r.evolutions,"unions":r.unions,"wins":int(outcome=="win")})
    r.gold = int(data.gold)-int(r.get("gold_start",data.gold))
    Progress.evaluate(data)
    r.new_unlocks = []
    for id in data.unlocks:
        if id not in r.get("before",data.unlocks):
            r.new_unlocks.append(id)
    r.erase("before")
    data.last = r
    data.run = {}
    return save()

func encounter(enemy):
    if locked or data.run.is_empty() or not (enemy.scene_file_path.begins_with("res://Enemy/") or enemy.scene_file_path.begins_with("res://Symphony/cast")): return
    var id:String = enemy.scene_file_path.get_file().get_basename()
    if data.collection.seen.has(id) and data.collection.seen[id].get("gig",0)>0: return
    var info := {"gig":data.run.id}
    for k in ["hp","movement_speed","enemy_damage"]:
        if k in enemy: info[k] = enemy.get(k)
    var face = enemy.get_node_or_null("Sprite2D")
    if face is Sprite2D and face.texture and face.texture.resource_path.begins_with("res://Textures/"):
        info.art = face.texture.resource_path
        info.cols = face.hframes
        info.rows = face.vframes
    data.collection.seen[id] = info
    # Coalesce each wave's first sightings. A run ending this frame also saves.
    if not pending_seen:
        pending_seen = true
        flush_seen.call_deferred()

var pending_seen := false
func flush_seen():
    pending_seen = false
    if not locked and not data.run.is_empty(): save()
