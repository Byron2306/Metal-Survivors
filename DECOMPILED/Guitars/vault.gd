extends RefCounted
const Band = preload("res://Career/band.gd")
const P = preload("res://Career/progression.gd")
const CATALOG = [
    ["Hellrunner","ff802f","Every 45 pixels you run, leave a fire trap that erupts after 0.6s.","Starter"],
    ["Cold Snap","6ae9ff","Block a hit and freeze nearby foes for 2s. Recharges in 10s.","Starter"],
    ["Bloodletter","ff536e","Every 12 kills restore 3 HP. At full health, release a blood nova.","Slay 100 enemies in one run"],
    ["Event Horizon","c38bff","Every 7s, drag enemies into a gravity well and crush them.","Reach level 15"],
    ["Grave Choir","a1fa60","Every 6 kills, a phantom strikes the nearest foe for 55 damage.","Evolve a weapon"],
    ["Thunderbolt","ffda46","Stand still for 1.5s to arc lightning through up to 6 enemies.","Starter"],
    ["Ribcage","ffe1ba","Every 15 kills, grow a bone shield that blocks a hit. Stack up to 3.","Claim two chests in one run"],
    ["Last Encore","fff4a4","Once per run, survive lethal damage at half HP with 4s of immunity.","Create a weapon union"],
    ["Pit Viper","ff803e","Every 80 pixels, lash the nearest three enemies for 35 damage.","Axel • Mastery 7"],
    ["Whiteout","83e6ff","Every 6s, freeze and damage the crowd around you.","Lucias • Mastery 7"],
    ["Keg King","fcb043","Every 15 kills, fire a 65 damage blast at a nearby target.","Brutus • Mastery 7"],
    ["North Star","80bcff","Gain 15% XP. Each level gained triggers a shockwave.","Aiden • Mastery 7"],
    ["Grave Tax","cd91ff","Every 18 kills, steal 4 HP and gain a bone shield. Cap 3.","Doug • Mastery 7"],
    ["Switchblade","ff596e","Every 2s, cut the closest foe twice for 40 damage per hit.","Jesse • Mastery 7"],
    ["Keelbreaker","56fcca","Every 4s, hunt a boss for 150 damage or a regular foe for 50.","Malcolm • Mastery 7"],
    ["Twin Suns","edafff","Every 5s, two suns explode on opposite sides of you.","Xavier • Mastery 7"],
    ["Siege Engine","7dbaff","Gain 2 armor. Blocking a hit releases a 45 damage blast.","Stryker • Mastery 7"],
    ["Last Laugh","b3ff53","Every 10 kills, detonate a nearby foe and gain one gold.","Kyle • Mastery 7"],
    ["Stormglass","ff92d7","Every 3s, arc lightning through six foes while moving.","Laurelei • Mastery 7"],
    ["Black Flag","ff584b","Gain 15% speed. Every 100 pixels, blast foes and pull them in.","Artie • Mastery 7"],
    ["Blood Cathedral","ff365c","Every 5s, drain 2 HP per nearby foe, up to 10 HP.","Earn Bronze in Death Metal"],
    ["World Eater","bd89ff","Every 8s, crush a cluster for 90 damage. Bosses take triple.","1,000 kills in one Tour gig"],
    ["Ragnarök","ffcc61","Every 6s, call three staggered lightning strikes on the crowd.","Earn Bronze in Viking Metal"],
    ["Black Mass","d3bbfa","Every 4s, sacrifice 3 HP for a blast. Never spends your last HP.","Discover The Black Mass"],
    ["Apocalypse Engine","ff7929","Repeat a direct evolved attack after 0.35s. Recharges in 3s.","Discover 3 different unions"],
    ["The Hollow One","fff0cd","One max HP. Double damage and block a hit every 8s.","Find 3 hidden fragments"],
    ["The Conductor","94ffc4","Three orbiting spirits strike nearby enemies every 1.2s.","Find 6 hidden fragments"],
    ["The Silent String","a9ecff","Pulse every second. Pick at opening to trade weapons for stronger pulses.","Find all 12 hidden fragments"],
    ["Vox Aeterna","ffba77","Every 5s, three voices strike nearby targets with delayed blasts.","Seraphina • Mastery 7"]
]
const STORY = [
    "New York. A dead amp hummed a note the band had never played.",
    "Mexico City. We cut the power. The note carried on.",
    "Johannesburg. A buried cable led straight into the crowd.",
    "Tokyo. The tape played backwards. Someone counted us in.",
    "San Francisco. The front row shouted a name we had forgotten.",
    "Tampa. An empty coffin held a pick with thirteen scratches.",
    "Oslo. Our shadows kept playing through the blackout.",
    "Cairo. The last echo came back one voice short.",
    "Sydney. A stranger handed us a ticket for the end of music.",
    "São Paulo. The ticket bore a date that had already passed.",
    "Mumbai. Twelve strings rang. A thirteenth swallowed the sound.",
    "Reykjavík. We finally heard it breathe. The Silence was listening."
]
static func when(i:int) -> int:
    return 130+20*(i%4)

static func grant(d:Dictionary,i:int):
    var title = CATALOG[i][0]
    if title not in d.guitars: d.guitars.append(title)

static func reconcile(d:Dictionary):
    if not d.has("fragments"): d.fragments=[]
    for i in 12:
        if "signature."+P.BAND[i] in d.unlocks: grant(d,i+8)
    if "signature.seraphina" in d.unlocks or P.mastery(d,"seraphina").level>=7: grant(d,28)
    if "world" in d.tour: grant(d,20)
    if "level11" in d.tour: grant(d,22)
    if "World Eater" not in d.guitars:
        for best in d.records.values():
            if best.kills>=1000:
                grant(d,21)
                break
    var unions := {}
    for id in d.discoveries:
        if id==7: grant(d,23)
        if id>=19 and id<26: unions[int(id)]=true
    if unions.size()>=3: grant(d,24)
    for j in 3:
        if d.fragments.size()>=[3,6,12][j]: grant(d,j+25)

static func collect(profile,stage:String) -> bool:
    var d=profile.data
    if stage=="hall" or profile.locked or stage not in P.stops() or stage in d.fragments or d.run.get("stage","")!=stage or d.run.get("free_play",false): return false
    d.fragments.append(stage)
    return profile.save()


# Session access is independent of the permanent guitar receipts.
static func available(d:Dictionary) -> Array:
    if OS.is_debug_build() and d.get("slot","")=="Sandbox":
        return range(CATALOG.size())
    var ids := [0,1,5]
    if "signature.seraphina" in d.get("unlocks",[]):ids.append(28)
    for i in CATALOG.size():
        if i not in ids and CATALOG[i][0] in d.get("guitars",[]): ids.append(i)
    return ids
