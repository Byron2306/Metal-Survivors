extends RefCounted

const ATLAS = preload("res://Textures/Metal/ascensions.png")
const ART = [
    preload("res://Textures/Metal/Ascended/00.png"),
    preload("res://Textures/Metal/Ascended/01.png"),
    preload("res://Textures/Metal/Ascended/02.png"),
    preload("res://Textures/Metal/Ascended/03.png"),
    preload("res://Textures/Metal/Ascended/04.png"),
    preload("res://Textures/Metal/Ascended/05.png"),
    preload("res://Textures/Metal/Ascended/06.png"),
    preload("res://Textures/Metal/Ascended/07.png"),
    preload("res://Textures/Metal/Ascended/08.png"),
    preload("res://Textures/Metal/Ascended/09.png"),
    preload("res://Textures/Metal/Ascended/10.png"),
    preload("res://Textures/Metal/Ascended/11.png"),
    preload("res://Textures/Metal/Ascended/12.png"),
    preload("res://Textures/Metal/Ascended/13.png"),
    preload("res://Textures/Metal/Ascended/14.png"),
    preload("res://Textures/Metal/Ascended/15.png"),
    preload("res://Textures/Metal/Ascended/16.png"),
    preload("res://Textures/Metal/decibel.png"),
    preload("res://Textures/Metal/Ascended/18.png"),
    preload("res://Textures/Metal/Ascended/19.png"),
    preload("res://Textures/Metal/Ascended/20.png"),
    preload("res://Textures/Metal/Ascended/21.png"),
    preload("res://Textures/Metal/Ascended/22.png"),
    preload("res://Textures/Metal/Ascended/23.png"),
    preload("res://Textures/Metal/Ascended/24.png"),
    preload("res://Textures/Metal/Ascended/25.png"),
]
# Atlas order. Weapon, last passive rank, name, cooldown, tint, summary.
const ROWS = [
    ["facemelt","blood_oath5","The Rapture",30.0,0xffb139,"Harvest souls and scorch bosses for 25% of current HP."],
    ["galdr","resonance_pedal5","Ragnarök",2.5,0x78f5c5,"Link runes of frost, lightning and fire."],
    ["rebellion","stage_magnet5","Anarchy Incarnate",0.5,0xff4545,"Recruit enemies inside a pulsing riot zone."],
    ["bass","stage_magnet5","Black Hole Bass",5.0,0xa072ff,"Pull the crowd inward, then implode."],
    ["beer","iron_will5","Alcoholocaust",3.5,0xff9135,"Throw a keg. Fire ignites the spill."],
    ["mosh","speed4","Wall of Death",5.0,0xff565d,"Crush enemies between two converging waves."],
    ["runeaxe","power_chord5","Worldsplitter",4.0,0xffbe53,"Cleave a lane and rupture the ground."],
    ["pentagram","blood_oath5","The Black Mass",0.35,0xf63363,"Drain life inside a rotating blood seal."],
    ["tornado","resonance_pedal5","Hellbound",2.0,0xff581b,"Send a hunting skull through the crowd."],
    ["icespear","power_chord5","Tesla's Requiem",1.8,0x59cfff,"Chain lightning through six targets."],
    ["bomb_banger","tome4","Nuclear Breakdown",5.0,0xb2ff37,"Detonate a radioactive blast that lingers."],
    ["bone_smash","iron_will5","The Bone Collector",3.0,0xffe6aa,"Hammer the ground with three skeletal fists."],
    ["javelin","ring2","Satan's Crown",2.5,0xff433f,"Launch six piercing horns."],
    ["metalSpike","armor4","Iron Maiden",0.4,0xc5dfff,"Slice nearby enemies with rotating spikes."],
    ["iceSpikes","tome4","Fimbulwinter",3.0,0x81eaff,"Freeze a cluster and shatter the ice."],
    ["razorpick","shred_drive5","Shredstorm",1.5,0xff6059,"Scatter twelve blades in a spinning volley."],
    ["treble","scroll4","Sonic Guillotine",2.5,0xffdd6d,"Sweep three cutting beams through enemies."],
    ["ampwave","power_chord5","The Last Decibel",4.0,0xffb43b,"Release three expanding sonic blasts."],
    ["corpse_rain","xp_booster5","Necroconcert",4.0,0xb4df64,"Rain bones and raise spectral allies."]
]
const UNIONS = [
    [16,3,"Symphony of Extinction"], [0,7,"Apocalypse"],
    [1,6,"Twilight of the Gods"], [2,5,"Global Insurrection"],
    [8,4,"Infernal Intoxication"], [18,11,"Orchestra of the Damned"],
    [9,17,"High Voltage"]
]
const KEYS = {"razorpick":"razor","runeaxe":"runeAxe","ampwave":"amp_wave"}

static func icon(id: int) -> AtlasTexture:
    var tex := AtlasTexture.new()
    if id == 17:
        tex.atlas = preload("res://Textures/Metal/decibel_icon.png")
        tex.region = Rect2(0,0,64,64)
        return tex
    if id < 26:
        tex.atlas = preload("res://Textures/Metal/Ascended/icons.png")
    else:
        tex.atlas = ATLAS
    tex.region = Rect2((id % 9)*64, floori(id/9.0)*64,64,64)
    return tex

static func title(id: int) -> String:
    return ROWS[id][2] if id < 19 else UNIONS[id-19][2]

static func eligible(inventory: Array, active: Array, spent: Dictionary) -> Array:
    var out := []
    for i in UNIONS.size():
        var pair = UNIONS[i]
        if pair[0] in active and pair[1] in active:
            out.append(i+19)
    for i in ROWS.size():
        var row = ROWS[i]
        var cap = "5" if row[0] == "galdr" else "4"
        if not spent.has(row[0]) and row[0]+cap in inventory and row[1] in inventory:
            out.append(i)
    return out
